<!-- Generated with Stardoc: http://skydoc.bazel.build -->

Target rule definitions, intended for use by rule users.

<a id="native_image_layer_import"></a>

## native_image_layer_import

<pre>
load("@rules_graalvm//graalvm:defs.bzl", "native_image_layer_import")

native_image_layer_import(<a href="#native_image_layer_import-name">name</a>, <a href="#native_image_layer_import-src">src</a>, <a href="#native_image_layer_import-classpath">classpath</a>, <a href="#native_image_layer_import-embedded_libraries">embedded_libraries</a>, <a href="#native_image_layer_import-library_name">library_name</a>, <a href="#native_image_layer_import-modulepath">modulepath</a>,
                          <a href="#native_image_layer_import-parent">parent</a>, <a href="#native_image_layer_import-runtime_libraries">runtime_libraries</a>)
</pre>

Import a prebuilt .nil bundle with its matching runtime jars and optional parent layer.

**ATTRIBUTES**


| Name  | Description | Type | Mandatory | Default |
| :------------- | :------------- | :------------- | :------------- | :------------- |
| <a id="native_image_layer_import-name"></a>name |  A unique name for this target.   | <a href="https://bazel.build/concepts/labels#target-names">Name</a> | required |  |
| <a id="native_image_layer_import-src"></a>src |  -   | <a href="https://bazel.build/concepts/labels">Label</a> | required |  |
| <a id="native_image_layer_import-classpath"></a>classpath |  -   | <a href="https://bazel.build/concepts/labels">List of labels</a> | optional |  `[]`  |
| <a id="native_image_layer_import-embedded_libraries"></a>embedded_libraries |  Additional library basenames to extract from a self-contained intermediate bundle for runtime staging.   | List of strings | optional |  `[]`  |
| <a id="native_image_layer_import-library_name"></a>library_name |  Embedded library basename when it differs from the archive stem and platform suffix.   | String | optional |  `""`  |
| <a id="native_image_layer_import-modulepath"></a>modulepath |  -   | <a href="https://bazel.build/concepts/labels">List of labels</a> | optional |  `[]`  |
| <a id="native_image_layer_import-parent"></a>parent |  -   | <a href="https://bazel.build/concepts/labels">Label</a> | optional |  `None`  |
| <a id="native_image_layer_import-runtime_libraries"></a>runtime_libraries |  -   | <a href="https://bazel.build/concepts/labels">List of labels</a> | optional |  `[]`  |


<a id="native_image_settings"></a>

## native_image_settings

<pre>
load("@rules_graalvm//graalvm:defs.bzl", "native_image_settings")

native_image_settings(<a href="#native_image_settings-name">name</a>, <a href="#native_image_settings-builder_jvm_flags">builder_jvm_flags</a>, <a href="#native_image_settings-compiler_backend">compiler_backend</a>, <a href="#native_image_settings-gc">gc</a>, <a href="#native_image_settings-libc">libc</a>, <a href="#native_image_settings-march">march</a>, <a href="#native_image_settings-opt">opt</a>,
                      <a href="#native_image_settings-runtime_jvm_flags">runtime_jvm_flags</a>)
</pre>



**ATTRIBUTES**


| Name  | Description | Type | Mandatory | Default |
| :------------- | :------------- | :------------- | :------------- | :------------- |
| <a id="native_image_settings-name"></a>name |  A unique name for this target.   | <a href="https://bazel.build/concepts/labels#target-names">Name</a> | required |  |
| <a id="native_image_settings-builder_jvm_flags"></a>builder_jvm_flags |  Common JVM options for the Native Image builder.   | List of strings | optional |  `[]`  |
| <a id="native_image_settings-compiler_backend"></a>compiler_backend |  Compiler backend to build against. Defaults to native C compiler.   | String | optional |  `"native"`  |
| <a id="native_image_settings-gc"></a>gc |  Native Image garbage collector, e.g. serial, G1 or shenandoah.   | String | optional |  `""`  |
| <a id="native_image_settings-libc"></a>libc |  Libc to build against. Defaults to `glibc` per GraalVM docs.   | String | optional |  `"glibc"`  |
| <a id="native_image_settings-march"></a>march |  Native Image target CPU, e.g. compatibility or native.   | String | optional |  `""`  |
| <a id="native_image_settings-opt"></a>opt |  Optimization mode to use. Defaults to `2` per GraalVM docs.   | String | optional |  `"2"`  |
| <a id="native_image_settings-runtime_jvm_flags"></a>runtime_jvm_flags |  Native runtime heap and stack defaults.   | List of strings | optional |  `[]`  |


<a id="native_image_trace"></a>

## native_image_trace

<pre>
load("@rules_graalvm//graalvm:defs.bzl", "native_image_trace")

native_image_trace(<a href="#native_image_trace-name">name</a>, <a href="#native_image_trace-deps">deps</a>, <a href="#native_image_trace-data">data</a>, <a href="#native_image_trace-jvm_flags">jvm_flags</a>, <a href="#native_image_trace-main_class">main_class</a>, <a href="#native_image_trace-program_args">program_args</a>)
</pre>

Run a deterministic JVM workload during the build with the GraalVM agent.

Pass the output to configuration_file_directories. Only trace trusted programs with
declared inputs. The agent records observed paths and cannot prove completeness.

**ATTRIBUTES**


