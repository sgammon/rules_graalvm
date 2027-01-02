"Defines analysis-time tests for new GraalVM Native Image rules."

load(
    "@rules_java//java:defs.bzl",
    "java_library",
)
load(
    "@rules_testing//lib:analysis_test.bzl",
    "analysis_test",
    "test_suite",
)
load(
    "@rules_testing//lib:truth.bzl",
    "matching",
)
load("@rules_testing//lib:util.bzl", "TestingAspectInfo")
load(
    "//graalvm:defs.bzl",
    "native_image",
    "native_image_layer",
    "native_image_settings",
)

# Helper target tags — `manual` excludes these from wildcard builds like `//tests/...` because
# layered native-image builds require GraalVM >= 24 (Early Adopter feature). Analysis tests only
# exercise analysis-time structure, so the helpers are not intended to be built directly in CI
# where the bundled GraalVM version may be older.
_HELPER_TAGS = ["manual"]

# Passed to every `analysis_test` call so the underlying test target gets classified as `small`.
# Bazel otherwise defaults test size to MEDIUM, then emits a noisy warning because analysis tests
# complete in milliseconds. `analysis_test` itself does not take `size` directly, but forwards
# anything in `attr_values` to the generated test target.
_ANALYSIS_TEST_ATTRS = {"size": "small"}

# Exercise the public positional signature from 0.12 and the legacy one-file contract.
def _test_gvm_modern_nativeimage(name):
    java_library(name = name + "_java", srcs = ["Main.java"])
    native_image(
        name + "_native",
        [":" + name + "_java"],
        "Main",
        "%target%-bin",
        None,
        None,
        None,
        [],
        [],
        [],
        False,
        "2",
        False,
        None,
        [],
        [],
        [],
        ["-Dlegacy.option=ok"],
        tags = _HELPER_TAGS,
    )
    analysis_test(name = name, impl = _legacy_signature_impl, target = name + "_native", attr_values = _ANALYSIS_TEST_ATTRS)

def _legacy_signature_impl(env, target):
    t = env.expect.that_target(target)
    t.action_named("NativeImage").contains_at_least_args(["--no-fallback", "-Dlegacy.option=ok"])
    env.expect.that_int(len(target[DefaultInfo].files.to_list())).equals(1)

def _test_shared_library_compatibility(name):
    java_library(name = name + "_java", srcs = ["Main.java"])
    native_image(name = name + "_legacy", deps = [":" + name + "_java"], shared_library = True, allow_fallback = True, tags = _HELPER_TAGS)
    analysis_test(name = name, impl = _single_file_impl, target = name + "_legacy", attr_values = _ANALYSIS_TEST_ATTRS)

def _single_file_impl(env, target):
    env.expect.that_int(len(target[DefaultInfo].files.to_list())).equals(1)
    env.expect.that_target(target).action_named("NativeImage").argv().not_contains("--no-fallback")

def _test_shared_exports(name):
    java_library(name = name + "_java", srcs = ["Main.java"])
    for suffix in ["first", "second"]:
        native_image(name = name + "_" + suffix, deps = [":" + name + "_java"], shared_library = True, emit_cc_info = True, tags = _HELPER_TAGS)
    native.filegroup(name = name + "_pair", srcs = [":" + name + "_first", ":" + name + "_second"], output_group = "headers", tags = _HELPER_TAGS)
    analysis_test(name = name, impl = _exports_impl, target = name + "_pair", attr_values = _ANALYSIS_TEST_ATTRS)

def _exports_impl(env, target):
    env.expect.that_int(len(target[DefaultInfo].files.to_list())).equals(8)

# Test: `native_image_configuration_file_directories`
# ---
# A Native Image configuration directory is an action input, not a host path encoded through
# `extra_args`. Verify a label-backed pair of directories is declared in the action and emitted
# in deterministic order even when the caller supplies the labels in reverse order.
def _test_native_image_configuration_file_directories(name):
    java_library(
        name = "%s_java" % name,
        srcs = ["Main.java"],
    )
    native_image(
        name = "%s_native" % name,
        main_class = "Main",
        deps = [":%s_java" % name],
        tags = _HELPER_TAGS,
        configuration_file_directories = [
            ":%s_configuration_b" % name,
            ":%s_configuration_a" % name,
        ],
    )
    analysis_test(
        name = name,
        impl = _test_native_image_configuration_file_directories_impl,
        target = "%s_native" % name,
        attr_values = _ANALYSIS_TEST_ATTRS,
    )

