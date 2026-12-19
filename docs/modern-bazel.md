# Usage from modern Bazel

## Installation in `MODULE.bazel`

The following setup uses the [published rules](https://registry.bazel.build/modules/rules_graalvm/0.12.0).
Use the [README example](https://github.com/sgammon/rules_graalvm#build-your-first-native-executable)
for the matching `Main.java` and `BUILD.bazel`.

```starlark
bazel_dep(name = "rules_graalvm", version = "0.12.0")
bazel_dep(name = "rules_java", version = "8.6.1")

gvm = use_extension("@rules_graalvm//:extensions.bzl", "graalvm")
gvm.graalvm(
    name = "graalvm",
    distribution = "ce",
    java_version = "21",
    version = "21.0.2",
)
use_repo(gvm, "graalvm")
register_toolchains("@graalvm//:jvm", "@graalvm//:sdk")
register_toolchains("@graalvm//:bootstrap_runtime_toolchain")
```

## GraalVM as a Java toolchain

Add `build --java_runtime_version=graalvm_21` to `.bazelrc` to use this JDK.
For a single target, run `bazel run --java_runtime_version=graalvm_21 //:main-native`.
Keep the runtime suffix aligned with `java_version`. Register the bootstrap
runtime alongside the SDK and JVM so Java build tools can use the selected JDK.

## Version support matrix

These combinations built and ran the README program on Linux x86-64.
They are examples for a new project. Existing projects can keep compatible
SDKs and Java rules when upgrading.

| Bazel | rules_graalvm | rules_java requested → resolved | GraalVM CE | Java runtime |
| --- | --- | --- | --- | --- |
| 8.1.1 | 0.12.0 | 8.6.1 → 8.6.1 | 21.0.2 | `graalvm_21` |
| 9.4.0 | 0.12.0 | 8.6.1 → 9.1.0 | 21.0.2 | `graalvm_21` |

## Java rules compatibility

| Symptom | What to check |
| --- | --- |
| Failure at `ctx.resolve_tools` | [Upgrade from 0.11.x](upgrading.md#bazel-8-and-rules_graalvm-011x) and remove the temporary compatibility flag. |
| Missing `use_header_compilation_direct_deps` on Bazel 8.1.1 | Run `bazel mod graph` to see which `rules_java` was selected. The example requests 8.6.1. Version 9.1.0 uses a newer Bazel API. |
| Missing bootstrap runtime toolchain | Register `@graalvm//:bootstrap_runtime_toolchain` and check the runtime suffix. |
| Unsupported Java class file version | Check the JDK producing the bytecode and the JDK in the selected GraalVM distribution. |

## Installation in `WORKSPACE.bazel`

For projects still using WORKSPACE, follow the [legacy setup](legacy-bazel.md).
