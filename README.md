<!-- Generated from //docs:README.md.tmpl. Edit that file, then: bazel run //docs:module_readme.write -->
# rules_lang

Public Bazel rules for Polyglot language tooling. The canonical engine and AST
source remain private in `mattmarshall/polyglot`. Consumers load compiled Lean
atlas artifacts from this public repository; they need no private source token.

## Install

Add the registry to `.bazelrc`. Bazel asks registries in order, so keep it first:

```
common --registry=https://registry.tbzl.dev/
common --registry=https://bcr.bazel.build/
```

Then in `MODULE.bazel`:

```starlark
bazel_dep(name = "rules_lang", version = "0.12.0")
```

## Use the published module

Add `bazel_dep(name = "rules_lang", version = "0.12.0")` to `MODULE.bazel` and use
these registries in the workspace `.bazelrc`:

```text
common --registry=https://registry.tbzl.dev/
common --registry=https://bcr.bazel.build/
```

The wrapper pins atlas `0.3.12` and its Lean version. Supported atlas platforms are
Linux x86_64 and macOS arm64. Linux arm64 is explicitly unsupported. Changing the
Lean toolchain independently can make the imported `.olean` files unloadable.
Executable imports use the upstream rules_lean runtime dependency fix; consumers
need no root-only override.

## Packages

- `polyglot/gnomon.bzl`: `gnomon_spec`, `gnomon_emit`, and emit toolchains for
  specification-to-source generation through the compiled atlas. Built-in emit
  toolchains cover Rust, TypeScript, and Python subsets; other languages need
  explicit custom toolchains. Checked lowering failures stop emission with a
  nonzero status. `//polyglot:typescript_erasable_gnomon_emit_toolchain` emits
  only erasable TypeScript syntax (no `enum`), so Node's built-in type
  stripping can run it.
- `polyglot/sql.bzl`: SQL parse rules and the PostgreSQL toolchain type; consumers
  provide their parser implementation through `rules_postgres`.
- `rules/gnomon.bzl`: compatibility entry point for existing users.
- `rules/c/`: C AST, LLVM-IR, and comparison rule definitions. Instantiating tool
  rules also requires the corresponding producer-provided executables; the public
  definitions do not disclose or package every private Rust tool.
- `rules/web/repositories.bzl`: the Rust sources that go with `Web.toRust`, which are the
  printer, the tool that groups a program by topic, and the runtime library.
- `rules/c/to_rust.bzl`: `c_to_rust`, whole C and C++ programs as Rust without
  `unsafe`. It works on every platform that Node has, and needs no C toolchain.
- `proto/` and `tools/emit/`: protobuf interchange and emit-manifest packaging.
- `lean/`: imported atlas library, matching Lean toolchain configuration, and the
  Python lowering (`Polyglot.Python.OfLir`), which ships as source compiled
  against the atlas because the prebuilt atlas has no Python projection.

These are engineering interfaces. A syntactic round trip or successful emission
is not by itself a proof of equivalent program behavior.

## Build and check

```sh
bazel test //smoke/... //lean/... --test_output=errors
bazel test //docs/... --test_output=errors
```

Smoke checks import the compiled atlas, execute successful and rejected emissions,
and preserve the custom string-renderer contract. `//lean:python_test` runs the
Python lowering's guards, and `//smoke:python_contract_test` imports a module it
emits. The docs tests check generated reference-document drift. Use
`bazel run //docs:update` after changing documented rule interfaces. A cold root
build downloads the Lean toolchain, even for documentation; consumer modules
avoid this eager root-development registration cost.

## Release boundary

The private source's `.github/workflows/atlas-release.yml` builds and validates
both native archives, tests them through this wrapper, and uploads the complete
pair plus protobuf provenance here. Verification tags remain drafts. Public
version tags require successful source CI and main-branch ancestry.

An atlas upload does not update this module. Update `lean/atlas.bzl` URLs and both
SHA256 checksums together, keep its Lean toolchain compatible, and run native
smoke builds before publishing a new wrapper version through tbzl. Never replace
published archive bytes or rewrite an existing registry version. The source
repository, atlas tag, wrapper version, and registry entry are separate identities.

## API reference

- [`gnomon.md`](docs/gnomon.md): `gnomon_emit_toolchain`, `gnomon_spec`, `GnomonEmitToolchainInfo`, `GnomonSpecInfo`, `gnomon_emit` and more
- [`sql.md`](docs/sql.md): `sql_ast_library`, `sql_catalog_library`, `sql_library`, `SqlAstInfo`, `SqlCatalogInfo` and more