def _test_native_image_configuration_file_directories_impl(env, target):
    native_action = [
        registered_action
        for registered_action in target[TestingAspectInfo].actions
        if registered_action.mnemonic == "NativeImage"
    ][0]
    configuration_args = [
        argument
        for argument in native_action.argv
        if argument.startswith("-H:ConfigurationFileDirectories=")
    ]
    env.expect.that_int(len(configuration_args)).equals(1)
    env.expect.that_str(configuration_args[0].replace(";", ":")).equals(
        "-H:ConfigurationFileDirectories=tests/analysis/nativeimage/configuration/a:tests/analysis/nativeimage/configuration/b",
    )
    env.expect.that_collection([
        input_file.short_path
        for input_file in native_action.inputs.to_list()
    ]).contains_at_least([
        "tests/analysis/nativeimage/configuration/a/reflect-config.json",
        "tests/analysis/nativeimage/configuration/a/resource-config.json",
        "tests/analysis/nativeimage/configuration/b/reachability-metadata.json",
    ])

# Test: configuration-directory validation
# ---
# Empty and multi-parent labels are ambiguous: each supplied label must name exactly one
# execution-root-relative directory.
def _test_native_image_configuration_file_directories_empty(name):
    java_library(
        name = "%s_java" % name,
        srcs = ["Main.java"],
    )
    native_image(
        name = "%s_native" % name,
        main_class = "Main",
        deps = [":%s_java" % name],
        tags = _HELPER_TAGS,
        configuration_file_directories = [":%s_files" % name],
    )
    analysis_test(
        name = name,
        impl = _test_native_image_configuration_file_directories_empty_impl,
        target = "%s_native" % name,
        expect_failure = True,
        attr_values = _ANALYSIS_TEST_ATTRS,
    )

def _test_native_image_configuration_file_directories_empty_impl(env, target):
    env.expect.that_target(target).failures().contains_predicate(
        matching.contains("configuration_file_directories"),
    )

def _test_native_image_configuration_file_directories_mixed(name):
    java_library(
        name = "%s_java" % name,
        srcs = ["Main.java"],
    )
    native_image(
        name = "%s_native" % name,
        main_class = "Main",
        deps = [":%s_java" % name],
        tags = _HELPER_TAGS,
        configuration_file_directories = [":%s_files" % name],
    )
    analysis_test(
        name = name,
        impl = _test_native_image_configuration_file_directories_mixed_impl,
        target = "%s_native" % name,
        expect_failure = True,
        attr_values = _ANALYSIS_TEST_ATTRS,
    )

def _test_native_image_configuration_file_directories_mixed_impl(env, target):
    env.expect.that_target(target).failures().contains_predicate(
        matching.contains("single directory"),
    )

# Test: macOS static archive naming
# ---
# Apple ld does not support GNU ld's `-l:<filename>` syntax. Until the rule can preserve an
# exact noncanonical archive name, it must reject one rather than silently converting `foo.a`
# into `-lfoo` (which asks Apple ld to locate a different `libfoo.a` file).
def _test_native_image_rejects_noncanonical_macos_static_archive(name):
    java_library(
        name = "%s_java" % name,
        srcs = ["Main.java"],
    )
    native_image(
        name = "%s_native" % name,
        main_class = "Main",
        deps = [":%s_java" % name],
        cc_deps = [":noncanonical_static_archive"],
        tags = _HELPER_TAGS,
    )
    analysis_test(
        name = name,
        impl = _test_native_image_rejects_noncanonical_macos_static_archive_impl,
        target = "%s_native" % name,
        expect_failure = True,
        attr_values = _ANALYSIS_TEST_ATTRS | {"target_compatible_with": ["@platforms//os:macos"]},
    )

def _test_native_image_rejects_noncanonical_macos_static_archive_impl(env, target):
    env.expect.that_target(target).failures().contains_predicate(
        matching.contains("canonical lib<name>.a filename"),
    )

# GNU ld must select the actual archive even when it lacks the lib prefix.
def _test_linux_static_archive(name):
    java_library(name = name + "_java", srcs = ["Main.java"])
    native_image(
        name = name + "_native",
        main_class = "Main",
        deps = [":" + name + "_java"],
        cc_deps = [":noncanonical_static_archive"],
        tags = _HELPER_TAGS,
    )
    analysis_test(
        name = name,
        impl = _test_linux_static_archive_impl,
        target = name + "_native",
        attr_values = _ANALYSIS_TEST_ATTRS | {"target_compatible_with": ["@platforms//os:linux"]},
    )

