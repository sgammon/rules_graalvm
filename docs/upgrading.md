# Upgrading rules_graalvm

## Bazel 8 and rules_graalvm 0.11.x

If Bazel stops in `_native_image` with “Pass an executable or tools argument”
at `ctx.resolve_tools`, the failure happens during analysis, before GraalVM runs.

1. In `MODULE.bazel`, change the dependency to
   `bazel_dep(name = "rules_graalvm", version = "0.12.0")`. This is the first
   [Bazel Central Registry release](https://registry.bazel.build/modules/rules_graalvm/0.12.0)
   with the fix. The `0.11.2` tag was never published to the registry.
2. Remove `--noincompatible_disallow_ctx_resolve_tools` from your command,
   project and CI settings. Keep your existing GraalVM version and targets.
3. Run `bazel mod graph` and check the selected `rules_graalvm` version.
   If Bazel still loads old code, check `local_path_override`, `git_override`
   and command-line overrides. Rebuild the target with your usual flags.

For Java toolchain errors after upgrading, see the
[verified version combinations](modern-bazel.md#version-support-matrix).

## Upgrading from rules_graalvm 0.12.0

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
