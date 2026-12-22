"""Collect reachability metadata and run JUnit suites as native tests."""

load("@rules_java//java/common:java_info.bzl", "JavaInfo")
load("//internal/native_image:common.bzl", "GVM_TOOLCHAIN_TYPE")
load(":rules.bzl", "native_image_test")

def _trace_impl(ctx):
    sdk = ctx.toolchains[GVM_TOOLCHAIN_TYPE].graalvm
    java = getattr(sdk, "java_bin", None)
    if not java:
        fail("native_image_trace requires a GraalVM SDK with java_bin and native-image-agent.")
    jars = depset(transitive = [dep[JavaInfo].transitive_runtime_jars for dep in ctx.attr.deps])
    metadata = ctx.actions.declare_directory(ctx.label.name + ".metadata")
    args = ctx.actions.args()
    args.add("-agentlib:native-image-agent=config-output-dir=" + metadata.path)
    args.add_all(ctx.attr.jvm_flags)
    launcher = java[DefaultInfo].files_to_run
    separator = ";" if launcher.executable.extension == "exe" else ":"
    args.add_joined("-cp", jars, join_with = separator)
    args.add(ctx.attr.main_class)
    args.add_all(ctx.attr.program_args)
    ctx.actions.run(
        executable = launcher,
        inputs = depset(ctx.files.data, transitive = [jars, sdk.gvm_files[DefaultInfo].files]),
        outputs = [metadata],
        arguments = [args],
        mnemonic = "NativeImageTrace",
        toolchain = Label(GVM_TOOLCHAIN_TYPE),
    )
    return [DefaultInfo(files = depset([metadata]))]

native_image_trace = rule(
    implementation = _trace_impl,
    doc = """Run a deterministic JVM workload during the build with the GraalVM agent.

Pass the output to configuration_file_directories. Only trace trusted programs with
declared inputs. The agent records observed paths and cannot prove completeness.
""",
    attrs = {
        "deps": attr.label_list(providers = [JavaInfo], mandatory = True),
        "data": attr.label_list(allow_files = True),
        "main_class": attr.string(mandatory = True),
        "program_args": attr.string_list(),
        "jvm_flags": attr.string_list(),
    },
    toolchains = [GVM_TOOLCHAIN_TYPE],
)

def native_junit_test(name, deps, test_classes, **kwargs):
    """Run JUnit 4 discovery on explicit classes on the JVM and then as a native test.

    Args:
        name: Bazel test name.
        deps: Test libraries including org.junit.runner.JUnitCore.
        test_classes: Fully qualified test classes or suites. JUnit discovers methods.
        **kwargs: Additional native_image_test attributes.
    """
    if not test_classes:
        fail("native_junit_test requires at least one class or suite in test_classes")
    runner = "org.junit.runner.JUnitCore"
    trace = name + "_trace"
    native_image_trace(
        name = trace,
        main_class = runner,
        deps = deps,
        program_args = test_classes,
        data = kwargs.get("data", []),
        testonly = True,
        visibility = ["//visibility:private"],
        tags = kwargs.get("tags"),
        target_compatible_with = kwargs.get("target_compatible_with"),
    )
    native_image_test(
        name = name,
        main_class = runner,
        deps = deps,
        args = test_classes,
        configuration_file_directories = kwargs.pop("configuration_file_directories", []) + [":" + trace],
        **kwargs
    )
