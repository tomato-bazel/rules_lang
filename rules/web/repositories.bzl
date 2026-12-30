"""Module extension: the Rust sources that go with `Web.toRust`.

```starlark
web_to_rust = use_extension("@rules_lang//rules/web:repositories.bzl", "web_to_rust")
use_repo(web_to_rust, "polyglot_web_to_rust")
```

`@polyglot_web_to_rust` has:

- `:json_to_rust.rs`, a program that prints the syntax tree of `Web.toRust` as Rust. It needs
  the crates `prettyplease`, `serde`, `serde_json` with `unbounded_depth`, `serde_stacker`,
  `syn` and `syn-serde` with `json`.
- `:regroup.rs`, a program that groups a translated program by topic, as `:regroup.md` says. It
  needs `prettyplease`, `proc-macro2` with `span-locations`, `quote`, and `syn` with `full`,
  `visit`, `visit-mut` and `extra-traits`.
- `:pascal_rt`, the sources of the runtime library, with the root `:pascal_rt/src/lib.rs`.

They are sources, so that a consumer compiles them with its own rules_rust and crates.
"""

load("@bazel_tools//tools/build_defs/repo:http.bzl", "http_archive")

_BUILD = """\
package(default_visibility = ["//visibility:public"])

exports_files(["json_to_rust.rs", "regroup.rs", "regroup.md", "pascal_rt/Cargo.toml"] + glob(["pascal_rt/src/*.rs"]))

filegroup(
    name = "pascal_rt",
    srcs = glob(["pascal_rt/src/*.rs"]),
)
"""

def _web_to_rust_impl(_ctx):
    # A part of private mattmarshall/polyglot, packed for this release. It belongs to the
    # atlas of the same release, whose output uses the macros of `pascal_rt`.
    http_archive(
        name = "polyglot_web_to_rust",
        url = "https://github.com/tomato-bazel/rules_lang/releases/download/web-to-rust-v0.2.0/polyglot_web_to_rust.zip",
        sha256 = "44186cedf52ec0b47e95dbce5a76b48abebe0faeb5147b5621b71363d4219d9d",
        build_file_content = _BUILD,
    )

web_to_rust = module_extension(implementation = _web_to_rust_impl)