def _test_linux_static_archive_impl(env, target):
    env.expect.that_target(target).action_named("NativeImage").contains_at_least_args(
        ["-H:NativeLinkerOption=-l:foo.a"],
    )

# Test: `native_image_layer_smoke`
# ---
# Verifies that a minimal `native_image_layer` target analyzes successfully and produces a
# `<name>.nil` TreeArtifact as its default output.
def _test_native_image_layer_smoke(name):
    java_library(
        name = "%s_java" % name,
        srcs = ["Main.java"],
    )
    native_image_layer(
        name = "%s_layer" % name,
        deps = [":%s_java" % name],
        tags = _HELPER_TAGS,
    )
    analysis_test(
        name = name,
        impl = _test_native_image_layer_smoke_impl,
        target = "%s_layer" % name,
        attr_values = _ANALYSIS_TEST_ATTRS,
    )

def _test_native_image_layer_smoke_impl(env, target):
    env.expect.that_target(target).default_outputs().contains(
        "tests/analysis/nativeimage/test_native_image_layer_smoke_layer.nil",
    )

# Test: `native_image_layer_with_directives`
# ---
# Verifies that a `native_image_layer` with well-formed directives analyzes successfully.
def _test_native_image_layer_with_directives(name):
    java_library(
        name = "%s_java" % name,
        srcs = ["Main.java"],
    )
    native_image_layer(
        name = "%s_layer" % name,
        deps = [":%s_java" % name],
        directives = [
            "module=java.base",
            "package=com.example.*",
        ],
        tags = _HELPER_TAGS,
    )
    analysis_test(
        name = name,
        impl = _test_native_image_layer_with_directives_impl,
        target = "%s_layer" % name,
        attr_values = _ANALYSIS_TEST_ATTRS,
    )

def _test_native_image_layer_with_directives_impl(env, target):
    env.expect.that_target(target).default_outputs().contains(
        "tests/analysis/nativeimage/test_native_image_layer_with_directives_layer.nil",
    )

# Test: `native_image_consumes_layer`
# ---
# Verifies that a `native_image` target consuming a parent layer via `layers=[:base]` analyzes
# successfully and produces the usual binary output.
def _test_native_image_consumes_layer(name):
    java_library(
        name = "%s_java" % name,
        srcs = ["Main.java"],
    )
    native_image_layer(
        name = "%s_base" % name,
        deps = [":%s_java" % name],
        tags = _HELPER_TAGS,
    )
    native_image(
        name = "%s_app" % name,
        main_class = "Main",
        deps = [":%s_java" % name],
        layers = [":%s_base" % name],
        tags = _HELPER_TAGS,
    )
    analysis_test(
        name = name,
        impl = _test_native_image_consumes_layer_impl,
        target = "%s_app" % name,
        attr_values = _ANALYSIS_TEST_ATTRS,
    )

def _test_native_image_consumes_layer_impl(env, target):
    env.expect.that_target(target).default_outputs().contains(
        "tests/analysis/nativeimage/test_native_image_consumes_layer_app-bin",
    )

# Test: `layer_chain`
# ---
# Verifies that a layer consuming another layer via `layers=[...]` analyzes successfully.
def _test_layer_chain(name):
    java_library(
        name = "%s_java" % name,
        srcs = ["Main.java"],
    )
    native_image_layer(
        name = "%s_base" % name,
        deps = [":%s_java" % name],
        initialize_at_build_time = ["com.example.Base"],
        extra_args = ["-Dinherited=base"],
        layer_args = ["-Donly=base"],
        tags = _HELPER_TAGS,
    )
    native_image_layer(
        name = "%s_mid" % name,
        deps = [":%s_java" % name],
        layers = [":%s_base" % name],
        initialize_at_build_time = ["com.example.Mid"],
        layer_args = ["-Donly=mid"],
        tags = _HELPER_TAGS,
    )
    analysis_test(
        name = name,
        impl = _test_layer_chain_impl,
        target = "%s_mid" % name,
        attr_values = _ANALYSIS_TEST_ATTRS,
    )

def _test_layer_chain_impl(env, target):
    env.expect.that_target(target).default_outputs().contains(
        "tests/analysis/nativeimage/test_layer_chain_mid.nil",
    )
    action = env.expect.that_target(target).action_named("NativeImageLayer")
    action.contains_at_least_args(["-Dinherited=base", "-Donly=mid"])
    action.argv().not_contains("-Donly=base")

