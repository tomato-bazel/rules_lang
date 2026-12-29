<!-- Generated with Stardoc: http://skydoc.bazel.build -->

Polyglot.Gnomon — spec → multi-language source emit pipeline (public API).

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

<a id="gnomon_emit_toolchain"></a>

## gnomon_emit_toolchain

<pre>
load("@rules_lang//polyglot:gnomon.bzl", "gnomon_emit_toolchain")

gnomon_emit_toolchain(<a href="#gnomon_emit_toolchain-name">name</a>, <a href="#gnomon_emit_toolchain-atlas">atlas</a>, <a href="#gnomon_emit_toolchain-checked_render_fn">checked_render_fn</a>, <a href="#gnomon_emit_toolchain-import_module">import_module</a>, <a href="#gnomon_emit_toolchain-language">language</a>, <a href="#gnomon_emit_toolchain-render_fn">render_fn</a>)
</pre>

Defines a per-target-language projection for `gnomon_emit`. Each
language registers one of these; `gnomon_emit(target = ":<tc>", ...)`
consumes it via the provider. Adding a new target language is a
new `gnomon_emit_toolchain` declaration — no rules_lang edits needed.

**ATTRIBUTES**


| Name  | Description | Type | Mandatory | Default |
| :------------- | :------------- | :------------- | :------------- | :------------- |
| <a id="gnomon_emit_toolchain-name"></a>name |  A unique name for this target.   | <a href="https://bazel.build/concepts/labels#target-names">Name</a> | required |  |
| <a id="gnomon_emit_toolchain-atlas"></a>atlas |  The imported polyglot atlas (a lean_imported_library over the prebuilt olean), or a lean_library compiled against it: provides Core.Lir + the language's Render/OfLir as compiled oleans. Forwarded as LeanInfo so gnomon_emit's lean_emit deps on it.   | <a href="https://bazel.build/concepts/labels">Label</a> | required |  |
| <a id="gnomon_emit_toolchain-checked_render_fn"></a>checked_render_fn |  Optional Lir.Module → Except ε String projection with Repr ε. Typed failures become IO errors; overrides render_fn when set.   | String | optional |  `""`  |
| <a id="gnomon_emit_toolchain-import_module"></a>import_module |  Lean module the generated Main imports to reach the lowering (e.g. `Polyglot.Typescript`).   | String | required |  |
| <a id="gnomon_emit_toolchain-language"></a>language |  Human-readable language identifier (e.g. `typescript`, `sql`).   | String | required |  |
| <a id="gnomon_emit_toolchain-render_fn"></a>render_fn |  Fully-qualified Lean function name `Lir.Module → String` (e.g. `Polyglot.Typescript.OfLir.render`).   | String | required |  |


<a id="gnomon_spec"></a>

## gnomon_spec

<pre>
load("@rules_lang//polyglot:gnomon.bzl", "gnomon_spec")

gnomon_spec(<a href="#gnomon_spec-name">name</a>, <a href="#gnomon_spec-srcs">srcs</a>, <a href="#gnomon_spec-module">module</a>, <a href="#gnomon_spec-symbol">symbol</a>)
</pre>

Wraps a set of Lean files producing a `Polyglot.Core.Lir.Module` into
an `GnomonSpecInfo`-bearing target. Consumers like `gnomon_emit`,
doc-gen, fixture-validation, etc. read the provider.

**ATTRIBUTES**


| Name  | Description | Type | Mandatory | Default |
| :------------- | :------------- | :------------- | :------------- | :------------- |
| <a id="gnomon_spec-name"></a>name |  A unique name for this target.   | <a href="https://bazel.build/concepts/labels#target-names">Name</a> | required |  |
| <a id="gnomon_spec-srcs"></a>srcs |  Lean files. Must include the module defining the spec_symbol Lir.Module value and any catalog modules it imports.   | <a href="https://bazel.build/concepts/labels">List of labels</a> | required |  |
| <a id="gnomon_spec-module"></a>module |  Fully-qualified Lean module path housing the Lir.Module value (e.g. `Gnomon.V0.Logger.LoggerSpec`).   | String | required |  |
| <a id="gnomon_spec-symbol"></a>symbol |  Name of the Lir.Module value within that module (e.g. `loggerModule`).   | String | required |  |


<a id="GnomonEmitToolchainInfo"></a>

## GnomonEmitToolchainInfo

<pre>
load("@rules_lang//polyglot:gnomon.bzl", "GnomonEmitToolchainInfo")