| Name  | Description | Type | Mandatory | Default |
| :------------- | :------------- | :------------- | :------------- | :------------- |
| <a id="native_image_trace-name"></a>name |  A unique name for this target.   | <a href="https://bazel.build/concepts/labels#target-names">Name</a> | required |  |
| <a id="native_image_trace-deps"></a>deps |  -   | <a href="https://bazel.build/concepts/labels">List of labels</a> | required |  |
| <a id="native_image_trace-data"></a>data |  -   | <a href="https://bazel.build/concepts/labels">List of labels</a> | optional |  `[]`  |
| <a id="native_image_trace-jvm_flags"></a>jvm_flags |  -   | List of strings | optional |  `[]`  |
| <a id="native_image_trace-main_class"></a>main_class |  -   | String | required |  |
| <a id="native_image_trace-program_args"></a>program_args |  -   | List of strings | optional |  `[]`  |


<a id="reachability_metadata"></a>

## reachability_metadata

<pre>
load("@rules_graalvm//graalvm:defs.bzl", "reachability_metadata")

reachability_metadata(<a href="#reachability_metadata-name">name</a>, <a href="#reachability_metadata-deps">deps</a>, <a href="#reachability_metadata-repository">repository</a>)
</pre>

Resolves curated upstream reachability metadata for a target's Maven dependencies.

**ATTRIBUTES**


| Name  | Description | Type | Mandatory | Default |
| :------------- | :------------- | :------------- | :------------- | :------------- |
| <a id="reachability_metadata-name"></a>name |  A unique name for this target.   | <a href="https://bazel.build/concepts/labels#target-names">Name</a> | required |  |
| <a id="reachability_metadata-deps"></a>deps |  Targets whose transitive `maven_coordinates` tags are resolved.   | <a href="https://bazel.build/concepts/labels">List of labels</a> | optional |  `[]`  |
| <a id="reachability_metadata-repository"></a>repository |  Pinned `oracle/graalvm-reachability-metadata` snapshot archive.   | <a href="https://bazel.build/concepts/labels">Label</a> | optional |  `"@graalvm_reachability_metadata//file"`  |


<a id="web_image"></a>

## web_image

<pre>
load("@rules_graalvm//graalvm:defs.bzl", "web_image")

web_image(<a href="#web_image-name">name</a>, <a href="#web_image-deps">deps</a>, <a href="#web_image-data">data</a>, <a href="#web_image-builder_deps">builder_deps</a>, <a href="#web_image-builder_jars">builder_jars</a>, <a href="#web_image-extra_args">extra_args</a>, <a href="#web_image-graalvm_sdk">graalvm_sdk</a>, <a href="#web_image-image_name">image_name</a>,
          <a href="#web_image-main_class">main_class</a>, <a href="#web_image-wasm_as">wasm_as</a>)
</pre>

Compiles Java libraries to a matched .js/.js.wasm pair. The SDK, assembler, classpath and builder modules are declared inputs; no host installation or network is required by the action.

**ATTRIBUTES**


| Name  | Description | Type | Mandatory | Default |
| :------------- | :------------- | :------------- | :------------- | :------------- |
| <a id="web_image-name"></a>name |  A unique name for this target.   | <a href="https://bazel.build/concepts/labels#target-names">Name</a> | required |  |
| <a id="web_image-deps"></a>deps |  -   | <a href="https://bazel.build/concepts/labels">List of labels</a> | required |  |
| <a id="web_image-data"></a>data |  -   | <a href="https://bazel.build/concepts/labels">List of labels</a> | optional |  `[]`  |
| <a id="web_image-builder_deps"></a>builder_deps |  -   | <a href="https://bazel.build/concepts/labels">List of labels</a> | optional |  `[]`  |
| <a id="web_image-builder_jars"></a>builder_jars |  -   | <a href="https://bazel.build/concepts/labels">List of labels</a> | optional |  `[]`  |
| <a id="web_image-extra_args"></a>extra_args |  -   | List of strings | optional |  `[]`  |
| <a id="web_image-graalvm_sdk"></a>graalvm_sdk |  -   | <a href="https://bazel.build/concepts/labels">Label</a> | optional |  `None`  |
| <a id="web_image-image_name"></a>image_name |  -   | String | optional |  `"image"`  |
| <a id="web_image-main_class"></a>main_class |  -   | String | required |  |
| <a id="web_image-wasm_as"></a>wasm_as |  -   | <a href="https://bazel.build/concepts/labels">Label</a> | required |  |


<a id="NativeImageLayerInfo"></a>

## NativeImageLayerInfo

<pre>
load("@rules_graalvm//graalvm:defs.bzl", "NativeImageLayerInfo")

NativeImageLayerInfo(<a href="#NativeImageLayerInfo-modulepath">modulepath</a>, <a href="#NativeImageLayerInfo-layer_file">layer_file</a>, <a href="#NativeImageLayerInfo-shared_lib">shared_lib</a>, <a href="#NativeImageLayerInfo-classpath_depset">classpath_depset</a>, <a href="#NativeImageLayerInfo-propagated_args">propagated_args</a>,
                     <a href="#NativeImageLayerInfo-transitive_layer_files">transitive_layer_files</a>, <a href="#NativeImageLayerInfo-transitive_shared_libs">transitive_shared_libs</a>)
</pre>

