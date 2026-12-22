"Defines common properties shared by modern and legacy Native Image rules."

load("@bazel_skylib//rules:common_settings.bzl", "BuildSettingInfo")
load("@rules_cc//cc/common:cc_info.bzl", "CcInfo")
load("@rules_java//java/common:java_info.bzl", "JavaInfo")
load(
    "//internal/native_image:builder.bzl",
    _assemble_native_build_options = "assemble_native_build_options",
)
load(
    "//internal/native_image:settings.bzl",
    "NativeImageLayerInfo",
)

_RULES_REPO = "@rules_graalvm"
_DEFAULT_GVM_REPO = "@graalvm"
_GVM_TOOLCHAIN_TYPE = "%s//graalvm/toolchain" % _RULES_REPO
_BAZEL_CPP_TOOLCHAIN_TYPE = "@bazel_tools//tools/cpp:toolchain_type"
_BAZEL_CURRENT_CPP_TOOLCHAIN = "@bazel_tools//tools/cpp:current_cc_toolchain"
_LINUX_CONSTRAINT = "@platforms//os:linux"
_MACOS_CONSTRAINT = "@platforms//os:macos"
_WINDOWS_CONSTRAINT = "@platforms//os:windows"

# buildifier: disable=name-conventions
_NativeImageOptimization = struct(
    DEFAULT = "",
    NONE = "0",
    FASTBUILD = "b",
    SIZE = "s",
    OPTIMIZED_LEVEL_1 = "1",
    OPTIMIZED_LEVEL_2 = "2",
    OPTIMIZED_LEVEL_3 = "3",
)

_DEBUG_CONDITION = select({
    "@rules_graalvm//internal/conditions/compiler:debug": True,
    "//conditions:default": False,
})

_COVERAGE_CONDITION = select({
    "@rules_graalvm//internal/conditions/tools:coverage": True,
    "//conditions:default": False,
})

_OPTIMIZATION_MODE_CONDITION = select({
    "@rules_graalvm//internal/conditions/compiler:fastbuild": _NativeImageOptimization.FASTBUILD,  # becomes `-Ob`
    "@rules_graalvm//internal/conditions/compiler:optimized": _NativeImageOptimization.OPTIMIZED_LEVEL_2,  # becomes `-O2`
    "//conditions:default": _NativeImageOptimization.DEFAULT,  # becomes `-O2` via GraalVM defaults
})

