"""Module extension: fetch the per-arch polyglot atlas olean from this repo's
GitHub release assets.

The private mattmarshall/polyglot GitHub Actions release workflow builds `polyglot_atlas-<os>_<arch>.tar.gz` and attaches it to the matching
`atlas-v<ver>` release here. `//lean:atlas` (a lean_imported_library) selects
the arch-matching archive — no engine source, no recompile.
"""

load("@bazel_tools//tools/build_defs/repo:http.bzl", "http_archive")

_ATLAS_BUILD = """exports_files([".lean_root"])

filegroup(
    name = "all",
    srcs = glob(["**"]),
    visibility = ["//visibility:public"],
)
"""

# The native archives contain compiled Polyglot and Syntax modules, including
# the Rust renderer and checked-emission APIs. The public provenance manifest
# records the private source revision, Lean compiler, platforms, and checksums.
# Keep explicit tomato-bazel URLs and immutable release bytes.
_BASE = "https://github.com/tomato-bazel/rules_lang/releases/download/atlas-v0.3.7"

def _atlas_ext_impl(_ctx):
    http_archive(
        name = "polyglot_atlas_linux_x86_64",
        url = _BASE + "/polyglot_atlas-linux_x86_64.tar.gz",
        sha256 = "44b6e36a921efa420642e686af77c55a62c870e13f0ed36bb4fef1c9413c3959",
        build_file_content = _ATLAS_BUILD,
    )
    http_archive(
        name = "polyglot_atlas_darwin_arm64",
        url = _BASE + "/polyglot_atlas-darwin_arm64.tar.gz",
        sha256 = "c4d59e0d8990000d22ca6d6ee0516a3e72fef7d55b25d302ba12accab7c1ca37",
        build_file_content = _ATLAS_BUILD,
    )

atlas_ext = module_extension(implementation = _atlas_ext_impl)
