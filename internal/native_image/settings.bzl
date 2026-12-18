"Defines a provider which exposes Native Image compilation setting info."

# buildifier: disable=name-conventions
_GraalVMLibC = struct(
    GLIBC = "glibc",
    MUSL = "musl",
)

# buildifier: disable=name-conventions
_GraalVMCompilerBackend = struct(
    NATIVE = "native",
    LLVM = "llvm",
)

_DEFAULT_LIBC = _GraalVMLibC.GLIBC
_DEFAULT_COMPILER = _GraalVMCompilerBackend.NATIVE
_DEFAULT_BUILD_OPT = "2"  # fully optimize

# buildifier: disable=name-conventions
_DEFAULTS = struct(
    LIBC = _DEFAULT_LIBC,
    BUILD_OPT = _DEFAULT_BUILD_OPT,
    COMPILER_BACKEND = _DEFAULT_COMPILER,
)

_NativeImageInfo = provider(
    fields = [
        "gc",
        "march",
        "builder_jvm_flags",
        "runtime_jvm_flags",
        "opt",
        "libc",
        "compiler_backend",
    ],
    doc = """
    Defines a provider which keeps track of native image build settings,
    including the libc to build against and compiler backend.

    Attributes:
        gc: Garbage collector or empty for the compiler default.
        march: CPU target or empty for the compiler default.
        opt: Optimization to use for this target and configuration.
        libc: Selected `libc` to build against; either `glibc` or `musl`.
        compiler_backend: Compiler backend to use; either `native` or `llvm`.
    """,
)

_NativeImageLayerInfo = provider(
    fields = {
        "modulepath": "Module jars required when extending this layer.",
        "layer_file": "The `.nil` archive file produced by this layer's native-image invocation.",
        "shared_lib": "The layer's runtime shared library (`.so` / `.dylib` / `.dll`). Consumers must stage this next to the produced binary so the dynamic linker can find it at runtime.",
        "classpath_depset": "depset[File] of transitive runtime JARs composing this layer's classpath. Merged into child builds so SVM's compatibility check passes.",
        "propagated_args": "struct(initialize_at_build_time, initialize_at_run_time, native_features, extra_args) — additively propagated to children when the `_LAYER_AUTO_PROPAGATE` gate is True.",
        "transitive_layer_files": "depset[File] of all ancestor `.nil` archives (this layer + all parents), ordered so oldest ancestors come first.",
        "transitive_shared_libs": "depset[File] of all ancestor shared libraries (this layer + all parents). Consumers iterate over this to stage every ancestor's `.so` next to their binary.",
    },
    doc = """
    Info about a GraalVM Native Image layer (`.nil`) that downstream layers or images consume via
    the `layers` attribute. Produced by `native_image_layer` targets.
    """,
)

# buildifier: disable=unused-variable
def _gvm_nativeimage_info(ctx):
    """Provide info about a Native Image target's tooling settings."""

    return _NativeImageInfo(
        #
    )

def _gvm_nativeimage_settings(ctx):
    """Generate Native Image tooling settings directly in an explicit target."""

    return _NativeImageInfo(
        gc = ctx.attr.gc,
        march = ctx.attr.march,
        builder_jvm_flags = ctx.attr.builder_jvm_flags,
        runtime_jvm_flags = ctx.attr.runtime_jvm_flags,
        opt = ctx.attr.opt,
        libc = ctx.attr.libc,
        compiler_backend = ctx.attr.compiler_backend,
    )

_native_image_info = rule(
    implementation = _gvm_nativeimage_info,
    attrs = {
        "libc": attr.label(
            doc = "Libc setting to build against.",
            mandatory = True,
        ),
        "compiler_backend": attr.label(
            doc = "Compiler backend setting to build against.",
            mandatory = True,
        ),
    },
)

_native_image_settings = rule(
    implementation = _gvm_nativeimage_settings,
    attrs = {
        "gc": attr.string(doc = "Native Image garbage collector, e.g. serial, G1 or shenandoah."),
        "builder_jvm_flags": attr.string_list(doc = "Common JVM options for the Native Image builder."),
        "runtime_jvm_flags": attr.string_list(doc = "Native runtime heap and stack defaults."),
        "march": attr.string(doc = "Native Image target CPU, e.g. compatibility or native."),
        "opt": attr.string(
            default = _DEFAULT_BUILD_OPT,
            doc = "Optimization mode to use. Defaults to `2` per GraalVM docs.",
            values = [
                "0",
                "1",
                "2",
                "b",
            ],
        ),
        "libc": attr.string(
            default = _DEFAULT_LIBC,
            doc = "Libc to build against. Defaults to `glibc` per GraalVM docs.",
            values = [
                _GraalVMLibC.GLIBC,
                _GraalVMLibC.MUSL,
            ],
        ),
        "compiler_backend": attr.string(
            default = _DEFAULT_COMPILER,
            doc = "Compiler backend to build against. Defaults to native C compiler.",
            values = [
                _GraalVMCompilerBackend.NATIVE,
                _GraalVMCompilerBackend.LLVM,
            ],
        ),
    },
)

_ALL_SETTINGS = [
    "gc",
    "march",
    "opt",
    "libc",
    "compiler_backend",
]

# Exports.

# buildifier: disable=name-conventions
GraalVMLibC = _GraalVMLibC

# buildifier: disable=name-conventions
GraalVMCompilerBackend = _GraalVMCompilerBackend

NativeImageInfo = _NativeImageInfo

# buildifier: disable=name-conventions
NativeImageLayerInfo = _NativeImageLayerInfo

ALL_SETTINGS = _ALL_SETTINGS
DEFAULT_LIBC = _DEFAULT_LIBC
DEFAULT_COMPILER = _DEFAULT_COMPILER
DEFAULT_BUILD_OPT = _DEFAULT_BUILD_OPT
DEFAULTS = _DEFAULTS

native_image_settings = _native_image_settings

native_image_info = _native_image_info
