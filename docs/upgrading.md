# Upgrading from rules_graalvm 0.12.0

Start by updating only the rules dependency. Keep your GraalVM release,
Java version, toolchain registration and build flags fixed. Commit the
Bzlmod lockfile changes after reviewing the resolved SDK and dependencies.
This checkout adds the following choices beyond the published release.

| If you need | Keep or change |
| --- | --- |
| An existing host build | Keep your current registration. Omitting `platforms` selects the host. |
| Remote execution | Set `platforms` to the matching SDK keys and register `@graalvm_toolchains//:all`. Ensure each execution platform matches its target. |
| A single shared library file | Keep `native_image(shared_library = True)`. Existing output paths stay the same. |
| C/C++ consumers | Use [shared library exports](shared-libraries.md). This opts into a target-specific directory and generated headers. |
| A debug build | Automatic Linux debug sidecars are in runfiles and the `debug_info` output group. Forcing `debug_info_file = 1` adds another default output. |
| One file from a multi-output target | Use a `filegroup` with `output_group = "image"`. For a packaging target with `output_directory = True`, consume the directory instead. |
| A different SDK | Test [Elide](elide.md) or a [local SDK](toolchain.md#local-sdk) in a separate change. Keep Java and language artifacts aligned. |

Before rollout, build and run a representative target in release and debug modes
on every supported platform. Compare `bazel cquery --output=files //app:binary`
with the previous release. Check any packaging rule using `$(location)`, test
a native entry point and run the deployed executable without a JDK.

If a check fails, revert the dependency and lockfile together. Banda builds
this project. Using these rules does not install Banda in a downstream workspace.
