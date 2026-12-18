"""Compatibility shim — re-exports `//polyglot:gnomon.bzl`'s public surface.

The Gnomon macros + rules + aspects + providers live in
`//polyglot:gnomon.bzl`. This module exists so consumers that load
them as `@rules_lang//rules:gnomon.bzl` keep working without a path
bump.
"""

load(
    "//polyglot:gnomon.bzl",
    _GnomonEmitToolchainInfo = "GnomonEmitToolchainInfo",
    _GnomonSpecInfo = "GnomonSpecInfo",
    _gnomon_emit = "gnomon_emit",
    _gnomon_emit_toolchain = "gnomon_emit_toolchain",
    _gnomon_spec = "gnomon_spec",
    _gnomon_spec_aspect = "gnomon_spec_aspect",
)

gnomon_spec = _gnomon_spec
gnomon_emit = _gnomon_emit
gnomon_emit_toolchain = _gnomon_emit_toolchain
gnomon_spec_aspect = _gnomon_spec_aspect
GnomonSpecInfo = _GnomonSpecInfo
GnomonEmitToolchainInfo = _GnomonEmitToolchainInfo