def _test_layer_leaf(name):
    java_library(name = name + "_java", srcs = ["Main.java"])
    native_image_layer(name = name + "_base", deps = [":" + name + "_java"], tags = _HELPER_TAGS)
    native_image_layer(
        name = name + "_mid",
        layers = [":" + name + "_base"],
        deps = [],
        extra_args = ["-Dinherited=mid"],
        layer_args = ["-Donly=mid"],
        tags = _HELPER_TAGS,
    )
    native_image(
        name = name + "_app",
        layers = [":" + name + "_mid"],
        deps = [":" + name + "_java"],
        main_class = "Main",
        tags = _HELPER_TAGS,
    )
    analysis_test(name = name, impl = _layer_leaf_impl, target = name + "_app", attr_values = _ANALYSIS_TEST_ATTRS)

def _layer_leaf_impl(env, target):
    action = [a for a in target[TestingAspectInfo].actions if a.mnemonic == "NativeImage"][0]
    inputs = [f.basename for f in action.inputs.to_list() if f.basename.endswith(".nil")]
    env.expect.that_collection(inputs).contains_exactly(["test_layer_leaf_mid.nil"])
    env.expect.that_collection(action.argv).contains("-Dinherited=mid")
    env.expect.that_collection(action.argv).not_contains("-Donly=mid")
    files = target[DefaultInfo].default_runfiles.files.to_list()
    env.expect.that_collection([f.basename for f in files if f.basename.endswith(".nil")]).contains_exactly([])
    runfiles = [f.basename.split(".")[0] for f in files]
    env.expect.that_collection(runfiles).contains_at_least(["libtest_layer_leaf_base", "libtest_layer_leaf_mid"])

# Test: `optimization_mode_levels`
# ---
# Verifies that every GraalVM optimization level is accepted and passed through as `-O<level>`
# (#570).
def _optimization_mode_test(name, level):
    java_library(
        name = "%s_java" % name,
        srcs = ["Main.java"],
    )
    native_image(
        name = "%s_native" % name,
        main_class = "Main",
        deps = [":%s_java" % name],
        optimization_mode = level,
        tags = _HELPER_TAGS,
    )
    analysis_test(
        name = name,
        impl = lambda env, target: env.expect.that_target(target).action_named(
            "NativeImage",
        ).contains_at_least_args(["-O%s" % level]),
        target = "%s_native" % name,
        attr_values = _ANALYSIS_TEST_ATTRS,
    )

def _test_optimization_mode_none(name):
    _optimization_mode_test(name, "0")

def _test_optimization_mode_size(name):
    _optimization_mode_test(name, "s")

def _test_optimization_mode_level_3(name):
    _optimization_mode_test(name, "3")

# Test: `debug_info_file_forced`
# ---
# Verifies that `debug_info_file = 1` declares `<image-name>.debug` as an output of the build,
# exposed in the default outputs and the `debug_info` output group, so Bazel keeps it (#453).
def _test_debug_info_file_forced(name):
    java_library(
        name = "%s_java" % name,
        srcs = ["Main.java"],
    )
    native_image(
        name = "%s_native" % name,
        main_class = "Main",
        deps = [":%s_java" % name],
        debug = True,
        debug_info_file = 1,
        tags = _HELPER_TAGS,
    )
    analysis_test(
        name = name,
        impl = _test_debug_info_file_forced_impl,
        target = "%s_native" % name,
        attr_values = _ANALYSIS_TEST_ATTRS,
    )

def _test_debug_info_file_forced_impl(env, target):
    debug_file = matching.file_basename_equals("test_debug_info_file_forced_native-bin.debug")
    env.expect.that_target(target).default_outputs().contains_predicate(debug_file)
    env.expect.that_target(target).output_group("debug_info").contains_predicate(debug_file)
    env.expect.that_target(target).action_named("NativeImage").contains_at_least_args(["-g"])

# Test: `debug_info_file_disabled`
# ---
# Verifies that `debug_info_file = 0` keeps the `.debug` file out of the declared outputs.
def _test_debug_info_file_disabled(name):
    java_library(
        name = "%s_java" % name,
        srcs = ["Main.java"],
    )
    native_image(
        name = "%s_native" % name,
        main_class = "Main",
        deps = [":%s_java" % name],
        debug = True,
        debug_info_file = 0,
        tags = _HELPER_TAGS,
    )
    analysis_test(
        name = name,
        impl = _test_debug_info_file_disabled_impl,
        target = "%s_native" % name,
        attr_values = _ANALYSIS_TEST_ATTRS,
    )

