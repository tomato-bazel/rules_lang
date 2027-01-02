# Changelog

All notable changes to rules_lang. The format is loosely
[Keep a Changelog](https://keepachangelog.com/) — version headers mirror the
published bazel-registry entries.

## Unreleased

- **Breaking: the `aion` names are now `gnomon`.** `aion_spec`, `aion_emit`,
  the emit toolchains, the providers and the files they load from
  (`polyglot/aion.bzl`, `rules/aion.bzl`) are renamed, with no aliases. No
  release has this yet; 0.7.1 to 0.12.0 were made from 0.7.0 and keep the `aion`
  names.

## 0.12.0 — Records with variants are plain structures (atlas-v0.3.12)

- `//lean:atlas.bzl` now pins Atlas 0.3.12 (`atlas-v0.3.12`). `Web.toRust` turns a record with
  variants, such as the `memory_word` of `tex.web`, into a `struct` with the fields of one
  variant that covers it. The fields of the other variants are methods that read and write the
  same bits. It was an array of bytes with methods for every field. A record that no variant
  covers, or that is not 1, 2, 4 or 8 bytes long, still is one. Files that hold such records
  have the same bytes as before.
- **Breaking: Rust around a translated program that uses such a field** writes `word.hh.rh`
  where it wrote `word.hh_rh()` and `word.set_hh_rh(v)`. The methods of the fields of the other
  variants keep their names, such as `word.int()`. Inside a structure they are reached through
  it: `word.hh.b0()`, which was `word.hh_b0()`.
- `web_to_rust` 0.2.1: comments only.
- The `aion_*` rules keep their names.

## 0.11.0 — A `goto` out of a routine is a `Result`, and methods that take structures (atlas-v0.3.11)

- `//lean:atlas.bzl` now pins Atlas 0.3.11 (`atlas-v0.3.11`). `Web.toRust` turns a `goto` out
  of a routine, such as the `jump_out` of `tex.web`, into a `Result<T, Exit>` that each caller
  hands on with `?`. A routine that never returns, such as `overflow`, goes up as a value
  (`Exit::Overflow(s, n)`) and runs in the generated `go_on` when its callers are gone. The
  program with this undone must be the one without it, or the translation is refused.
- **Breaking: a translated program starts with its method `run`**, as in `tex.run()`, where it
  was `pascal_rt::run(&mut tex, Tex::main_program, Tex::entry)`. `pascal_rt` has no `run` and
  no `exit_to` now. A program with translated C between its routines starts with
  `pascal_rt::run_across(Exit::Label(0), |exit| tex.go_on(exit))`: an exit still unwinds
  through the C.
- `regroup`: a routine that reaches two or three structures becomes a method of one of them
  and takes the others as parameters. It stayed a method of the whole program before. Plans
  need no change.
- `c_to_rust` 0.3.0: a call of a routine of the program around the C that returns a
  `Result<T, X>` goes through `pascal_rt::across`.
- The `aion_*` rules keep their names.

## 0.10.0 — Types for the integers of a WEB program, and modules by topic (atlas-v0.3.10)

- `//lean:atlas.bzl` now pins Atlas 0.3.10 (`atlas-v0.3.10`). `Web.toRust` gives a type to
  each quantity that a program keeps apart: of `tex.web` a `Pointer`, a `Scaled`, a `CurCmd`
  and others, which were `i32`. They are printed as `pub struct Pointer(pub i32)` with
  `index!(Pointer)`, a macro of the runtime library. The program with the types taken away
  must be the one without them, or the translation is refused.
- **`//rules/web:repositories.bzl`** is new. Its extension `web_to_rust` has the Rust sources
  that go with the translator: `json_to_rust`, the runtime library `pascal_rt`, and `regroup`,
  which groups a translated program by topic, with a structure for the variables that belong
  together. Nothing is downloaded before one of them is built.
- `c_to_rust` 0.2.0: `outside.kinds` of `lower` has the types of the program around the C that
  are a number with a name.
- The `aion_*` rules keep their names.

## 0.9.0 — Lean 4.36, and a WEB program's commentary as rustdoc (atlas-v0.3.9)

- **Lean 4.36.0** (was 4.30.0-rc2), and rules_lean 0.7.4. Compiled Lean modules load
  only in the version that wrote them, so a consumer of `//lean:atlas` must move its own
  `lean-toolchain` to `leanprover/lean4:v4.36.0` together with this release.
- `//lean:atlas.bzl` now pins Atlas 0.3.9 (`atlas-v0.3.9`). `Web.toRust` turns the
  commentary of a WEB program into documentation, with section numbers, and makes each
  part of the program (`@*`) a module, such as `part_09_dynamic_memory_allocation`. The
  struct, the record types and the trait `External` stay outside the modules. What the
  translated program does stays.
- The `aion_*` rules keep their names.

## 0.8.1 — WEB macros keep their names (atlas-v0.3.8)

`//lean:atlas.bzl` now pins Atlas 0.3.8 (`atlas-v0.3.8`). `Web.toRust` keeps the
WEB macros that stand for a variable or a value, as methods: `link(p)` of
`tex.web` was `self.mem[p as usize].hh_rh()` and is now `self.link(p)`, and
`link(p):=q` is `self.set_link(p, q)`. Other macros are expanded as before.
Each program is also read with every macro expanded, and a difference between
the two is an error. The Rust text changes; what the program does stays.

## 0.8.0 — C and C++ programs to Rust (c-to-rust-v0.1.0)

- **`c_to_rust`** (`//rules/c:to_rust.bzl`) translates a whole C or C++ program to
  Rust without `unsafe`. What C can point to is in an explicit memory, where an
  access outside a block or after `free` stops the program. C that is not covered is
  an error, not a stub. With `lower` the translation can become a part of another
  Rust program.
- The rule runs Polyglot's reader in Node, with Clang 22 as a WebAssembly file and
  header files of its own, so the result does not depend on the machine. It needs
  no C toolchain. New dependency: `rules_nodejs`. Nothing is downloaded for it until a
  `c_to_rust` target is built.

## 0.7.1 — WEB to Rust translator (atlas-v0.3.7)

`//lean:atlas.bzl` now pins Atlas 0.3.7 (`atlas-v0.3.7`), which adds a
translator from WEB, Knuth's literate Pascal, to safe Rust. Every module that
Atlas 0.3.6 had is unchanged.

- `Web.Tangle` is TANGLE, and `Web.Change` applies change files.
- `PascalH.Parse` reads the Pascal, and `PascalH.Lower` lowers it to a Rust
  syntax tree.
- `Web.toRust` (in `Web.ToRust`) joins them: a WEB program and its change files
  in, a Rust source file in JSON form out. A construct it does not understand is
  an error, not a stub.

## 0.7.0 — TypeScript renderer fixes (atlas-v0.3.6)

The built-in TypeScript renderer lives in the private Polyglot source and ships
in the atlas, so `//lean:atlas.bzl` now pins Atlas 0.3.6 (`atlas-v0.3.6`).
These fixes change emitted TypeScript; regenerate committed copies of it.

- **String literals are escaped.** `Lir.Expr.str` values were written verbatim
  between single quotes, so a newline, carriage return, tab, other control
  character, quote, or backslash produced invalid TypeScript. The renderer now
  escapes the characters TypeScript's own emitter escapes: `\\`, `\'`, the
  named escapes `\b`, `\t`, `\n`, `\v`, `\f`, and `\r`, and `\uXXXX` for the
  other C0 controls (including NUL), U+0085, U+2028, and U+2029. Enum values
  and module specifiers get the same escaping. Strings that need no escape
  render exactly as before.
- **Interface members are indented.** Members of an `interfaceDecl`, including
  their doc comments, rendered at column 0. They are now indented four spaces,
  with each doc comment aligned to the member it documents.
- **An erasable alternative to `enum`.** `enumDecl` still renders as
  `export enum` by default. Node's type stripping (the default in Node 22.18
  and later) and `tsc --erasableSyntaxOnly` reject `enum`, so the new
  `//polyglot:typescript_erasable_gnomon_emit_toolchain` renders it as a `const`
  object plus a union type with the same name:

  ```ts
  export const Decision = {
      ALLOW: 'allow',
      DENY: 'deny',
  } as const;
  export type Decision = (typeof Decision)[keyof typeof Decision];
  ```

  The default is unchanged because an existing downstream consumer of
  `enumDecl` checks the rendered `export enum` against a hand-written one.
  The const form differs at the type level: `Decision.ALLOW`
  is not a type, and a plain `'allow'` string is assignable to `Decision`.
  Select the erasable toolchain by label in `gnomon_emit(target = ...)`.

