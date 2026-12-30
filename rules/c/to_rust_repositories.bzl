"""Module extension: what `c_to_rust` runs."""

load("@bazel_tools//tools/build_defs/repo:http.bzl", "http_archive")

_READER_BUILD = """\
package(default_visibility = ["//visibility:public"])

exports_files(["c_to_rust.mjs"])

filegroup(
    name = "files",
    srcs = glob(["include/**", "runtime/**"]),
)
"""

def _c_to_rust_impl(_ctx):
    # The reader is a part of private mattmarshall/polyglot, packed for this release.
    http_archive(
        name = "polyglot_c_to_rust",
        url = "https://github.com/tomato-bazel/rules_lang/releases/download/c-to-rust-v0.3.0/polyglot_c_to_rust.zip",
        sha256 = "c537f2bfaf1ffbae062fd4bdc8c178d43c538dcaa7d54d93c270210f44c773d1",
        build_file_content = _READER_BUILD,
    )

    # Clang 22 as WebAssembly, from https://github.com/YoWASP/clang.
    http_archive(
        name = "polyglot_clang",
        url = "https://registry.npmjs.org/@yowasp/clang/-/clang-22.0.0-git20695-13.tgz",
        integrity = "sha512-nNIUdoQKrttdSEvO7gpkgczB1fhRtiWEqxYNJHloD9EBf0HBu1bvcYnkTYTmUacXDItRGTFWnogWKnfSe+04Cg==",
        strip_prefix = "package/gen",
        build_file_content = """exports_files(["llvm.core.wasm"])""",
    )

c_to_rust = module_extension(implementation = _c_to_rust_impl)