_NATIVE_IMAGE_ATTRS = {
    "_target_abi": attr.label(default = Label("//graalvm/nativeimage:target_abi")),
    "inherit_javac_module_flags": attr.bool(doc = "Forward JPMS exports, reads and modules from direct Java deps."),
    "isolated_build": attr.bool(doc = "Use a private temporary home and resource cache on Linux."),
    "runtime_data": attr.label_list(allow_files = True, doc = "Runfiles only. Never made available to Native Image."),
    "build_time_deps": attr.label_list(providers = [JavaInfo], doc = "Direct full jars for hosted features, including neverlink targets."),
    "main_module": attr.string(doc = "JPMS module containing the entry point."),
    "build_output_json": attr.bool(doc = "Emit Native Image build statistics in the build_output_json output group."),
    "build_report": attr.bool(doc = "Render an offline HTML report from Native Image build statistics."),
    "stamp": attr.int(values = [0, 1], default = 0),
    "_report_tool": attr.label(default = Label("//internal/native_image:build_report"), executable = True, cfg = "exec"),
    "_report_template": attr.label(default = Label("//internal/native_image:report.html"), allow_single_file = True),
    "builder_jvm_flags": attr.string_list(doc = "JVM flags for the Native Image builder."),
    "runtime_jvm_flags": attr.string_list(doc = "Native runtime defaults, for example -Xmx128m."),
    "classpath": attr.label_list(allow_files = [".jar"], doc = "Ordered runtime jars inherited by child images."),
    "modulepath": attr.label_list(allow_files = [".jar"], doc = "Ordered module path inherited by child images."),
    "deps": attr.label_list(
        providers = [[JavaInfo]],
        mandatory = True,
    ),
    "main_class": attr.string(
        mandatory = False,
    ),
    "emit_cc_info": attr.bool(default = False, doc = "Declare Native Image C headers and expose the shared library to C/C++ consumers."),
    "graalvm_sdk": attr.label(
        doc = "Optional `graalvm_sdk` (an SDK repository's `:gvm` target) that replaces the resolved Native Image " +
              "toolchain for this image: the compiler and every declared SDK input come from it together. Use it " +
              "to build one image with another edition of the same release.",
        providers = [platform_common.ToolchainInfo],
        cfg = "exec",
    ),
    "extra_outputs": attr.string_list(
        doc = "File names Native Image writes beside the binary that the image loads at run time (for example " +
              "the JDK libraries an image using AWT needs, with their `libjava`/`libjvm` shims). They are declared " +
              "as action outputs, provided in the binary's runfiles and in the `extra_files` output group. The " +
              "list must name exactly what Native Image writes: a missing file fails the action.",
    ),
    "workspace_tmp": attr.bool(
        default = False,
        doc = "Place Native Image's scratch files in a directory beside the action outputs, and remove it after " +
              "the build, instead of the executor's `/tmp`. For remote executors with a small `/tmp`; the " +
              "intermediate files are not outputs. Requires a POSIX execution platform.",
    ),
    "static_library": attr.bool(),
    "libc": attr.string(values = ["", "cosmo", "glibc", "musl"]),
    "cosmo_tools": attr.label_list(allow_files = True, cfg = "exec"),
    "llvm_tools": attr.label_list(allow_files = True, cfg = "exec"),
    "llvm_backend": attr.string(values = ["", "llvm", "bitcode"]),
    "gc": attr.string(),
    "march": attr.string(),
    "_x86_64": attr.label(default = Label("@platforms//cpu:x86_64")),
    "shared_library": attr.bool(
        mandatory = False,
        default = False,
    ),
    "allow_fallback": attr.bool(
        mandatory = False,
        default = False,
    ),
    "include_resources": attr.string(
        mandatory = False,
    ),
    "reflection_configurations": attr.label_list(allow_files = True),
    "reflection_configuration": attr.label(
        mandatory = False,
        allow_single_file = True,
    ),
    "jni_configurations": attr.label_list(allow_files = True),
    "jni_configuration": attr.label(
        mandatory = False,
        allow_single_file = True,
    ),
    "serialization_configurations": attr.label_list(allow_files = True),
    "serialization_configuration": attr.label(
        mandatory = False,
        allow_single_file = True,
    ),
    "debug": attr.bool(
        mandatory = False,
        default = False,
    ),
    "optimization_mode": attr.string(
        mandatory = False,
        values = [
            _NativeImageOptimization.DEFAULT,
            _NativeImageOptimization.NONE,
            _NativeImageOptimization.FASTBUILD,
            _NativeImageOptimization.SIZE,
            _NativeImageOptimization.OPTIMIZED_LEVEL_1,
            _NativeImageOptimization.OPTIMIZED_LEVEL_2,
            _NativeImageOptimization.OPTIMIZED_LEVEL_3,
        ],
    ),
    "coverage": attr.bool(
        mandatory = False,
        default = False,
    ),
    "initialize_at_build_time": attr.string_list(
        mandatory = False,
    ),
    "initialize_at_run_time": attr.string_list(
        mandatory = False,
    ),
    "native_features": attr.string_list(
        mandatory = False,
    ),
    "static_zlib": attr.label(
        providers = [[CcInfo]],
    ),
    "data": attr.label_list(
        allow_files = True,
    ),
    "additional_inputs": attr.label_list(
        allow_files = True,
    ),
    "configuration_file_directories": attr.label_list(
        doc = "Declared Native Image configuration-directory targets. Each target must resolve " +
              "to one non-empty, execution-root-relative directory (either a directory " +
              "TreeArtifact or files sharing one parent). Every resolved file is a direct " +
              "Native Image action input, and the rule emits one deterministic " +
              "`-H:ConfigurationFileDirectories=` path list. Use this for GraalVM's " +
              "directory-format reachability metadata; do not encode label paths in " +
              "`extra_args`.",
        allow_files = True,
        mandatory = False,
        default = [],
    ),
    "extra_args": attr.string_list(
        mandatory = False,
    ),
    "check_toolchains": attr.bool(
        default = True,
    ),
    "cc_toolchain_flags": attr.bool(doc = "Pass the resolved Unix C toolchain flags to the native compiler."),
    "c_compiler_option": attr.string_list(
        mandatory = False,
    ),
    "native_linker_option": attr.string_list(
        doc = "Extra linker options to forward via `-H:NativeLinkerOption=<value>`. Each list " +
              "entry produces one flag. Use this for `-Wl,...` directives or explicit `-l<name>` " +
              "entries; for static archives produced by `cc_library` targets, prefer `cc_deps` " +
              "which stages the archive as an input automatically.",
        mandatory = False,
    ),
    "cc_deps": attr.label_list(
        doc = "C/C++ static-archive deps to link into the produced binary or layer. Each entry " +
              "must provide `CcInfo`; the rule extracts the static library from each (preferring " +
              "PIC over non-PIC), stages it as a direct action input, and emits a matching " +
              "`-H:NativeLinkerOption=<archive-path>` so native-image's linker invocation pulls " +
              "it in. Use this to satisfy `@CFunction` / JNI references defined in companion " +
              "Rust / C / C++ libraries (typical `rust_static_library` outputs surface CcInfo). " +
              "Headers are action inputs on all platforms. On POSIX, dependencies with headers " +
              "also supply include directories for Native Image's C queries (`@CContext` directives). " +
              "Library link flags reach the native linker.",
        providers = [[CcInfo]],
        mandatory = False,
    ),
    "cc_deps_dynamic": attr.label_list(
        doc = "C/C++ dynamic-library deps (`.so`/`.dylib`/`.dll`) to link into the produced " +
              "binary or layer at native-image link time and resolve at runtime. Each entry " +
              "must provide `CcInfo`; the rule walks each linker input, picks the dynamic " +
              "library (`library.dynamic_library`, falling back to " +
              "`library.resolved_symlink_dynamic_library` when set — that's how `rules_cc` " +
              "surfaces unversioned `.so` names), and stages it adjacent to the produced " +
              "binary under a per-target `<target>.runtime_libs/` subdirectory. Native-image " +
              "is given `-L<staged-dir>` plus `-l<libname>` so ld performs normal SONAME " +
              "resolution; on Linux/macOS an `RPATH` of `$ORIGIN`/`@loader_path` is also " +
              "emitted (Windows uses the executable directory by default, so RPATH is " +
              "skipped). Use this for dynamic-image variants where the consumer expects a " +
              "runtime-loaded shared library, not a statically linked archive.",
        providers = [[CcInfo]],
        mandatory = False,
    ),
    "extra_headers": attr.string_list(
        doc = "Additional header filenames Native Image is expected to emit alongside the " +
              "shared library when `shared_library = True`. Each entry is a basename (no " +
              "directory component); the rule declares it as an output of the native-image " +
              "action and surfaces it via `CcInfo.compilation_context.headers`. Use this for " +
              "configurations where Native Image emits more than the canonical " +
              "`<image>.h` / `<image>_dynamic.h` per-image headers — e.g. when custom " +
              "`@CEntryPoint`-bearing features inject their own headers. Meaningless when " +
              "`shared_library = False`; the public macro rejects that combination.",
        mandatory = False,
        default = [],
    ),
    "executable_name": attr.string(
        mandatory = True,
    ),
    "emit_intermediate_dir": attr.bool(
        doc = "If True, declare a TreeArtifact and pass `-H:TempDirectory=<path>` so the " +
              "intermediate build directory (containing `<image>.o` etc.) is preserved as a " +
              "declared output. Used by downstream rules that need to repack native-image " +
              "object files into a static library.",
        mandatory = False,
        default = False,
    ),
    "relocate_polyglot_cache": attr.bool(
        doc = "If True, point the GraalVM polyglot internal-resource cache " +
              "(`polyglot.engine.userResourceCache`) at a subdirectory of the intermediate " +
              "build directory rather than its default `$HOME/.cache/org.graalvm.polyglot`. " +
              "Requires `emit_intermediate_dir = True` (the cache is written under that " +
              "TreeArtifact); it is a silent no-op otherwise. With the optimizing Truffle " +
              "runtime active, the native-image *builder* installs the `truffleattach` " +
              "resource into this cache at build time; on remote executors (RBE) where " +
              "`$HOME` and `/tmp` are not writable, the default location fails the build with " +
              "\"resource cache folder ... is not a readable and writable directory\" " +
              "(`JDKSupport`/`InternalResourceCache`). The intermediate dir is a declared " +
              "output and is writable on every executor, so routing the cache there fixes it. " +
              "Affects the builder JVM only (`-J-D`); the image's own runtime resource cache " +
              "(resolved from the executable location) is untouched.",
        mandatory = False,
        default = False,
    ),
    "emit_language_resources": attr.bool(
        doc = "If True, declare a TreeArtifact for the `<binary_dir>/resources/` tree that " +
              "native-image emits when `-H:+CopyLanguageResources` is set. Truffle languages " +
              "(GraalPy, Ruby, ...) read filesystem-rooted paths under this tree at startup " +
              "(e.g. GraalPy needs `python/python-home/lib/graalpy<ver>/` to resolve " +
              "`--python.{CoreHome,SysPrefix,StdLibHome,CAPI}`). The tree artifact is exposed " +
              "via `DefaultInfo.files` and runfiles so downstream `bazel run` / packaging " +
              "rules can stage it next to the binary. Caller must also pass " +
              "`-H:-IncludeLanguageResources -H:+CopyLanguageResources` in `extra_args`.",
        mandatory = False,
        default = False,
    ),
    "emit_obfuscation_mapping": attr.bool(
        doc = "If True, declare `<image-name>.obfuscation-mapping.json` (the obfuscation " +
              "symbol map native-image writes next to the binary when " +
              "`-H:AdvancedObfuscation=export-mapping` is in effect) as an output of the " +
              "native-image action, exposed via `OutputGroupInfo(obfuscation_mapping=...)`. " +
              "The file is NOT added to `DefaultInfo.files` — it can be tens of MiB, so only " +
              "output-group consumers pull it; plain consumers of the binary don't drag it " +
              "along. The mapping is not produced for every image, so this is opt-in: the " +
              "caller MUST also pass `-H:AdvancedObfuscation=export-mapping` in `extra_args` in " +
              "tandem, otherwise the declared output is never written and the build fails " +
              "(declared-but-unwritten output).",
        mandatory = False,
        default = False,
    ),
    "debug_info_file": attr.int(
        doc = "Whether to declare the separate `<image-name>.debug` file that `-g` builds write on " +
              "Linux. `1` always declares it, `0` never does, and `-1` (the default) declares it when " +
              "`debug` is on, the target is Linux, the toolchain's GraalVM is 23.0 or newer (which " +
              "split debug info out of the binary by default), and `extra_args` does not contain " +
              "`-H:-StripDebugInfo`. The file is in runfiles (and default outputs when forced), next to " +
              "the binary, so `gdb` finds it through `.gnu_debuglink`, and to the `debug_info` " +
              "output group.",
        mandatory = False,
        default = -1,
        values = [-1, 0, 1],
    ),
    "use_apple_support": attr.bool(
        doc = "On macOS, run `native-image` through `apple_support.run`, which needs a full Xcode " +
              "installation and passes the Xcode developer dir and SDK root to the C compiler. Set " +
              "to False to run it like on other platforms, e.g. with a C toolchain from " +
              "`toolchains_llvm` on machines without Xcode. Ignored elsewhere, and when the C " +
              "toolchain carries a sysroot (which never uses `apple_support`).",
        mandatory = False,
        default = True,
    ),
    "profiles": attr.label_list(
        allow_files = True,
        mandatory = False,
    ),
    "resource_configurations": attr.label_list(allow_files = True),
    "resource_configuration": attr.label(
        mandatory = False,
        allow_single_file = True,
    ),
    "proxy_configurations": attr.label_list(allow_files = True),
    "proxy_configuration": attr.label(
        mandatory = False,
        allow_single_file = True,
    ),
    "layers": attr.label_list(
        doc = "Parent GraalVM Native Image layer(s) to consume via `--layer-use`. Today: at most 1 entry.",
        providers = [[NativeImageLayerInfo]],
        mandatory = False,
        default = [],
    ),
    "_native_compiler_driver": attr.label(default = Label("//internal/native_image:native_compiler.sh"), allow_single_file = True),
    "_cc_toolchain": attr.label(
        default = Label(_BAZEL_CURRENT_CPP_TOOLCHAIN),
    ),
    "_linux_constraint": attr.label(
        default = Label(_LINUX_CONSTRAINT),
    ),
    "_macos_constraint": attr.label(
        default = Label(_MACOS_CONSTRAINT),
    ),
    "_windows_constraint": attr.label(
        default = Label(_WINDOWS_CONSTRAINT),
    ),
    "_sysroot_launcher_jar": attr.label(
        default = Label("//internal/native_image:sysroot_launcher.jar"),
        allow_single_file = True,
        cfg = "exec",
    ),
    "_sysroot_launcher": attr.label(
        default = Label("//internal/native_image:sysroot_launcher"),
        executable = True,
        cfg = "exec",
    ),
    "_xcode_config": attr.label(
        default = configuration_field(
            fragment = "apple",
            name = "xcode_config_label",
        ),
    ),
}