Info about a GraalVM Native Image layer (`.nil`) that downstream layers or images consume via
the `layers` attribute. Produced by `native_image_layer` targets.

**FIELDS**

| Name  | Description |
| :------------- | :------------- |
| <a id="NativeImageLayerInfo-modulepath"></a>modulepath |  Module jars required when extending this layer.    |
| <a id="NativeImageLayerInfo-layer_file"></a>layer_file |  The `.nil` archive file produced by this layer's native-image invocation.    |
| <a id="NativeImageLayerInfo-shared_lib"></a>shared_lib |  The layer's runtime shared library (`.so` / `.dylib` / `.dll`). Consumers must stage this next to the produced binary so the dynamic linker can find it at runtime.    |
| <a id="NativeImageLayerInfo-classpath_depset"></a>classpath_depset |  depset[File] of transitive runtime JARs composing this layer's classpath. Merged into child builds so SVM's compatibility check passes.    |
| <a id="NativeImageLayerInfo-propagated_args"></a>propagated_args |  struct(initialize_at_build_time, initialize_at_run_time, native_features, extra_args) — additively propagated to children when the `_LAYER_AUTO_PROPAGATE` gate is True.    |
| <a id="NativeImageLayerInfo-transitive_layer_files"></a>transitive_layer_files |  depset[File] of all ancestor `.nil` archives (this layer + all parents), ordered so oldest ancestors come first.    |
| <a id="NativeImageLayerInfo-transitive_shared_libs"></a>transitive_shared_libs |  depset[File] of all ancestor shared libraries (this layer + all parents). Consumers iterate over this to stage every ancestor's `.so` next to their binary.    |


<a id="native_image"></a>

## native_image

<pre>
load("@rules_graalvm//graalvm:defs.bzl", "native_image")

native_image(<a href="#native_image-name">name</a>, <a href="#native_image-deps">deps</a>, <a href="#native_image-main_class">main_class</a>, <a href="#native_image-executable_name">executable_name</a>, <a href="#native_image-include_resources">include_resources</a>, <a href="#native_image-reflection_configuration">reflection_configuration</a>,
             <a href="#native_image-jni_configuration">jni_configuration</a>, <a href="#native_image-initialize_at_build_time">initialize_at_build_time</a>, <a href="#native_image-initialize_at_run_time">initialize_at_run_time</a>, <a href="#native_image-native_features">native_features</a>,
             <a href="#native_image-debug">debug</a>, <a href="#native_image-optimization_mode">optimization_mode</a>, <a href="#native_image-shared_library">shared_library</a>, <a href="#native_image-static_zlib">static_zlib</a>, <a href="#native_image-c_compiler_option">c_compiler_option</a>, <a href="#native_image-data">data</a>,
             <a href="#native_image-additional_inputs">additional_inputs</a>, <a href="#native_image-extra_args">extra_args</a>, <a href="#native_image-allow_fallback">allow_fallback</a>, <a href="#native_image-check_toolchains">check_toolchains</a>, <a href="#native_image-native_image_tool">native_image_tool</a>,
             <a href="#native_image-native_image_settings">native_image_settings</a>, <a href="#native_image-resource_configuration">resource_configuration</a>, <a href="#native_image-proxy_configuration">proxy_configuration</a>, <a href="#native_image-profiles">profiles</a>,
             <a href="#native_image-resolve_upstream_reachability_metadata">resolve_upstream_reachability_metadata</a>, <a href="#native_image-native_linker_option">native_linker_option</a>, <a href="#native_image-cc_deps">cc_deps</a>, <a href="#native_image-cc_deps_dynamic">cc_deps_dynamic</a>,
             <a href="#native_image-extra_headers">extra_headers</a>, <a href="#native_image-configuration_file_directories">configuration_file_directories</a>, <a href="#native_image-layers">layers</a>, <a href="#native_image-emit_intermediate_dir">emit_intermediate_dir</a>,
             <a href="#native_image-emit_obfuscation_mapping">emit_obfuscation_mapping</a>, <a href="#native_image-debug_info_file">debug_info_file</a>, <a href="#native_image-use_apple_support">use_apple_support</a>, <a href="#native_image-emit_cc_info">emit_cc_info</a>,
             <a href="#native_image-output_directory">output_directory</a>, <a href="#native_image-cc_toolchain_flags">cc_toolchain_flags</a>, <a href="#native_image-static_library">static_library</a>, <a href="#native_image-libc">libc</a>, <a href="#native_image-cosmo_tools">cosmo_tools</a>, <a href="#native_image-llvm_tools">llvm_tools</a>,
             <a href="#native_image-llvm_backend">llvm_backend</a>, <a href="#native_image-gc">gc</a>, <a href="#native_image-reflection_configurations">reflection_configurations</a>, <a href="#native_image-jni_configurations">jni_configurations</a>,
             <a href="#native_image-serialization_configurations">serialization_configurations</a>, <a href="#native_image-proxy_configurations">proxy_configurations</a>, <a href="#native_image-resource_configurations">resource_configurations</a>, <a href="#native_image-march">march</a>,
             <a href="#native_image-inherit_javac_module_flags">inherit_javac_module_flags</a>, <a href="#native_image-isolated_build">isolated_build</a>, <a href="#native_image-build_time_deps">build_time_deps</a>, <a href="#native_image-builder_jvm_flags">builder_jvm_flags</a>,
             <a href="#native_image-runtime_data">runtime_data</a>, <a href="#native_image-runtime_jvm_flags">runtime_jvm_flags</a>, <a href="#native_image-main_module">main_module</a>, <a href="#native_image-build_output_json">build_output_json</a>, <a href="#native_image-build_report">build_report</a>, <a href="#native_image-stamp">stamp</a>,
             <a href="#native_image-graalvm_sdk">graalvm_sdk</a>, <a href="#native_image-extra_outputs">extra_outputs</a>, <a href="#native_image-workspace_tmp">workspace_tmp</a>, <a href="#native_image-kwargs">**kwargs</a>)