`//smoke:typescript_regressions_test` and
`//smoke:typescript_regressions_erasable_test` compare both toolchains' output
with exact golden files.

## 0.6.0 — built-in Python target

`gnomon_emit(target = "python", ...)` now works without a custom toolchain.
Until now, `"python"` was not in `_BARE_LANGUAGE_SHORTCUTS` and no Python
toolchain existed. It now resolves to `//polyglot:python_gnomon_emit_toolchain`.
This release also requires rules_lean 0.7.2 (0.5.2 required 0.7.1).

- **The lowering ships as source.** The prebuilt atlas (`atlas-v0.3.5`) carries
  TypeScript, Java, and Rust lowerings but no Python one, so
  `lean/Polyglot/Python/OfLir.lean` is compiled against `//lean:atlas` as
  `//lean:python`, in the consumer's build: one small module, with `Core.Lir`
  still loaded from the released oleans. No new atlas release is needed. The
  `atlas` attribute of `gnomon_emit_toolchain` now also documents a `lean_library`
  compiled against the atlas.
- **Output.** Python 3.9+: interfaces become `@dataclass(frozen=True)` classes,
  enums `class N(str, Enum)`, `bigint` becomes `int`, comments become `#` lines,
  and an unexported declaration is spelled `_N`, as is every reference to it.