# Attribute set excluded from `native_image_layer` — these apply only to executable/shared-lib
# outputs, not layer archives.
_LAYER_EXCLUDED_ATTRS = [
    "runtime_data",
    "main_module",
    "build_output_json",
    "build_report",
    "stamp",
    "_report_tool",
    "_report_template",
    "runtime_jvm_flags",
    "main_class",
    "shared_library",
    "static_library",
    "libc",
    "cosmo_tools",
    "llvm_tools",
    "llvm_backend",
    "executable_name",
    "profiles",
    "extra_headers",
    "debug_info_file",
    "configuration_file_directories",
    "graalvm_sdk",
    "extra_outputs",
    "workspace_tmp",
]

_NATIVE_IMAGE_LAYER_ATTRS = {
    k: v
    for k, v in _NATIVE_IMAGE_ATTRS.items()
    if k not in _LAYER_EXCLUDED_ATTRS
}

_NATIVE_IMAGE_LAYER_ATTRS["directives"] = attr.string_list(
    doc = "Content filters emitted after `--layer-create=<path>,...`. Each entry must start with `package=`, `module=`, or `path=`.",
    mandatory = False,
    default = [],
)

def compiler_classpath(ctx, runtime_jars):
    """Keep hosted jars local to this invocation, outside layer propagation."""
    if not ctx.attr.build_time_deps:
        return runtime_jars
    return depset(transitive = [runtime_jars] + [
        dep[JavaInfo].full_compile_jars
        for dep in ctx.attr.build_time_deps
    ])