</pre>

Generates and compiles a GraalVM native image from a Java library target.

**PARAMETERS**


| Name  | Description | Default Value |
| :------------- | :------------- | :------------- |
| <a id="native_image-name"></a>name |  Name of the target; required.   |  none |
| <a id="native_image-deps"></a>deps |  Dependency `java_library` targets to assemble the classpath from. Mandatory.   |  none |
| <a id="native_image-main_class"></a>main_class |  Entrypoint main class to build from; mandatory unless building a shared library.   |  `None` |
| <a id="native_image-executable_name"></a>executable_name |  Set the name of the output binary; defaults to `%target%-bin`, or `%target%-bin.exe` on Windows. The special string `%target%`, if present, is replaced with `name`.   |  `None` |
| <a id="native_image-include_resources"></a>include_resources |  Glob to pass to `IncludeResources`. No default; optional.   |  `None` |
| <a id="native_image-reflection_configuration"></a>reflection_configuration |  Reflection configuration file. No default; optional.   |  `None` |
| <a id="native_image-jni_configuration"></a>jni_configuration |  JNI configuration file. No default; optional.   |  `None` |
| <a id="native_image-initialize_at_build_time"></a>initialize_at_build_time |  Classes or patterns to pass to `--initialize-at-build-time`. No default; optional.   |  `[]` |
| <a id="native_image-initialize_at_run_time"></a>initialize_at_run_time |  Classes or patterns to pass to `--initialize-at-run-time`. No default; optional.   |  `[]` |
| <a id="native_image-native_features"></a>native_features |  GraalVM `Feature` classes to include and apply. No default; optional.   |  `[]` |
| <a id="native_image-debug"></a>debug |  Whether to include debug symbols; by default, this flag's state is managed by Bazel. Passing `--compilation_mode=dbg` is sufficient to flip this to `True`, or it can be overridden via this parameter.   |  `select({"@rules_graalvm//internal/conditions/compiler:debug": True, "//conditions:default": False})` |
| <a id="native_image-optimization_mode"></a>optimization_mode |  Behaves the same as `debug`; normally, this flag's state is managed by Bazel. Passing `--compilation_mode=fastbuild\|opt\|dbg` is sufficient to set this flag, or it can be overridden via this parameter. Accepted values map to `native-image -O<value>`: `0` (no optimization), `b` (fast build), `s` (size), `1`, `2`, or `3`; an empty string passes no flag.   |  `select({"@rules_graalvm//internal/conditions/compiler:fastbuild": "b", "@rules_graalvm//internal/conditions/compiler:optimized": "2", "//conditions:default": ""})` |
| <a id="native_image-shared_library"></a>shared_library |  Build a shared library binary instead of an executable.   |  `None` |
| <a id="native_image-static_zlib"></a>static_zlib |  A cc_library or cc_import target that provides zlib as a static library. On Linux, this is used when Graal statically links zlib into the binary, e.g. with `-H:+StaticExecutableWithDynamicLibC`.   |  `None` |
| <a id="native_image-c_compiler_option"></a>c_compiler_option |  Extra C compiler options to pass through `native-image`. No default; optional.   |  `[]` |
| <a id="native_image-data"></a>data |  Data files to make available during the compilation. No default; optional.   |  `[]` |
| <a id="native_image-additional_inputs"></a>additional_inputs |  Additional files to make available to the Native Image build action. `$(execpath LABEL)` references to these files in `extra_args` are expanded. No default; optional.   |  `[]` |
| <a id="native_image-extra_args"></a>extra_args |  Extra `native-image` args to pass. Last wins. No default; optional.   |  `[]` |
| <a id="native_image-allow_fallback"></a>allow_fallback |  Whether to allow fall-back to a partial native image; defaults to `False`.   |  `False` |
| <a id="native_image-check_toolchains"></a>check_toolchains |  Whether to perform toolchain checks in `native-image`; defaults to `True` on Windows, `False` otherwise.   |  `select({"@bazel_tools//src/conditions:windows": True, "//conditions:default": False})` |
| <a id="native_image-native_image_tool"></a>native_image_tool |  Specific `native-image` executable target to use.   |  `None` |
| <a id="native_image-native_image_settings"></a>native_image_settings |  Suite(s) of Native Image build settings to use.   |  `[Label("@rules_graalvm//internal/native_image:defaults")]` |
| <a id="native_image-resource_configuration"></a>resource_configuration |  Resource configuration file. No default; optional.   |  `None` |
| <a id="native_image-proxy_configuration"></a>proxy_configuration |  Proxy configuration file. No default; optional.   |  `None` |
| <a id="native_image-profiles"></a>profiles |  Profiles to use for profile-guided optimization (PGO) and obtained from a native image compiled with `--pgo-instrument`.   |  `[]` |
| <a id="native_image-resolve_upstream_reachability_metadata"></a>resolve_upstream_reachability_metadata |  Whether to resolve curated reachability metadata for the Maven coordinates this image transitively depends on; Defaults to `False`.   |  `False` |
| <a id="native_image-native_linker_option"></a>native_linker_option |  Extra linker options forwarded as `-H:NativeLinkerOption=<value>`. Each entry produces one flag; use for `-Wl,...` directives or explicit `-l<name>`. No default; optional.   |  `[]` |
| <a id="native_image-cc_deps"></a>cc_deps |  `cc_library` / `cc_import` targets whose static archives should be linked into the produced image. The rule extracts each archive (preferring PIC), stages it as an action input, and emits a matching `-H:NativeLinkerOption=<archive>` flag. Use this to satisfy `@CFunction` / JNI references defined in companion Rust / C / C++ libraries. No default; optional.   |  `[]` |
| <a id="native_image-cc_deps_dynamic"></a>cc_deps_dynamic |  `cc_library` / `cc_import` targets whose dynamic libraries (`.so` / `.dylib` / `.dll`) should be linked into the produced binary at native-image link time and resolved at runtime. Each dep's dynamic library is staged adjacent to the binary under `<target>.runtime_libs/`, and on Linux/macOS an RPATH (`$ORIGIN` / `@loader_path`) is embedded so the loader finds it without environment setup. Use this for dynamic-image variants where the consumer expects a runtime-loaded shared library, not a statically linked archive. No default; optional.   |  `[]` |
| <a id="native_image-extra_headers"></a>extra_headers |  Additional header filenames Native Image is expected to emit alongside the shared library. Only valid when `shared_library = True`. Each entry is a basename and is declared as an output of the native-image action; the rule surfaces it via `CcInfo.compilation_context.headers`. No default; optional.   |  `[]` |
| <a id="native_image-configuration_file_directories"></a>configuration_file_directories |  Declared targets that each represent one Native Image configuration directory. Each target must expose one directory TreeArtifact or files sharing one execution-root-relative parent. The rule declares every resolved file as an action input and emits a deterministic, platform-separated `-H:ConfigurationFileDirectories=` argument. Use this for directory-format reachability metadata; do not expand labels through `extra_args`.   |  `[]` |
| <a id="native_image-layers"></a>layers |  Parent GraalVM Native Image layer(s) to consume via `--layer-use`. Today accepts at most 1 entry. Entries must be `native_image_layer` targets.   |  `[]` |
| <a id="native_image-emit_intermediate_dir"></a>emit_intermediate_dir |  If True, preserve native-image's intermediate build directory as a TreeArtifact output (exposed via `OutputGroupInfo(intermediate_dir=...)`) and pass `-H:TempDirectory=<path>` to direct native-image to use it. Enables downstream rules (e.g., staticlib repackers) to consume the intermediate `<image>.o` file.   |  `False` |
| <a id="native_image-emit_obfuscation_mapping"></a>emit_obfuscation_mapping |  If True, declare `<image-name>.obfuscation-mapping.json` (the obfuscation symbol map native-image writes next to the binary when `-H:AdvancedObfuscation=export-mapping` is set) as an output, exposed via `OutputGroupInfo(obfuscation_mapping=...)`. Not added to `DefaultInfo.files` (the map can be tens of MiB). Opt-in: the caller must also pass `-H:AdvancedObfuscation=export-mapping` in `extra_args` in tandem, or the declared output is never written and the build fails.   |  `False` |
| <a id="native_image-debug_info_file"></a>debug_info_file |  Whether to declare the separate `<image-name>.debug` file that `-g` builds write on Linux, so Bazel keeps it next to the binary for `gdb`. `-1` (default) declares it automatically for debug builds on Linux with GraalVM 23 or newer, unless `extra_args` contains `-H:-StripDebugInfo`; `1` always declares it; `0` never does. Available in runfiles and the `debug_info` output group. Only explicit `1` adds it to default files.   |  `-1` |
| <a id="native_image-use_apple_support"></a>use_apple_support |  On macOS, run `native-image` through `apple_support`, which needs a full Xcode installation. Set to `False` to build without Xcode, e.g. with a `toolchains_llvm` C toolchain. Defaults to `True`.   |  `True` |
| <a id="native_image-emit_cc_info"></a>emit_cc_info |  Expose C headers and CcInfo in a target-specific directory for shared libraries.   |  `None` |
| <a id="native_image-output_directory"></a>output_directory |  Return the complete Native Image output directory, including generated headers, libraries, and requested reports. The target is a directory artifact for packaging. executable_name selects the image basename.   |  `False` |
| <a id="native_image-cc_toolchain_flags"></a>cc_toolchain_flags |  Pass the selected Unix C toolchain compile and link flags to Native Image.   |  `False` |
| <a id="native_image-static_library"></a>static_library |  Emit an Elide --static-lib archive and CcInfo. Requires a capable SDK.   |  `False` |
| <a id="native_image-libc"></a>libc |  Native Image libc selection. Use cosmo for a Linux x86-64 APE.   |  `""` |
| <a id="native_image-cosmo_tools"></a>cosmo_tools |  Execution-platform files including x86_64-unknown-cosmo-cc and the complete Cosmo toolchain.   |  `[]` |
| <a id="native_image-llvm_tools"></a>llvm_tools |  Execution-platform files including opt and the LLVM runtime libraries.   |  `[]` |
| <a id="native_image-llvm_backend"></a>llvm_backend |  Select llvm or bitcode with the Elide LLVM overlay.   |  `""` |
| <a id="native_image-gc"></a>gc |  Native Image garbage collector, for example shenandoah.   |  `""` |
| <a id="native_image-reflection_configurations"></a>reflection_configurations |  Additional reflection configuration files or filegroups.   |  `[]` |
| <a id="native_image-jni_configurations"></a>jni_configurations |  Additional JNI configuration files or filegroups.   |  `[]` |
| <a id="native_image-serialization_configurations"></a>serialization_configurations |  Additional serialization configuration files or filegroups.   |  `[]` |
| <a id="native_image-proxy_configurations"></a>proxy_configurations |  Additional proxy configuration files or filegroups.   |  `[]` |
| <a id="native_image-resource_configurations"></a>resource_configurations |  Additional resource configuration files or filegroups.   |  `[]` |
| <a id="native_image-march"></a>march |  Native Image CPU target. Cosmo defaults to compatibility.   |  `""` |
| <a id="native_image-inherit_javac_module_flags"></a>inherit_javac_module_flags |  Forward --add-exports, --add-reads and --add-modules from direct Java dependencies.   |  `False` |
| <a id="native_image-isolated_build"></a>isolated_build |  Give the Linux builder a temporary home, JVM temp directory and polyglot cache.   |  `False` |
| <a id="native_image-build_time_deps"></a>build_time_deps |  Direct Java implementation jars for hosted features, including neverlink dependencies.   |  `[]` |
| <a id="native_image-builder_jvm_flags"></a>builder_jvm_flags |  Flags for the JVM running the compiler, such as -Xmx4g.   |  `[]` |
| <a id="native_image-runtime_data"></a>runtime_data |  Runtime-only files and runfiles. Changes leave the compiler action cached.   |  `[]` |
| <a id="native_image-runtime_jvm_flags"></a>runtime_jvm_flags |  Native runtime defaults for -Xmx, -Xms and -Xss.   |  `[]` |
| <a id="native_image-main_module"></a>main_module |  JPMS entry module on modulepath. Supply main_class unless the module defines one.   |  `""` |
| <a id="native_image-build_output_json"></a>build_output_json |  Declare Native Image statistics in the build_output_json output group.   |  `False` |
| <a id="native_image-build_report"></a>build_report |  Render an offline HTML build_report from compiler JSON statistics.   |  `False` |
| <a id="native_image-stamp"></a>stamp |  Expose stable workspace status in the build_status output group. Use 1 to enable, 0 to disable (default), or -1 to follow --stamp. Does not modify the executable.   |  `0` |
| <a id="native_image-graalvm_sdk"></a>graalvm_sdk |  Optional SDK (an SDK repository's `:gvm` target) replacing the resolved toolchain for this image, with all of its declared inputs.   |  `None` |
| <a id="native_image-extra_outputs"></a>extra_outputs |  File names Native Image writes beside the binary that the image loads at run time, declared as outputs and provided in its runfiles and `extra_files` output group.   |  `[]` |
| <a id="native_image-workspace_tmp"></a>workspace_tmp |  Keep Native Image's scratch files beside the outputs instead of the executor's `/tmp`.   |  `False` |
| <a id="native_image-kwargs"></a>kwargs |  Extra keyword arguments are passed to the underlying `native_image` rule.   |  none |


<a id="native_image_layer"></a>

## native_image_layer

<pre>
load("@rules_graalvm//graalvm:defs.bzl", "native_image_layer")

native_image_layer(<a href="#native_image_layer-name">name</a>, <a href="#native_image_layer-deps">deps</a>, <a href="#native_image_layer-layers">layers</a>, <a href="#native_image_layer-directives">directives</a>, <a href="#native_image_layer-include_resources">include_resources</a>, <a href="#native_image_layer-reflection_configuration">reflection_configuration</a>,
                   <a href="#native_image_layer-jni_configuration">jni_configuration</a>, <a href="#native_image_layer-initialize_at_build_time">initialize_at_build_time</a>, <a href="#native_image_layer-initialize_at_run_time">initialize_at_run_time</a>,
                   <a href="#native_image_layer-native_features">native_features</a>, <a href="#native_image_layer-debug">debug</a>, <a href="#native_image_layer-optimization_mode">optimization_mode</a>, <a href="#native_image_layer-static_zlib">static_zlib</a>, <a href="#native_image_layer-c_compiler_option">c_compiler_option</a>,
                   <a href="#native_image_layer-native_linker_option">native_linker_option</a>, <a href="#native_image_layer-cc_deps">cc_deps</a>, <a href="#native_image_layer-cc_deps_dynamic">cc_deps_dynamic</a>, <a href="#native_image_layer-data">data</a>, <a href="#native_image_layer-extra_args">extra_args</a>, <a href="#native_image_layer-allow_fallback">allow_fallback</a>,
                   <a href="#native_image_layer-check_toolchains">check_toolchains</a>, <a href="#native_image_layer-native_image_tool">native_image_tool</a>, <a href="#native_image_layer-native_image_settings">native_image_settings</a>, <a href="#native_image_layer-resource_configuration">resource_configuration</a>,
                   <a href="#native_image_layer-proxy_configuration">proxy_configuration</a>, <a href="#native_image_layer-cc_toolchain_flags">cc_toolchain_flags</a>, <a href="#native_image_layer-inherit_javac_module_flags">inherit_javac_module_flags</a>,
                   <a href="#native_image_layer-isolated_build">isolated_build</a>, <a href="#native_image_layer-build_time_deps">build_time_deps</a>, <a href="#native_image_layer-builder_jvm_flags">builder_jvm_flags</a>, <a href="#native_image_layer-layer_args">layer_args</a>, <a href="#native_image_layer-kwargs">**kwargs</a>)
</pre>

Builds a GraalVM Native Image layer (`.nil`) for composition with `native_image`.

A layer is a pre-compiled, shareable unit of native code + image-heap metadata that
downstream `native_image` (application) and `native_image_layer` (intermediate / mid) targets
can consume via their `layers` attribute. This enables splitting large applications across
reusable layers so shared code is built once and reused.

Layers are not executables, so `main_class`, `shared_library`, `executable_name` and
`profiles` are not available on `native_image_layer`.


**PARAMETERS**


| Name  | Description | Default Value |
| :------------- | :------------- | :------------- |
| <a id="native_image_layer-name"></a>name |  Target name; the layer is emitted as a single-file archive at `<name>.nil`.   |  none |
| <a id="native_image_layer-deps"></a>deps |  `java_library` targets whose classpath content is eligible for inclusion in the layer. Matches the semantics of `native_image.deps`.   |  none |
| <a id="native_image_layer-layers"></a>layers |  Parent layer(s) to extend via `--layer-use`. Today accepts at most 1 entry.   |  `[]` |
| <a id="native_image_layer-directives"></a>directives |  Content filters appended to `--layer-create=<path>,...`. Each entry must start with `package=`, `module=`, or `path=`. `path=` values are validated at analysis time against the effective classpath. `module=` and `package=` values are passed through verbatim — native-image will reject invalid ones.   |  `[]` |
| <a id="native_image_layer-include_resources"></a>include_resources |  Glob passed to `-H:IncludeResources`. Optional.   |  `None` |
| <a id="native_image_layer-reflection_configuration"></a>reflection_configuration |  Reflection configuration file. Optional.   |  `None` |
| <a id="native_image_layer-jni_configuration"></a>jni_configuration |  JNI configuration file. Optional.   |  `None` |
| <a id="native_image_layer-initialize_at_build_time"></a>initialize_at_build_time |  Classes / patterns for `--initialize-at-build-time`. Merged with parent-propagated values when consuming a layer.   |  `[]` |
| <a id="native_image_layer-initialize_at_run_time"></a>initialize_at_run_time |  Classes / patterns for `--initialize-at-run-time`. Merged same way.   |  `[]` |
| <a id="native_image_layer-native_features"></a>native_features |  `Feature` classes to include via `-H:Features`. Merged same way.   |  `[]` |
| <a id="native_image_layer-debug"></a>debug |  Whether to include debug symbols; normally managed by Bazel's `--compilation_mode`.   |  `select({"@rules_graalvm//internal/conditions/compiler:debug": True, "//conditions:default": False})` |
| <a id="native_image_layer-optimization_mode"></a>optimization_mode |  Matches Bazel's build setting; normally managed by `--compilation_mode`. Accepted values map to `native-image -O<value>`: `0` (no optimization), `b` (fast build), `s` (size), `1`, `2`, or `3`; an empty string passes no flag.   |  `select({"@rules_graalvm//internal/conditions/compiler:fastbuild": "b", "@rules_graalvm//internal/conditions/compiler:optimized": "2", "//conditions:default": ""})` |
| <a id="native_image_layer-static_zlib"></a>static_zlib |  `cc_library` / `cc_import` target providing a static zlib (Linux only).   |  `None` |
| <a id="native_image_layer-c_compiler_option"></a>c_compiler_option |  Extra C compiler options.   |  `[]` |
| <a id="native_image_layer-native_linker_option"></a>native_linker_option |  Extra linker options forwarded as `-H:NativeLinkerOption=<value>`. Each entry produces one flag.   |  `[]` |
| <a id="native_image_layer-cc_deps"></a>cc_deps |  `cc_library` / `cc_import` targets whose static archives should be linked into the layer. Use this to satisfy `@CFunction` / JNI references defined in companion Rust / C / C++ libraries — typical case: `rust_static_library` outputs whose Rust functions back the layer's Java-side `@CFunction` declarations.   |  `[]` |
| <a id="native_image_layer-cc_deps_dynamic"></a>cc_deps_dynamic |  `cc_library` / `cc_import` targets whose dynamic libraries should be linked at the layer's link time and resolved at runtime. Staged into `<name>.runtime_libs/` adjacent to the layer's `.so`, with RPATH embedded on Linux/macOS so the layer loads them without environment setup. Also propagated through `transitive_shared_libs` so the final consumer's `runtime_libs/` directory is a single co-located drop containing every transitively required `.so`. Use this for dynamic-image layer variants where the produced layer dynamically loads its companion libraries instead of statically linking them.   |  `[]` |
| <a id="native_image_layer-data"></a>data |  Data files available during compilation.   |  `[]` |
| <a id="native_image_layer-extra_args"></a>extra_args |  Extra `native-image` arguments, appended last. Parent-propagated extra_args are prepended; this rule's values come after for last-wins semantics.   |  `[]` |
| <a id="native_image_layer-allow_fallback"></a>allow_fallback |  Whether to allow fallback to a partial image. Defaults to False.   |  `False` |
| <a id="native_image_layer-check_toolchains"></a>check_toolchains |  Perform toolchain checks in native-image; True on Windows by default.   |  `select({"@bazel_tools//src/conditions:windows": True, "//conditions:default": False})` |
| <a id="native_image_layer-native_image_tool"></a>native_image_tool |  Specific `native-image` executable target.   |  `None` |
| <a id="native_image_layer-native_image_settings"></a>native_image_settings |  Suite(s) of Native Image build settings.   |  `[Label("@rules_graalvm//internal/native_image:defaults")]` |
| <a id="native_image_layer-resource_configuration"></a>resource_configuration |  Resource configuration file. Optional.   |  `None` |
| <a id="native_image_layer-proxy_configuration"></a>proxy_configuration |  Proxy configuration file. Optional.   |  `None` |
| <a id="native_image_layer-cc_toolchain_flags"></a>cc_toolchain_flags |  Pass the selected Unix C toolchain compile and link flags to Native Image.   |  `False` |
| <a id="native_image_layer-inherit_javac_module_flags"></a>inherit_javac_module_flags |  Forward --add-exports, --add-reads and --add-modules from direct Java dependencies.   |  `False` |
| <a id="native_image_layer-isolated_build"></a>isolated_build |  Give the Linux builder a temporary home, JVM temp directory and polyglot cache.   |  `False` |
| <a id="native_image_layer-build_time_deps"></a>build_time_deps |  Direct Java implementation jars for hosted features, including neverlink dependencies.   |  `[]` |
| <a id="native_image_layer-builder_jvm_flags"></a>builder_jvm_flags |  Flags for the JVM running the compiler, such as -Xmx4g.   |  `[]` |
| <a id="native_image_layer-layer_args"></a>layer_args |  Arguments for this layer only. Expanded like extra_args and appended after them. Child layers and executables do not inherit these arguments.   |  `[]` |
| <a id="native_image_layer-kwargs"></a>kwargs |  Forwarded to the underlying rule.   |  none |


<a id="native_image_shared_library"></a>

## native_image_shared_library

<pre>
load("@rules_graalvm//graalvm:defs.bzl", "native_image_shared_library")

native_image_shared_library(<a href="#native_image_shared_library-name">name</a>, <a href="#native_image_shared_library-deps">deps</a>, <a href="#native_image_shared_library-kwargs">**kwargs</a>)
</pre>

Build a shared library with CcInfo for Java code exporting C entry points.

**PARAMETERS**


| Name  | Description | Default Value |
| :------------- | :------------- | :------------- |
| <a id="native_image_shared_library-name"></a>name |  Library target name.   |  none |
| <a id="native_image_shared_library-deps"></a>deps |  Java libraries containing the exported entry points.   |  none |
| <a id="native_image_shared_library-kwargs"></a>kwargs |  Native Image attributes. Set emit_cc_info to False for a library without C headers.   |  none |


<a id="native_image_test"></a>

## native_image_test

<pre>
load("@rules_graalvm//graalvm:defs.bzl", "native_image_test")

native_image_test(<a href="#native_image_test-name">name</a>, <a href="#native_image_test-deps">deps</a>, <a href="#native_image_test-main_class">main_class</a>, <a href="#native_image_test-kwargs">**kwargs</a>)
</pre>

Run a native main method as a Bazel test. A nonzero exit fails the test.

**PARAMETERS**


| Name  | Description | Default Value |
| :------------- | :------------- | :------------- |
| <a id="native_image_test-name"></a>name |  Test target name.   |  none |
| <a id="native_image_test-deps"></a>deps |  Java libraries containing the test and its dependencies.   |  none |
| <a id="native_image_test-main_class"></a>main_class |  Fully qualified class containing the main method.   |  none |
| <a id="native_image_test-kwargs"></a>kwargs |  Native Image and Bazel test attributes, such as size and timeout.   |  none |


<a id="native_junit_test"></a>

## native_junit_test

<pre>
load("@rules_graalvm//graalvm:defs.bzl", "native_junit_test")

native_junit_test(<a href="#native_junit_test-name">name</a>, <a href="#native_junit_test-deps">deps</a>, <a href="#native_junit_test-test_classes">test_classes</a>, <a href="#native_junit_test-kwargs">**kwargs</a>)
</pre>

Run JUnit 4 discovery on explicit classes on the JVM and then as a native test.

**PARAMETERS**


| Name  | Description | Default Value |
| :------------- | :------------- | :------------- |
| <a id="native_junit_test-name"></a>name |  Bazel test name.   |  none |
| <a id="native_junit_test-deps"></a>deps |  Test libraries including org.junit.runner.JUnitCore.   |  none |
| <a id="native_junit_test-test_classes"></a>test_classes |  Fully qualified test classes or suites. JUnit discovers methods.   |  none |
| <a id="native_junit_test-kwargs"></a>kwargs |  Additional native_image_test attributes.   |  none |