- **Checked.** `Polyglot.Python.OfLir.renderChecked` returns a typed `LowerError`
  for anything it cannot express faithfully, and `gnomon_emit` fails the build on
  it: imports and re-exports, default exports, interface methods, anonymous
  record types, statement bodies, optional lambda parameters, raw code for
  another target, keywords or non-identifiers as names, duplicate or shadowing
  declarations, type aliases that name a later declaration, and members Python
  would not keep as written.
- **Origin.** Ported from the lean Claude Code plugin's `LirPython` renderer,
  which consumers previously had to wire up as a custom `gnomon_emit_toolchain`.
  Output is byte-identical to it except where its output was not valid or not
  faithful Python: references to unexported names now use their `_` spelling
  (they raised `NameError` on import), a comment line holding a line break stays
  a comment, zero-parameter lambdas render as `lambda:`, and integer or raw-text
  operands are parenthesized where precedence requires. Specs whose output would
  not behave as written (duplicate or shadowing names, forward references in
  type aliases, optional lambda parameters, `__x` fields, `_x` and `mro` enum
  members) are now rejected rather than emitted.
- **Tests.** `//lean:python_test` (guards for every construct and every
  rejection), Python cases in `//smoke:checked_emission_test`, and
  `//smoke:python_contract_golden_test` and `//smoke:python_contract_test`,
  which diff and import an emitted contract. CI's atlas smoke job now runs
  `//lean/...` on both platforms.

## 0.5.0 — the Lean toolchain registration is dev-scoped (consumers stop paying for it)

`register_toolchains("@rules_lang_lake//:lean_toolchain_def")` was at module
scope, non-dev. Registration is EAGER: Bazel loads a registered toolchain's
package to read its `toolchain_type`, and loading that package runs the
`lake_workspace` repository rule. Non-dev, that propagates to every transitive
consumer — so a repo that takes rules_lang as a `bazel_dep` materialized
`@rules_lang_lake` (Lean toolchain download + extraction) during ANALYSIS of
targets with no Lean anywhere in their graph, including pure-Rust ones. There is
no consumer-side escape: a `--config=lean`-style opt-in cannot suppress a
registration made inside a dependency module.

It is now `dev_dependency = True`. Nothing else changes:

