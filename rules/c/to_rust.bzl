"""`c_to_rust`: whole C and C++ programs as Rust without `unsafe`.

```starlark
load("@rules_lang//rules/c:to_rust.bzl", "c_to_rust")

c_to_rust(
    name = "sort_rs",
    srcs = ["sort.c"],
    outs = ["sort.rs"],
)

rust_binary(
    name = "sort",
    srcs = ["sort.rs"],
)
```

What C can point to is in an explicit memory, in which a pointer is a block and an
offset. An access outside a block, through a null pointer or after `free` stops the
program. C that is not covered is an error with its place; nothing is guessed. In C++
that is templates, several base classes and exceptions.

The result does not depend on the machine. Clang is one WebAssembly file that Node
runs, its target is always 64-bit Linux, and the header files of the C library come
with the reader. They declare what the reader has in Rust, and some more that a program
can bring itself with `lower`.
"""

load("@rules_cc//cc/common:cc_info.bzl", "CcInfo")

_NODE = "@rules_nodejs//nodejs:toolchain_type"

def _resources(_os, inputs):
    # Clang's tree of a file takes far more room than the file, and all are read at once.
    return {"cpu": 4, "memory": min(512 + 8 * inputs, 6144)}

def _compilation(deps):
    """What `deps` have for a compilation: directories of header files, macros, the files."""
    contexts = [dep[CcInfo].compilation_context for dep in deps]
    includes, defines = {}, {}
    for context in contexts:
        for kind in [context.includes, context.system_includes, context.quote_includes]:
            includes.update({directory: None for directory in kind.to_list()})
        defines.update({define: None for define in context.defines.to_list()})
    return struct(
        includes = includes.keys(),
        defines = defines.keys(),
        headers = [context.headers for context in contexts],
    )

def _c_to_rust_impl(ctx):
    compilation = _compilation(ctx.attr.deps)
    inputs = {name: target.files.to_list() for target, name in ctx.attr.inputs.items()}
    for name, files in inputs.items():
        if len(files) != 1:
            fail("The input {} has to be one file".format(name))

    request = ctx.actions.declare_file(ctx.label.name + ".request.json")
    ctx.actions.write(request, json.encode_indent(struct(
        clang = ctx.file._clang.path,
        units = [struct(file = file.path, library = False) for file in ctx.files.srcs] +
                [struct(file = file.path, library = True) for file in ctx.files.library_srcs],
        includes = compilation.includes,
        defines = compilation.defines + ctx.attr.defines,
        outputs = [out.path for out in ctx.outputs.outs],
        inputs = {name: files[0].path for name, files in inputs.items()},
        **({"lower": ctx.file.lower.path} if ctx.file.lower else {})
    )))

    ctx.actions.run(
        executable = ctx.toolchains[_NODE].nodeinfo.node,
        arguments = [ctx.file._reader.path, request.path],
        inputs = depset(
            [request, ctx.file._reader, ctx.file._clang] + ([ctx.file.lower] if ctx.file.lower else []) +
            ctx.files._reader_files + ctx.files.srcs + ctx.files.library_srcs +
            [files[0] for files in inputs.values()],
            transitive = compilation.headers,
        ),
        outputs = ctx.outputs.outs,
        mnemonic = "CToRust",
        progress_message = "Translating %{label} to Rust",
        resource_set = _resources,
    )
    return [DefaultInfo(files = depset(ctx.outputs.outs))]

c_to_rust = rule(
    implementation = _c_to_rust_impl,
    doc = "Translates a whole C or C++ program to Rust without `unsafe`.",
    attrs = {
        "defines": attr.string_list(
            doc = "Macros, as `NAME` or `NAME=value`, for every file.",
        ),
        "deps": attr.label_list(
            doc = "`cc_library` targets with the header files, their directories and macros. Their C is not translated.",
            providers = [CcInfo],
        ),
        "inputs": attr.label_keyed_string_dict(
            allow_files = True,
            doc = "More files for `lower`, each with the name that it uses.",
        ),
        "library_srcs": attr.label_list(
            allow_files = [".c", ".cc", ".cpp", ".cxx"],
            doc = "C and C++ files of which only what the program uses is translated.",
        ),
        "lower": attr.label(
            allow_single_file = [".mjs"],
            doc = """A JavaScript module that puts the translation into another Rust program. It exports
`lower({units, reader, inputs})`, which returns the text of each of `outs`. `units` are the C files with Clang's
trees. `reader` has `lowerClasses`, which makes C of C++, `lowerProgram`, which makes Rust of C and takes what the
other program has as options, and `runtime`, the source of the memory. `inputs` are the paths of `inputs`.

Without it the program must have a `main`, and the one output is a Rust file that needs nothing else.""",
        ),
        "outs": attr.output_list(
            doc = "The Rust files.",
            mandatory = True,
        ),
        "srcs": attr.label_list(
            allow_files = [".c", ".cc", ".cpp", ".cxx"],
            doc = "The C and C++ files of the program.",
            mandatory = True,
        ),
        "_clang": attr.label(
            allow_single_file = True,
            default = "@polyglot_clang//:llvm.core.wasm",
        ),
        "_reader": attr.label(
            allow_single_file = True,
            default = "@polyglot_c_to_rust//:c_to_rust.mjs",
        ),
        "_reader_files": attr.label(
            allow_files = True,
            default = "@polyglot_c_to_rust//:files",
        ),
    },
    toolchains = [_NODE],
)