def compiler_environment(ctx, cc_env, is_linux, output):
    """Share ABI cache partitioning and launcher settings between layers and images.

    Args:
        ctx: Native Image rule context.
        cc_env: Environment supplied by the selected C toolchain.
        is_linux: Whether this targets Linux.
        output: Primary compiler output.

    Returns:
        A new action environment dictionary.
    """
    env = dict(cc_env)
    abi = ctx.attr._target_abi[BuildSettingInfo].value
    if abi:
        env["RULES_GRAALVM_TARGET_ABI"] = abi
    if ctx.attr.isolated_build:
        if not is_linux:
            fail("isolated_build requires Linux. Use select() for other platforms.")
        env["RULES_GRAALVM_SCRATCH_PARENT"] = output.dirname
    if is_linux:
        env["LC_CTYPE"] = "C.UTF-8"
    return env

def compiler_tools(ctx, toolchain):
    """Resolve the compiler and its matching inputs together for images and layers.

    Args:
        ctx: Native Image rule context.
        toolchain: Resolved GraalVM SDK.

    Returns:
        The executable, input depset and launcher configuration.
    """
    override = ctx.executable.native_image_tool
    reduced = getattr(toolchain, "native_image_files", None)
    if override or ctx.attr.debug or "-g" in ctx.attr.extra_args or not reduced:
        return struct(
            executable = override or toolchain.native_image_bin.files_to_run,
            files = toolchain.gvm_files[DefaultInfo].files,
            stamp = None,
            java = None,
        )

    # Resolve the capability in the execution configuration, never from the
    # target CPU or whether the client happens to have a remote cache.
    stamp_group = getattr(toolchain, "sdk_stamp", None)
    stamps = stamp_group[DefaultInfo].files.to_list() if stamp_group else []
    stamp = stamps[0] if stamps else None
    return struct(
        executable = stamp or toolchain.native_image_bin.files_to_run,
        files = depset(stamps) if stamp else reduced[DefaultInfo].files,
        stamp = stamp,
        java = getattr(toolchain, "java_bin", None),
    )