GnomonEmitToolchainInfo(<a href="#GnomonEmitToolchainInfo-import_module">import_module</a>, <a href="#GnomonEmitToolchainInfo-render_fn">render_fn</a>, <a href="#GnomonEmitToolchainInfo-checked_render_fn">checked_render_fn</a>, <a href="#GnomonEmitToolchainInfo-language">language</a>)
</pre>

Toolchain config for projecting a Lir.Module to one specific target language.

**FIELDS**

| Name  | Description |
| :------------- | :------------- |
| <a id="GnomonEmitToolchainInfo-import_module"></a>import_module |  Lean module the generated Main imports to reach the lowering (e.g. `Polyglot.Typescript`).    |
| <a id="GnomonEmitToolchainInfo-render_fn"></a>render_fn |  fully-qualified legacy/custom Lean function `Lir.Module → String`.    |
| <a id="GnomonEmitToolchainInfo-checked_render_fn"></a>checked_render_fn |  optional Lir.Module → Except ε String projection; Repr ε errors fail emission.    |
| <a id="GnomonEmitToolchainInfo-language"></a>language |  human-readable language identifier (e.g. `typescript`, `sql`) — surfaced in progress messages.    |


<a id="GnomonSpecInfo"></a>

## GnomonSpecInfo

<pre>
load("@rules_lang//polyglot:gnomon.bzl", "GnomonSpecInfo")

GnomonSpecInfo(<a href="#GnomonSpecInfo-srcs">srcs</a>, <a href="#GnomonSpecInfo-module">module</a>, <a href="#GnomonSpecInfo-symbol">symbol</a>)
</pre>

Information about an gnomon_spec target — a Lean module producing a Polyglot.Core.Lir.Module.

**FIELDS**

| Name  | Description |
| :------------- | :------------- |
| <a id="GnomonSpecInfo-srcs"></a>srcs |  depset of .lean files (the spec module + any catalog modules it imports).    |
| <a id="GnomonSpecInfo-module"></a>module |  fully-qualified Lean module path housing the Lir.Module value (e.g. `Gnomon.V0.Logger.LoggerSpec`).    |
| <a id="GnomonSpecInfo-symbol"></a>symbol |  name of the Lir.Module value within that module (e.g. `loggerModule`).    |


<a id="gnomon_emit"></a>

## gnomon_emit

<pre>
load("@rules_lang//polyglot:gnomon.bzl", "gnomon_emit")

gnomon_emit(<a href="#gnomon_emit-name">name</a>, <a href="#gnomon_emit-spec">spec</a>, <a href="#gnomon_emit-target">target</a>, <a href="#gnomon_emit-out">out</a>, <a href="#gnomon_emit-deps">deps</a>, <a href="#gnomon_emit-visibility">visibility</a>)
</pre>

Project a Lir-spec target to source via the toolchain's lowering.

**PARAMETERS**


| Name  | Description | Default Value |
| :------------- | :------------- | :------------- |
| <a id="gnomon_emit-name"></a>name |  target name. The lean compilation runs as `<name>` (a `lean_emit` underneath); the Main-generation step is `<name>_main_gen` (private intermediate).   |  none |
| <a id="gnomon_emit-spec"></a>spec |  label of an `gnomon_spec` target (provides `GnomonSpecInfo`).   |  none |
| <a id="gnomon_emit-target"></a>target |  either a built-in language name (`"typescript"`, `"rust"`, `"python"`) — resolved to the registered toolchain at `@rules_lang//polyglot:<lang>_gnomon_emit_toolchain` — or an explicit label of an `gnomon_emit_toolchain` target.   |  none |
| <a id="gnomon_emit-out"></a>out |  emitted source filename (e.g. `"logger.ts"`).   |  none |
| <a id="gnomon_emit-deps"></a>deps |  lean_emit deps (typically LAKE_PACKAGES).   |  `None` |
| <a id="gnomon_emit-visibility"></a>visibility |  forwarded to the emitted lean_emit target.   |  `None` |


<a id="gnomon_spec_aspect"></a>

## gnomon_spec_aspect

<pre>
load("@rules_lang//polyglot:gnomon.bzl", "gnomon_spec_aspect")

gnomon_spec_aspect()
</pre>

Walks a target's deps / spec / specs attrs collecting `GnomonSpecInfo`
records. Adds an `GnomonSpecCollection` provider with a depset of all
specs reachable through that subgraph.

Apply to rule attrs via `attr.label(aspects = [gnomon_spec_aspect])`
in a consumer rule's definition. Then inside that rule's impl,
read `ctx.attr.<edge>[GnomonSpecCollection].specs` to iterate the
specs.

**ASPECT ATTRIBUTES**


| Name | Type |
| :------------- | :------------- |
| deps| String |
| spec| String |
| specs| String |


**ATTRIBUTES**