def _test_debug_info_file_disabled_impl(env, target):
    env.expect.that_target(target).default_outputs().not_contains_predicate(
        matching.file_basename_contains(".debug"),
    )

# Test: `without_apple_support`
# ---
# Verifies that `use_apple_support = False` analyzes and still produces the image (#567).
def _test_without_apple_support(name):
    java_library(
        name = "%s_java" % name,
        srcs = ["Main.java"],
    )
    native_image(
        name = "%s_native" % name,
        main_class = "Main",
        deps = [":%s_java" % name],
        use_apple_support = False,
        tags = _HELPER_TAGS,
    )
    analysis_test(
        name = name,
        impl = _test_without_apple_support_impl,
        target = "%s_native" % name,
        attr_values = _ANALYSIS_TEST_ATTRS,
    )

def _test_without_apple_support_impl(env, target):
    env.expect.that_target(target).action_named("NativeImage").contains_at_least_args(["-H:Class=Main"])

def _test_cc_toolchain_flags(name):
    java_library(name = name + "_java", srcs = ["Main.java"])
    native_image_layer(
        name = name + "_layer",
        deps = [":" + name + "_java"],
        cc_toolchain_flags = True,
        tags = _HELPER_TAGS,
    )
    analysis_test(
        name = name,
        impl = _test_cc_toolchain_flags_impl,
        target = name + "_layer",
        attr_values = _ANALYSIS_TEST_ATTRS | {"target_compatible_with": select({
            "@platforms//os:windows": ["@platforms//:incompatible"],
            "//conditions:default": [],
        })},
    )

def _test_cc_toolchain_flags_impl(env, target):
    action = env.expect.that_target(target).action_named("NativeImageLayer")
    action.argv().contains_predicate(matching.str_matches("--native-compiler-path=*native_compiler.sh"))

def _test_elide_archive(name):
    java_library(name = name + "_java", srcs = ["Main.java"])
    native_image(name = name + "_archive", deps = [":" + name + "_java"], static_library = True, executable_name = "calc", tags = _HELPER_TAGS)
    analysis_test(name = name, impl = _archive_impl, target = name + "_archive", attr_values = _ANALYSIS_TEST_ATTRS)

def _archive_impl(env, target):
    env.expect.that_target(target).action_named("NativeImage").contains_at_least_args(["--static-lib", "-H:Name=calc"])

def _test_elide_cosmo(name):
    java_library(name = name + "_java", srcs = ["Main.java"])
    native_image(name = name + "_cosmo", main_class = "Main", deps = [":" + name + "_java"], libc = "cosmo", cosmo_tools = ["x86_64-unknown-cosmo-cc"], gc = "serial", tags = _HELPER_TAGS)
    analysis_test(name = name, impl = _cosmo_impl, target = name + "_cosmo", attr_values = dict(_ANALYSIS_TEST_ATTRS, target_compatible_with = ["@platforms//os:linux", "@platforms//cpu:x86_64"]))

def _cosmo_impl(env, target):
    env.expect.that_target(target).action_named("NativeImage").contains_at_least_args(["--libc=cosmo", "-march=compatibility", "--gc=serial"])

def _test_configuration_lists(name):
    native_image_settings(name = name + "_settings", gc = "serial", march = "native")
    java_library(name = name + "_java", srcs = ["Main.java"])
    native_image(
        name = name + "_native",
        main_class = "Main",
        deps = [":" + name + "_java"],
        tags = _HELPER_TAGS,
        native_image_settings = [":" + name + "_settings"],
        march = "compatibility",
        reflection_configuration = "configuration/a/reflect-config.json",
        reflection_configurations = ["configuration/a/reflect-config.json", "configuration/b/reachability-metadata.json"],
    )
    analysis_test(name = name, impl = _configuration_lists_impl, target = name + "_native", attr_values = _ANALYSIS_TEST_ATTRS)

def _configuration_lists_impl(env, target):
    env.expect.that_target(target).action_named("NativeImage").contains_at_least_args(["--gc=serial", "-march=compatibility", "-H:ReflectionConfigurationFiles=tests/analysis/nativeimage/configuration/a/reflect-config.json,tests/analysis/nativeimage/configuration/b/reachability-metadata.json"])