def compiler_launcher(ctx, compiler, sysroot):
    """Run the launcher with the SDK's Java when the toolchain provides it.

    Args:
        ctx: Native Image rule context.
        compiler: Result of compiler_tools.
        sysroot: Path passed to the C compiler, or the empty string.

    Returns:
        The executable, helper files and argument prefix for the action.
    """
    args = ctx.actions.args()
    jar = ctx.file._sysroot_launcher_jar
    if compiler.stamp:
        executable = compiler.stamp
        tools = [jar]
        args.add("--rules-graalvm-launcher")
        args.add(jar)
    else:
        native_image = ctx.attr.native_image_tool[DefaultInfo].files_to_run if ctx.executable.native_image_tool else compiler.executable
        tools = [native_image]
        if compiler.java:
            executable = compiler.java[DefaultInfo].files_to_run
            tools.append(jar)
            args.add("-cp", jar)
            args.add("build.bazel.rules_graalvm.SysrootLauncher")
        else:
            executable = ctx.executable._sysroot_launcher
        args.add(native_image.executable.path)
    args.add(sysroot)
    return struct(executable = executable, tools = tools, args = args)

def _prepare_bin_name(
        name,
        bin_postfix = None):
    """Handle postfix for the output binary on various platforms."""
    if bin_postfix and not name.endswith(bin_postfix):
        return "%s%s" % (name, bin_postfix)
    return name

