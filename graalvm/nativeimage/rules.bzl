"Rules for building native binaries using the GraalVM `native-image` tool."

load(
    "@bazel_skylib//lib:dicts.bzl",
    "dicts",
)
load(
    "//internal/native_image:rules.bzl",
    _BAZEL_CPP_TOOLCHAIN_TYPE = "BAZEL_CPP_TOOLCHAIN_TYPE",
    _DEBUG = "DEBUG_CONDITION",
    _GVM_TOOLCHAIN_TYPE = "GVM_TOOLCHAIN_TYPE",
    _NATIVE_IMAGE_ATTRS = "NATIVE_IMAGE_ATTRS",
    _OPTIMIZATION_MODE = "OPTIMIZATION_MODE_CONDITION",
    _graal_binary_implementation = "graal_binary_implementation",
)
load(
    "//internal/native_image:settings.bzl",
    "NativeImageInfo",
)
load(
    "//internal/reachability:reachability.bzl",
    _reachability_metadata = "reachability_metadata",
)

_DEFAULT_NATIVE_IMAGE_SETTINGS = Label("@rules_graalvm//internal/native_image:defaults")

_DEFAULT_CHECK_TOOLCHAINS_CONDITION = select({
    "@bazel_tools//src/conditions:windows": True,
    "//conditions:default": False,
})

_EXEUCTABLE_NAME_CONDITION = select({
    "@bazel_tools//src/conditions:windows": "%target%-bin.exe",
    "//conditions:default": "%target%-bin",
})

def _directory_implementation(ctx):
    return _graal_binary_implementation(ctx, output_directory = True)

def _image_rule(implementation, executable, test = False):
    return rule(
        implementation = implementation,
        attrs = dicts.add(_NATIVE_IMAGE_ATTRS, **{
            "native_image_tool": attr.label(
                cfg = "exec",
                allow_files = True,
                executable = True,
                mandatory = False,
            ),
            "native_image_settings": attr.label_list(
                providers = [[NativeImageInfo]],
                mandatory = False,
                default = [_DEFAULT_NATIVE_IMAGE_SETTINGS],
            ),
        }),
        executable = executable,
        test = test,
        fragments = [
            "apple",
            "cpp",
            "java",
            "platform",
            "xcode",
        ],
        toolchains = [
            _BAZEL_CPP_TOOLCHAIN_TYPE,
            _GVM_TOOLCHAIN_TYPE,
        ],
    )

_native_image = _image_rule(_graal_binary_implementation, executable = True)
_native_image_test = _image_rule(_graal_binary_implementation, executable = True, test = True)
_native_archive = _image_rule(_graal_binary_implementation, executable = False)
_native_image_directory = _image_rule(_directory_implementation, executable = False)

def _validate_layers(layers, target_name):
    if len(layers) > 1:
        fail(
            "`layers` accepts at most 1 parent layer today; got %d on '%s': %s" % (
                len(layers),
                target_name,
                layers,
            ),
        )

# Exports.
# (scheduler request in GiB, builder heap in GiB). Leave room for native compiler and linker allocations.
_BUILD_MEMORY = {
    "small": (16, 10),
    "standard": (32, 20),
    "heavy": (48, 30),
}