def _test_runtime_inputs(name):
    java_library(name = name + "_java", srcs = ["Main.java"], javacopts = ["--add-modules=java.logging"])
    java_library(name = name + "_feature", srcs = ["Main.java"], neverlink = True)
    native_image_settings(name = name + "_defaults", runtime_jvm_flags = ["-Xms16m"], builder_jvm_flags = ["-Dexample=1"])
    native_image(
        name = name + "_native",
        deps = [":" + name + "_java"],
        native_image_settings = [":" + name + "_defaults"],
        build_time_deps = [":" + name + "_feature"],
        runtime_data = ["configuration/a/reflect-config.json"],
        data = ["configuration/a/resource-config.json"],
        inherit_javac_module_flags = True,
        main_class = "Main",
        build_report = True,
        stamp = 1,
        runtime_jvm_flags = ["-Xmx128m"],
        extra_args = ["-Dmode=$(COMPILATION_MODE)"],
        tags = _HELPER_TAGS,
    )
    analysis_test(name = name, impl = _runtime_inputs_impl, target = name + "_native", attr_values = _ANALYSIS_TEST_ATTRS)

def _runtime_inputs_impl(env, target):
    action = [a for a in target[TestingAspectInfo].actions if a.mnemonic == "NativeImage"][0]
    inputs = [f.basename for f in action.inputs.to_list()]
    env.expect.that_collection(inputs).contains_at_least(["resource-config.json", "libtest_runtime_inputs_feature.jar"])
    env.expect.that_collection(inputs).not_contains("reflect-config.json")
    env.expect.that_collection([f.basename for f in target[DefaultInfo].default_runfiles.files.to_list()]).contains("reflect-config.json")
    env.expect.that_collection(action.argv).contains_at_least(["-J-Dexample=1", "-R:MinHeapSize=16m", "-R:MaxHeapSize=128m", "--add-modules=java.logging"])
    env.expect.that_bool(any([arg.startswith("-Dmode=") and "$(" not in arg for arg in action.argv])).equals(True)
    env.expect.that_int(len(target[DefaultInfo].files.to_list())).equals(1)
    for group in ["build_report", "build_output_json", "build_status"]:
        env.expect.that_int(len(getattr(target[OutputGroupInfo], group).to_list())).equals(1)

def _test_invalid_runtime_option(name):
    native_image(name = name + "_native", deps = [], main_class = "Main", runtime_jvm_flags = ["-Dunsafe=true"], tags = _HELPER_TAGS)
    analysis_test(name = name, impl = _invalid_runtime_option_impl, target = name + "_native", expect_failure = True, attr_values = _ANALYSIS_TEST_ATTRS)

def _invalid_runtime_option_impl(env, target):
    env.expect.that_target(target).failures().contains_predicate(matching.contains("runtime_jvm_flags supports"))

def _test_windows_suffix(name):
    native_image(name = name + "_native", deps = [], main_class = "Main", executable_name = "explicit.exe", tags = _HELPER_TAGS)
    analysis_test(name = name, impl = _windows_suffix_impl, target = name + "_native", attr_values = _ANALYSIS_TEST_ATTRS)

def _windows_suffix_impl(env, target):
    env.expect.that_str(target[DefaultInfo].files.to_list()[0].basename).equals("explicit.exe")

## Exports.
def rules_graalvm_nativeimage_testsuite(name):
    test_suite(
        name = name,
        tests = [
            _test_gvm_modern_nativeimage,
            _test_shared_library_compatibility,
            _test_shared_exports,
            _test_configuration_lists,
            _test_runtime_inputs,
            _test_invalid_runtime_option,
            _test_windows_suffix,
            _test_elide_archive,
            _test_elide_cosmo,
            _test_native_image_configuration_file_directories,
            _test_native_image_configuration_file_directories_empty,
            _test_native_image_configuration_file_directories_mixed,
            _test_native_image_rejects_noncanonical_macos_static_archive,
            _test_linux_static_archive,
            _test_native_image_layer_smoke,
            _test_native_image_layer_with_directives,
            _test_native_image_consumes_layer,
            _test_layer_chain,
            _test_layer_leaf,
            _test_cc_toolchain_flags,
            _test_optimization_mode_none,
            _test_optimization_mode_size,
            _test_optimization_mode_level_3,
            _test_debug_info_file_forced,
            _test_debug_info_file_disabled,
            _test_without_apple_support,
        ],
    )

testsuite = rules_graalvm_nativeimage_testsuite
