"""Polyglot.Gnomon — spec → multi-language source emit pipeline (public API).

Architecture (upgraded from the initial macro to a real provider /
aspect / toolchain stack — see INTERNAL.md):

  * `gnomon_spec` rule — wraps a `Polyglot.Core.Lir.Module`-producing
    Lean module in an `GnomonSpecInfo` provider.
  * `gnomon_emit_toolchain` rule — defines a per-target-language
    projection (import_module, render_fn, optional checked_render_fn, atlas) as an
    `GnomonEmitToolchainInfo` provider. Repos register their own
    toolchains; no rules_lang edits needed for a new language.
  * `gnomon_emit` macro — composes the internal `_gnomon_emit_main_gen`
    rule (which reads both providers and writes the lean Main) with
    `lean_emit` (which compiles).
  * `gnomon_spec_aspect` — propagates `GnomonSpecInfo` through dep
    graphs for additional consumers (doc-gen, fixture-validation,
    metrics).

Default usage (point at a registered toolchain by label):

    load("@rules_lang//rules:gnomon.bzl", "gnomon_spec", "gnomon_emit")

    gnomon_spec(
        name   = "logger_spec",
        srcs   = [
            "LoggerSpec.lean",                    # builds loggerModule
            "LoggerEmit/LoggerEmit.lean",         # catalog
        ],
        module = "Gnomon.V0.Logger.LoggerSpec",
        symbol = "loggerModule",
    )

    gnomon_emit(
        name   = "logger_ts",
        spec   = ":logger_spec",
        target = "@rules_lang//polyglot:typescript_gnomon_emit_toolchain",
        out    = "logger.ts",
        deps   = LAKE_PACKAGES,
    )

Shortcut: `target` accepts the bare language name `"typescript"`,
`"rust"` or `"python"` and resolves to the corresponding
`@rules_lang//polyglot:<lang>_gnomon_emit_toolchain` label.
Custom toolchains use an explicit label.

The TypeScript and Rust lowerings come compiled in the prebuilt atlas. The
Python one (`Polyglot.Python.OfLir`, Python 3.9+: interfaces become frozen
dataclasses, enums `str` enums) is rules_lang source, compiled against the
atlas in the consumer's build.

Adding a new target language (in any repo):

    gnomon_emit_toolchain(
        name = "haskell_gnomon_emit_toolchain",
        language = "haskell",
        import_module = "Polyglot.Haskell",
        render_fn = "Polyglot.Haskell.OfLir.render",
        atlas = ":compiled_haskell_atlas",
    )

Then use `target = ":haskell_gnomon_emit_toolchain"` (or its full
label from another package).

Built-ins use `checked_render_fn : Lir.Module → Except ε String`, with `Repr ε`,
so typed lowering errors fail emission instead of becoming source comments.
Custom toolchains can set the same field; omitting it preserves the existing
`render_fn : Lir.Module → String` contract.

"""

load("@rules_lean//lean:lean.bzl", "lean_emit")
load(":gnomon_aspects.bzl", _gnomon_spec_aspect = "gnomon_spec_aspect")
load(
    ":gnomon_providers.bzl",
    _GnomonEmitToolchainInfo = "GnomonEmitToolchainInfo",
    _GnomonSpecInfo = "GnomonSpecInfo",
)
load(
    ":gnomon_rules.bzl",
    _gnomon_emit_main_gen = "gnomon_emit_main_gen",
    _gnomon_emit_toolchain = "gnomon_emit_toolchain",
    _gnomon_spec = "gnomon_spec",
)

# Re-export the rule, aspect, and provider names so consumers can
# load them all from this one .bzl file.
gnomon_spec = _gnomon_spec
gnomon_emit_toolchain = _gnomon_emit_toolchain
gnomon_spec_aspect = _gnomon_spec_aspect
GnomonSpecInfo = _GnomonSpecInfo
GnomonEmitToolchainInfo = _GnomonEmitToolchainInfo

# Bare-language-name shortcut → registered toolchain label. Update
# this dict when a new toolchain instance lands at
# @rules_lang//polyglot:<lang>_gnomon_emit_toolchain. Custom
# toolchains skip this dict and pass an explicit label.
_BARE_LANGUAGE_SHORTCUTS = {
    "typescript": "@rules_lang//polyglot:typescript_gnomon_emit_toolchain",
    "rust": "@rules_lang//polyglot:rust_gnomon_emit_toolchain",
    "python": "@rules_lang//polyglot:python_gnomon_emit_toolchain",
}

def gnomon_emit(name, spec, target, out, deps = None, visibility = None):
    """Project a Lir-spec target to source via the toolchain's lowering.

    Args:
      name: target name. The lean compilation runs as
        `<name>` (a `lean_emit` underneath); the Main-generation
        step is `<name>_main_gen` (private intermediate).
      spec: label of an `gnomon_spec` target (provides `GnomonSpecInfo`).
      target: either a built-in language name (`"typescript"`, `"rust"`, `"python"`) — resolved to the registered toolchain
        at `@rules_lang//polyglot:<lang>_gnomon_emit_toolchain` — or
        an explicit label of an `gnomon_emit_toolchain` target.
      out: emitted source filename (e.g. `"logger.ts"`).
      deps: lean_emit deps (typically LAKE_PACKAGES).
      visibility: forwarded to the emitted lean_emit target.
    """
    toolchain_label = _BARE_LANGUAGE_SHORTCUTS.get(target, target)
    main_gen_name = name + "_main_gen"

    _gnomon_emit_main_gen(
        name = main_gen_name,
        spec = spec,
        toolchain = toolchain_label,
        visibility = ["//visibility:private"],
    )

    # main_gen's DefaultInfo carries the Main.lean file plus the
    # spec + toolchain srcs in dependency order. lean_emit consumes
    # them as srcs. The entry path matches the Main file's
    # package-relative path.
    lean_emit(
        name = name,
        srcs = [":" + main_gen_name],
        entry = main_gen_name + ".lean",
        out = out,
        # The toolchain forwards the imported atlas as LeanInfo — deps on it so
        # the lowering oleans (Polyglot.<Lang>.OfLir / Render / Core.Lir) are on
        # the LEAN_PATH without recompiling engine source.
        deps = (deps or []) + [toolchain_label],
        visibility = visibility,
    )