def _prepare_native_image_rule_context(
        ctx,
        args,
        classpath_depset,
        direct_inputs,
        c_compiler_path,
        gvm_toolchain = None,
        bin_postfix = None,
        propagated = None,
        output_directory = False,
        extra_args = None):
    """Prepare a `native-image` build context."""

    out_bin_name = ctx.attr.executable_name.replace("%target%", ctx.attr.name)
    filename = _prepare_bin_name(out_bin_name, bin_postfix)
    if getattr(ctx.attr, "static_library", False):
        if "/" in filename or "\\" in filename:
            fail("static_library requires an image basename")
        if not filename.startswith("lib"):
            filename = "lib" + filename
        if not output_directory:
            filename = ctx.label.name + ".archive/" + filename
    if output_directory:
        if not filename or filename in (".", "..") or "/" in filename or "\\" in filename:
            fail("executable_name must be a basename for a Native Image output directory")
        output = ctx.actions.declare_directory(ctx.label.name + ".image")
        binary = struct(basename = filename, dirname = output.path)
    else:
        # Only opt-in C/C++ exports need isolated directories for graal_isolate.h.
        if ctx.attr.shared_library and ctx.attr.emit_cc_info:
            if "/" in filename or "\\" in filename:
                fail("emit_cc_info requires executable_name to be a basename")
            filename = ctx.label.name + ".shared/" + filename
        output = ctx.actions.declare_file(filename)
        binary = output

    # TODO: This check really should be on the exec platform, not the target platform, but that
    # requires going through a separate rule. Since GraalVM doesn't support cross-compilation, the
    # distinction doesn't matter for now.
    if ctx.target_platform_has_constraint(ctx.attr._windows_constraint[platform_common.ConstraintValueInfo]):
        path_list_separator = ";"
    else:
        path_list_separator = ":"

    _assemble_native_build_options(
        ctx,
        args,
        binary,
        classpath_depset,
        direct_inputs,
        c_compiler_path,
        path_list_separator,
        gvm_toolchain,
        bin_postfix,
        propagated = propagated,
        extra_args = extra_args,
    )
    return output

## Exports.

# buildifier: disable=name-conventions
NativeImageOptimization = _NativeImageOptimization

RULES_REPO = _RULES_REPO
DEFAULT_GVM_REPO = _DEFAULT_GVM_REPO
DEBUG_CONDITION = _DEBUG_CONDITION
COVERAGE_CONDITION = _COVERAGE_CONDITION
OPTIMIZATION_MODE_CONDITION = _OPTIMIZATION_MODE_CONDITION
GVM_TOOLCHAIN_TYPE = _GVM_TOOLCHAIN_TYPE
BAZEL_CPP_TOOLCHAIN_TYPE = _BAZEL_CPP_TOOLCHAIN_TYPE
BAZEL_CURRENT_CPP_TOOLCHAIN = _BAZEL_CURRENT_CPP_TOOLCHAIN
MACOS_CONSTRAINT = _MACOS_CONSTRAINT
WINDOWS_CONSTRAINT = _WINDOWS_CONSTRAINT
NATIVE_IMAGE_ATTRS = _NATIVE_IMAGE_ATTRS
NATIVE_IMAGE_LAYER_ATTRS = _NATIVE_IMAGE_LAYER_ATTRS
prepare_native_image_rule_context = _prepare_native_image_rule_context
