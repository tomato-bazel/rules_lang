"""Polyglot.Gnomon — provider definitions.

Two providers anchor the gnomon_emit pipeline:

  * `GnomonSpecInfo` — produced by the `gnomon_spec` rule. Carries the
    Lean files that define a `Polyglot.Core.Lir.Module` (the spec
    srcs) plus the fully-qualified module path + symbol name of
    the Lir.Module value. Any consumer that wants to project a
    spec to source consumes this provider.

  * `GnomonEmitToolchainInfo` — produced by the `gnomon_emit_toolchain`
    rule. Carries everything an `gnomon_emit` invocation needs to
    project a Lir.Module into one specific target language: the
    `Polyglot.<Lang>.OfLir` module to import, the render function
    name (`Polyglot.<Lang>.OfLir.render`), and the polyglot_ast
    Lean files the projection depends on.

The provider-based shape replaces the macro's hardcoded
`_TARGET_REGISTRY` dict: new languages register an
`gnomon_emit_toolchain` target (in their own repo, no rules_lang
edit needed), and `gnomon_emit` consumes it via a label attr.

Future aspect-based consumers (doc-gen, fixture-validation,
metrics) read `GnomonSpecInfo` from `gnomon_spec` targets via the
`gnomon_spec_aspect`, without re-instantiating the spec.
"""

GnomonSpecInfo = provider(
    doc = "Information about an gnomon_spec target — a Lean module producing a Polyglot.Core.Lir.Module.",
    fields = {
        "srcs": "depset of .lean files (the spec module + any catalog modules it imports).",
        "module": "fully-qualified Lean module path housing the Lir.Module value (e.g. `Gnomon.V0.Logger.LoggerSpec`).",
        "symbol": "name of the Lir.Module value within that module (e.g. `loggerModule`).",
    },
)

GnomonEmitToolchainInfo = provider(
    doc = "Toolchain config for projecting a Lir.Module to one specific target language.",
    fields = {
        "import_module": "Lean module the generated Main imports to reach the lowering (e.g. `Polyglot.Typescript`).",
        "render_fn": "fully-qualified legacy/custom Lean function `Lir.Module → String`.",
        "checked_render_fn": "optional Lir.Module → Except ε String projection; Repr ε errors fail emission.",
        "language": "human-readable language identifier (e.g. `typescript`, `sql`) — surfaced in progress messages.",
    },
)
