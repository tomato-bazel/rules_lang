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
_BASE = "https://github.com/tomato-bazel/rules_lang/releases/download/atlas-v0.3.10"

def _atlas_ext_impl(_ctx):
    http_archive(
        name = "polyglot_atlas_linux_x86_64",
        url = _BASE + "/polyglot_atlas-linux_x86_64.tar.gz",
        sha256 = "1996db6e664bfcb92fdbb07f4e5ef2340d213120da93ec12225b4ffd733340fa",
        build_file_content = _ATLAS_BUILD,
    )
    http_archive(
        name = "polyglot_atlas_darwin_arm64",
        url = _BASE + "/polyglot_atlas-darwin_arm64.tar.gz",
        sha256 = "aa724186fd56dc1ef6b03a6c005a07dc68b91db65f9eca000bf201be5cdcec0b",
        build_file_content = _ATLAS_BUILD,
    )

atlas_ext = module_extension(implementation = _atlas_ext_impl)