def native_image(
        name,
        deps,
        main_class = None,
        executable_name = None,
        include_resources = None,
        reflection_configuration = None,
        jni_configuration = None,
        initialize_at_build_time = [],
        initialize_at_run_time = [],
        native_features = [],
        debug = _DEBUG,
        optimization_mode = _OPTIMIZATION_MODE,
        shared_library = None,
        static_zlib = None,
        c_compiler_option = [],
        data = [],
        additional_inputs = [],
        extra_args = [],
        allow_fallback = False,
        check_toolchains = _DEFAULT_CHECK_TOOLCHAINS_CONDITION,
        native_image_tool = None,  # uses toolchains by default
        native_image_settings = [_DEFAULT_NATIVE_IMAGE_SETTINGS],
        resource_configuration = None,
        proxy_configuration = None,
        profiles = [],
        resolve_upstream_reachability_metadata = False,
        native_linker_option = [],
        cc_deps = [],
        cc_deps_dynamic = [],
        extra_headers = [],
        configuration_file_directories = [],
        layers = [],
        emit_intermediate_dir = False,
        emit_obfuscation_mapping = False,
        debug_info_file = -1,
        use_apple_support = True,
        emit_cc_info = None,
        output_directory = False,
        cc_toolchain_flags = False,
        static_library = False,
        libc = "",
        cosmo_tools = [],
        llvm_tools = [],
        llvm_backend = "",
        gc = "",
        reflection_configurations = [],
        jni_configurations = [],
        serialization_configurations = [],
        proxy_configurations = [],
        resource_configurations = [],
        march = "",
        inherit_javac_module_flags = False,
        isolated_build = False,
        build_time_deps = [],
        builder_jvm_flags = [],
        runtime_data = [],
        runtime_jvm_flags = [],
        main_module = "",
        build_output_json = False,
        build_report = False,
        stamp = 0,
        graalvm_sdk = None,
        extra_outputs = [],
        workspace_tmp = False,
        build_memory = None,
        **kwargs):
    """Generates and compiles a GraalVM native image from a Java library target.

    Args:
        name: Name of the target; required.
        deps: Dependency `java_library` targets to assemble the classpath from. Mandatory.
        main_class: Entrypoint main class to build from; mandatory unless building a shared library.
        executable_name: Set the name of the output binary; defaults to `%target%-bin`, or `%target%-bin.exe` on Windows.
            The special string `%target%`, if present, is replaced with `name`.
        include_resources: Glob to pass to `IncludeResources`. No default; optional.
        reflection_configuration: Reflection configuration file. No default; optional.
        jni_configuration: JNI configuration file. No default; optional.
        initialize_at_build_time: Classes or patterns to pass to `--initialize-at-build-time`. No default; optional.
        initialize_at_run_time: Classes or patterns to pass to `--initialize-at-run-time`. No default; optional.
        native_features: GraalVM `Feature` classes to include and apply. No default; optional.
        debug: Whether to include debug symbols; by default, this flag's state is managed by Bazel. Passing
            `--compilation_mode=dbg` is sufficient to flip this to `True`, or it can be overridden via this parameter.
        optimization_mode: Behaves the same as `debug`; normally, this flag's state is managed by Bazel. Passing
            `--compilation_mode=fastbuild|opt|dbg` is sufficient to set this flag, or it can be overridden via this
            parameter.
            Accepted values map to `native-image -O<value>`: `0` (no optimization), `b` (fast build), `s` (size),
            `1`, `2`, or `3`; an empty string passes no flag.
        emit_cc_info: Expose C headers and CcInfo in a target-specific directory for shared libraries.
        shared_library: Build a shared library binary instead of an executable.
        static_zlib: A cc_library or cc_import target that provides zlib as a static library.
            On Linux, this is used when Graal statically links zlib into the binary, e.g. with
            `-H:+StaticExecutableWithDynamicLibC`.
        cc_toolchain_flags: Pass the selected Unix C toolchain compile and link flags to Native Image.
        c_compiler_option: Extra C compiler options to pass through `native-image`. No default; optional.
        native_linker_option: Extra linker options forwarded as `-H:NativeLinkerOption=<value>`. Each entry produces one flag; use for `-Wl,...` directives or explicit `-l<name>`. No default; optional.
        cc_deps: `cc_library` / `cc_import` targets whose static archives should be linked into the produced image. The rule extracts each archive (preferring PIC), stages it as an action input, and emits a matching `-H:NativeLinkerOption=<archive>` flag. Use this to satisfy `@CFunction` / JNI references defined in companion Rust / C / C++ libraries. No default; optional.
        cc_deps_dynamic: `cc_library` / `cc_import` targets whose dynamic libraries (`.so` / `.dylib` / `.dll`) should be linked into the produced binary at native-image link time and resolved at runtime. Each dep's dynamic library is staged adjacent to the binary under `<target>.runtime_libs/`, and on Linux/macOS an RPATH (`$ORIGIN` / `@loader_path`) is embedded so the loader finds it without environment setup. Use this for dynamic-image variants where the consumer expects a runtime-loaded shared library, not a statically linked archive. No default; optional.
        extra_headers: Additional header filenames Native Image is expected to emit alongside
            the shared library. Only valid when `shared_library = True`. Each entry is a basename
            and is declared as an output of the native-image action; the rule surfaces it via
            `CcInfo.compilation_context.headers`. No default; optional.
        data: Data files to make available during the compilation. No default; optional.
        additional_inputs: Additional files to make available to the Native Image build action. `$(execpath LABEL)` references
            to these files in `extra_args` are expanded. No default; optional.
        configuration_file_directories: Declared targets that each represent one Native Image
            configuration directory. Each target must expose one directory TreeArtifact or files
            sharing one execution-root-relative parent. The rule declares every resolved file as
            an action input and emits a deterministic, platform-separated
            `-H:ConfigurationFileDirectories=` argument. Use this for directory-format
            reachability metadata; do not expand labels through `extra_args`.
        extra_args: Extra `native-image` args to pass. Last wins. No default; optional.
        allow_fallback: Whether to allow fall-back to a partial native image; defaults to `False`.
        check_toolchains: Whether to perform toolchain checks in `native-image`; defaults to `True` on Windows, `False` otherwise.
        native_image_tool: Specific `native-image` executable target to use.
        native_image_settings: Suite(s) of Native Image build settings to use.
        profiles: Profiles to use for profile-guided optimization (PGO) and obtained from a native image compiled with `--pgo-instrument`.
        resource_configuration: Resource configuration file. No default; optional.
        proxy_configuration: Proxy configuration file. No default; optional.
        layers: Parent GraalVM Native Image layer(s) to consume via `--layer-use`. Today accepts at most 1 entry. Entries must be `native_image_layer` targets.
        emit_intermediate_dir: If True, preserve native-image's intermediate build directory as a TreeArtifact output (exposed via `OutputGroupInfo(intermediate_dir=...)`) and pass `-H:TempDirectory=<path>` to direct native-image to use it. Enables downstream rules (e.g., staticlib repackers) to consume the intermediate `<image>.o` file.
        emit_obfuscation_mapping: If True, declare `<image-name>.obfuscation-mapping.json` (the obfuscation symbol map native-image writes next to the binary when `-H:AdvancedObfuscation=export-mapping` is set) as an output, exposed via `OutputGroupInfo(obfuscation_mapping=...)`. Not added to `DefaultInfo.files` (the map can be tens of MiB). Opt-in: the caller must also pass `-H:AdvancedObfuscation=export-mapping` in `extra_args` in tandem, or the declared output is never written and the build fails.
        debug_info_file: Whether to declare the separate `<image-name>.debug` file that `-g` builds write on Linux, so Bazel keeps it next to the binary for `gdb`. `-1` (default) declares it automatically for debug builds on Linux with GraalVM 23 or newer, unless `extra_args` contains `-H:-StripDebugInfo`; `1` always declares it; `0` never does. Available in runfiles and the `debug_info` output group. Only explicit `1` adds it to default files.
        use_apple_support: On macOS, run `native-image` through `apple_support`, which needs a full Xcode installation. Set to `False` to build without Xcode, e.g. with a `toolchains_llvm` C toolchain. Defaults to `True`.
        resolve_upstream_reachability_metadata: Whether to resolve curated reachability metadata for the Maven coordinates this image transitively depends on; Defaults to `False`.
        output_directory: Return the complete Native Image output directory, including generated headers, libraries, and requested reports. The target is a directory artifact for packaging. executable_name selects the image basename.
        static_library: Emit an Elide --static-lib archive and CcInfo. Requires a capable SDK.
        libc: Native Image libc selection. Use cosmo for a Linux x86-64 APE.
        cosmo_tools: Execution-platform files including x86_64-unknown-cosmo-cc and the complete Cosmo toolchain.
        llvm_tools: Execution-platform files including opt and the LLVM runtime libraries.
        llvm_backend: Select llvm or bitcode with the Elide LLVM overlay.
        gc: Native Image garbage collector, for example shenandoah.
        reflection_configurations: Additional reflection configuration files or filegroups.
        jni_configurations: Additional JNI configuration files or filegroups.
        serialization_configurations: Additional serialization configuration files or filegroups.
        proxy_configurations: Additional proxy configuration files or filegroups.
        resource_configurations: Additional resource configuration files or filegroups.
        march: Native Image CPU target. Cosmo defaults to compatibility.
        build_memory: Optional builder memory profile. Small, standard and heavy profiles
            request 16, 32 and 48 GiB via EstimatedMemory and pass 10, 20 and 30 GiB
            respectively to the builder JVM. Use lowercase names. The execution service
            must honor the request. Leave unset for custom or configurable sizing.
            This leaves the generated application's runtime heap unchanged.
        inherit_javac_module_flags: Forward --add-exports, --add-reads and --add-modules from direct Java dependencies.
        isolated_build: Give the Linux builder a temporary home, JVM temp directory and polyglot cache.
        build_time_deps: Direct Java implementation jars for hosted features, including neverlink dependencies.
        builder_jvm_flags: Flags for the JVM running the compiler, such as -Xmx4g.
        runtime_data: Runtime-only files and runfiles. Changes leave the compiler action cached.
        runtime_jvm_flags: Native runtime defaults for -Xmx, -Xms and -Xss.
        main_module: JPMS entry module on modulepath. Supply main_class unless the module defines one.
        build_output_json: Declare Native Image statistics in the build_output_json output group.
        build_report: Render an offline HTML build_report from compiler JSON statistics.
        stamp: Expose stable workspace status in the build_status output group. Use 1 to enable,
            0 to disable (default), or -1 to follow --stamp. Does not modify the executable.
        graalvm_sdk: Optional SDK (an SDK repository's `:gvm` target) replacing the resolved toolchain for
            this image, with all of its declared inputs.
        extra_outputs: File names Native Image writes beside the binary that the image loads at run time,
            declared as outputs and provided in its runfiles and `extra_files` output group.
        workspace_tmp: Keep Native Image's scratch files beside the outputs instead of the executor's `/tmp`.
        **kwargs: Extra keyword arguments are passed to the underlying `native_image` rule.
    """

    if build_memory != None:
        if type(build_memory) != "string" or build_memory not in _BUILD_MEMORY:
            fail("build_memory must be small, standard or heavy")
        request, heap = _BUILD_MEMORY[build_memory]
        props = kwargs.get("exec_properties", {})
        if type(props) != "dict" or type(extra_args) not in ("list", "tuple") or type(builder_jvm_flags) not in ("list", "tuple"):
            fail("build_memory requires static exec_properties, extra_args and builder_jvm_flags")
        if any([key.lower().split(".")[-1] == "estimatedmemory" for key in props]):
            fail("choose either build_memory or an explicit EstimatedMemory request")
        for arg in list(extra_args) + ["-J" + flag for flag in builder_jvm_flags]:
            if arg.startswith(("-J-Xmx", "-J-XX:MaxHeapSize=", "-J-XX:MaxRAM", "-J-XX:MaximumHeapSizePercent=")):
                fail("choose either build_memory or an explicit JVM heap setting")
        kwargs["exec_properties"] = dict(props, EstimatedMemory = "%dGB" % request)
        builder_jvm_flags = list(builder_jvm_flags) + ["-Xmx%dg" % heap]

    as_test = kwargs.pop("_as_test", False)
    if as_test and (static_library or shared_library or output_directory):
        fail("native_image_test requires an executable image")
    _validate_layers(layers, name)

    if executable_name == None:
        executable_name = "%target%" if static_library else _EXEUCTABLE_NAME_CONDITION
    if output_directory and (emit_cc_info or extra_headers):
        fail("output_directory packages all files together. Omit emit_cc_info and extra_headers or use a library target.")
    if emit_cc_info and not (shared_library or static_library):
        fail("emit_cc_info requires shared_library or static_library")
    if emit_cc_info == None:
        emit_cc_info = (static_library and not output_directory) or bool(extra_headers)
    elif extra_headers and not emit_cc_info:
        fail("extra_headers requires emit_cc_info = True")
    if static_library and (shared_library or main_class or layers or cc_deps_dynamic):
        fail("static_library cannot be combined with shared_library, main_class, layers or cc_deps_dynamic")
    if extra_headers and not (shared_library or static_library):
        fail(
            ("`extra_headers` is only valid when `shared_library = True` " +
             "(target '%s' has shared_library=%s and extra_headers=%s). " +
             "Set `shared_library = True` or remove `extra_headers`.") % (
                name,
                shared_library,
                extra_headers,
            ),
        )

    if resolve_upstream_reachability_metadata:
        _reachability_metadata(
            name = "%s.reachability" % name,
            deps = deps,
            # keep the helper consistent with the image: a `testonly` image may only depend on
            # `testonly` targets, and `manual`/incompatible images must not leak a buildable target.
            testonly = kwargs.get("testonly"),
            tags = kwargs.get("tags"),
            target_compatible_with = kwargs.get("target_compatible_with"),
            visibility = ["//visibility:private"],
        )
        deps = deps + [":%s.reachability" % name]

    image_rule = _native_image
    if output_directory:
        image_rule = _native_image_directory
    elif static_library:
        image_rule = _native_archive
    elif as_test:
        image_rule = _native_image_test
    image_rule(
        name = name,
        deps = deps,
        main_class = main_class,
        include_resources = include_resources,
        reflection_configuration = reflection_configuration,
        jni_configuration = jni_configuration,
        initialize_at_build_time = initialize_at_build_time,
        initialize_at_run_time = initialize_at_run_time,
        native_features = native_features,
        debug = debug,
        optimization_mode = optimization_mode,
        shared_library = shared_library,
        emit_cc_info = emit_cc_info,
        static_library = static_library,
        libc = libc,
        cosmo_tools = cosmo_tools,
        llvm_tools = llvm_tools,
        llvm_backend = llvm_backend,
        gc = gc,
        reflection_configurations = reflection_configurations,
        jni_configurations = jni_configurations,
        serialization_configurations = serialization_configurations,
        proxy_configurations = proxy_configurations,
        resource_configurations = resource_configurations,
        march = march,
        data = data,
        additional_inputs = additional_inputs,
        configuration_file_directories = configuration_file_directories,
        extra_args = extra_args,
        check_toolchains = check_toolchains,
        static_zlib = static_zlib,
        c_compiler_option = c_compiler_option,
        cc_toolchain_flags = cc_toolchain_flags,
        native_linker_option = native_linker_option,
        cc_deps = cc_deps,
        cc_deps_dynamic = cc_deps_dynamic,
        extra_headers = extra_headers,
        allow_fallback = allow_fallback,
        executable_name = executable_name,
        native_image_tool = native_image_tool,
        native_image_settings = native_image_settings,
        profiles = profiles,
        resource_configuration = resource_configuration,
        proxy_configuration = proxy_configuration,
        layers = layers,
        emit_intermediate_dir = emit_intermediate_dir,
        emit_obfuscation_mapping = emit_obfuscation_mapping,
        debug_info_file = debug_info_file,
        use_apple_support = use_apple_support,
        inherit_javac_module_flags = inherit_javac_module_flags,
        isolated_build = isolated_build,
        build_time_deps = build_time_deps,
        builder_jvm_flags = builder_jvm_flags,
        runtime_data = runtime_data,
        runtime_jvm_flags = runtime_jvm_flags,
        main_module = main_module,
        build_output_json = build_output_json,
        build_report = build_report,
        stamp = select({
            "@rules_graalvm//internal/conditions/tools:stamp": 1,
            "//conditions:default": 0,
        }) if stamp == -1 else stamp,
        graalvm_sdk = graalvm_sdk,
        extra_outputs = extra_outputs,
        workspace_tmp = workspace_tmp,
        **kwargs
    )

def native_image_test(name, deps, main_class, **kwargs):
    """Run a native main method as a Bazel test. A nonzero exit fails the test.

    Args:
        name: Test target name.
        deps: Java libraries containing the test and its dependencies.
        main_class: Fully qualified class containing the main method.
        **kwargs: Native Image and Bazel test attributes, such as size and timeout.
    """
    kwargs["testonly"] = True
    native_image(name = name, deps = deps, main_class = main_class, _as_test = True, **kwargs)

def native_image_shared_library(name, deps, **kwargs):
    """Build a shared library with CcInfo for Java code exporting C entry points.

    Args:
        name: Library target name.
        deps: Java libraries containing the exported entry points.
        **kwargs: Native Image attributes. Set emit_cc_info to False for a library without C headers.
    """
    if "shared_library" in kwargs:
        fail("native_image_shared_library already selects shared_library = True")
    if "emit_cc_info" not in kwargs:
        kwargs["emit_cc_info"] = not kwargs.get("output_directory", False)
    native_image(name = name, deps = deps, shared_library = True, **kwargs)