- **rules_lang's own Lean targets are unaffected.** Dev registrations still apply
  when the module is ROOT, which is the case for this repo's own builds and CI.
  `//smoke` (a `lean_library` against `//lean:atlas`) resolves the toolchain
  exactly as before.
- **No consumer relied on it.** Every downstream repo with Lean targets already
  registers its own lake workspace's toolchain — rules_texlive
  (`@cweb_lean_ws//:lean_toolchain_def`), agentic_ide_runtime and agora
  (`@lake_deps//:lean_toolchain_def`), gnomon (`--extra_toolchains=@lake_deps//:
  lean_toolchain_def` under `--config=lean`). None of them reach for
  `@rules_lang_lake`.

Minor rather than patch because this removes a toolchain from rules_lang's
transitive surface. If a consumer *was* silently resolving `@rules_lang_lake`'s
Lean toolchain for its own `lean_*` targets, it will now fail toolchain
resolution and must register its own — which is the correct outcome, since
rules_lang's toolchain is pinned to rules_lang's `lean-toolchain`, not the
consumer's.

## 0.4.0 — cross-repo emit boundary

- Adds the `polyglot.emit.v1` emit boundary: `//proto/{lir,lir_codec,emit}.proto`
  + `//tools/emit:manifest_packer` (the Python packer) + the
  `//tools/emit:emit_manifest.bzl` `polyglot_emit_manifest` rule. A producer
  (e.g. `gnomon/lean`) renders source Lean-side via the atlas
  (`//polyglot:typescript_gnomon_emit_toolchain`) and packs it into a
  `TranslationManifest` binpb; a consumer (`gnomon/lift`'s `gnomon_ts_package`,
  `gnomon/sql`) decodes + assembles it with no Lean toolchain and no second
  renderer. Adds `rules_proto` + `protobuf` deps.

## 0.3.0 — atlas-v0.3.1: Syntax precedence kernel

- `//lean:atlas` now bundles the generic `Syntax.Expr` AST + the `Syntax.Prec`
  operator-precedence engine, alongside the existing Core/Lir, Sql, Typescript,
  Java, Wasm, Yaml. Consumers (e.g. `rules_texlive`'s Pascal-H parser) reach it
  via `deps = ["@rules_lang//lean:atlas"]`. Points `//lean:atlas.bzl` at the
  `atlas-v0.3.1` release (both per-arch tarballs verified to contain
  `Syntax/{Expr,Prec}.olean`); `//smoke` now gates the Syntax load.

## 0.2.0 — //rules/c rule definitions

- Ports the `//rules/c` C/clang AST-dump + struct-diff + LLVM-IR rule defs
  (`c_ast_dump_single`, `c_ast_struct_diff_test_suite`, `rust_llvm_ir_single`)
  plus the `cli/` python helpers, so consumers (e.g. `rules_postgres` Gate 3)
  resolve the loads without private-engine access. The heavy Rust diff/IR tools
  (`//crates/pipeline`) stay private in `gnomon/polyglot` — only the rule defs live
  here, as lazy default-attr labels. Adds `rules_cc` + `rules_python` deps and
  makes `rules_shell` non-dev.

## 0.1.0 — public split: rules layer + imported atlas olean

- Initial public release. The `@rules_lang` rule layer (`polyglot/`, `rules/`) is
  public; the engine + AST source stay private in GitLab `gnomon/polyglot`.
- `lean_imported_library(//lean:atlas)` consumes the compiled `Polyglot.*` atlas
  olean as a **prebuilt, per-arch GitHub release asset** (`atlas-v<ver>`) — no
  engine source, no recompile; consumers resolve anonymously.
- `polyglot/gnomon.bzl` — `gnomon_spec` / `gnomon_emit` (a Lir spec → target source via
  the imported atlas's `OfLir.render`) + `gnomon_emit_toolchain`.
- `polyglot/sql.bzl` — SQL parse rules + `//polyglot/sql:postgres_toolchain_type`
  (the libpg_query impl is the consumer's, via `rules_postgres`).
- Stardoc reference docs for `gnomon.bzl` + `sql.bzl`, gated by `//docs` diff_tests.
