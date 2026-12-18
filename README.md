# GraalVM Rules for Bazel

![Bazel 8](https://img.shields.io/badge/Bazel%208-black?logo=data%3Aimage%2Fsvg%2Bxml%3Bbase64%2CPD94bWwgdmVyc2lvbj0iMS4wIiBlbmNvZGluZz0iVVRGLTgiPz4KPHN2ZyBpZD0iTGF5ZXJfMiIgZGF0YS1uYW1lPSJMYXllciAyIiB4bWxucz0iaHR0cDovL3d3dy53My5vcmcvMjAwMC9zdmciIHZpZXdCb3g9IjAgMCA0My41NyA0My4zNyI%2BCiAgPGRlZnM%2BCiAgICA8c3R5bGU%2BCiAgICAgIC5jbHMtMSB7CiAgICAgICAgZmlsbDogIzAwNDMwMDsKICAgICAgfQoKICAgICAgLmNscy0yIHsKICAgICAgICBmaWxsOiAjMDA3MDFhOwogICAgICB9CgogICAgICAuY2xzLTMgewogICAgICAgIGZpbGw6ICM0M2EwNDc7CiAgICAgIH0KCiAgICAgIC5jbHMtNCB7CiAgICAgICAgZmlsbDogIzc2ZDI3NTsKICAgICAgfQogICAgPC9zdHlsZT4KICA8L2RlZnM%2BCiAgPGcgaWQ9IkxheWVyXzEtMiIgZGF0YS1uYW1lPSJMYXllciAxIj4KICAgIDxwYXRoIGNsYXNzPSJjbHMtMiIgZD0ibTIxLjc4LDMyLjY4djEwLjY5bC0xMC44OS0xMC44OXYtMTAuNjlsMTAuODksMTAuODlaIi8%2BCiAgICA8cGF0aCBjbGFzcz0iY2xzLTEiIGQ9Im0yMS43OCwzMi42OGwxMC45LTEwLjg5djEwLjY5bC0xMC45LDEwLjg5di0xMC42OVoiLz4KICAgIDxwYXRoIGNsYXNzPSJjbHMtMyIgZD0ibTEwLjg5LDIxLjc5djEwLjY5TDAsMjEuNTh2LTEwLjY5bDEwLjg5LDEwLjlaIi8%2BCiAgICA8cGF0aCBjbGFzcz0iY2xzLTMiIGQ9Im00My41NywxMC44OXYxMC42OWwtMTAuODksMTAuOXYtMTAuNjlsMTAuODktMTAuOVoiLz4KICAgIDxwYXRoIGNsYXNzPSJjbHMtMyIgZD0ibTIxLjc4LDMyLjY4bC0xMC44OS0xMC44OSwxMC44OS0xMC45LDEwLjksMTAuOS0xMC45LDEwLjg5WiIvPgogICAgPHBhdGggY2xhc3M9ImNscy00IiBkPSJtMTAuODksMjEuNzlMMCwxMC44OSwxMC44OSwwbDEwLjg5LDEwLjg5LTEwLjg5LDEwLjlaIi8%2BCiAgICA8cGF0aCBjbGFzcz0iY2xzLTQiIGQ9Im0zMi42OCwyMS43OWwtMTAuOS0xMC45TDMyLjY4LDBsMTAuODksMTAuODktMTAuODksMTAuOVoiLz4KICA8L2c%2BCjwvc3ZnPg%3D%3D&logoColor=gray)
[![CI](https://github.com/sgammon/rules_graalvm/actions/workflows/on.push.yml/badge.svg)](https://github.com/sgammon/rules_graalvm/actions/workflows/on.push.yml)
[![Contributor Covenant](https://img.shields.io/badge/Contributor%20Covenant-v1.4-ff69b4.svg)](CODE_OF_CONDUCT.md)
[![OpenSSF Best Practices](https://www.bestpractices.dev/projects/8287/badge)](https://www.bestpractices.dev/projects/8287)
[![OpenSSF Scorecard](https://api.securityscorecards.dev/projects/github.com/sgammon/rules_graalvm/badge)](https://securityscorecards.dev/viewer/?uri=github.com/sgammon/rules_graalvm)

---

> Latest release: [`0.12.0`](https://registry.bazel.build/modules/rules_graalvm)

Use [GraalVM](https://graalvm.org) with [Bazel](https://bazel.build) to:

- [Build native binaries from polyglot apps](./docs/native-image.md)
- [Build native shared libraries from Java or polyglot code](./docs/shared-libraries.md)
- [Use GraalVM as a Bazel Java toolchain](./docs/toolchain.md)
- [Easily use GraalVM Maven artifacts](./docs/maven-artifacts.md)
- [Resolve upstream reachability metadata for native images](./docs/reachability-metadata.md)
- [Install components with `gu`](./docs/components.md)

**Additional features:**

- [Example projects for all use cases](./docs/examples.md)
- [Hermetic compilation on all platforms](./docs/hermeticity.md)
- [Run tools from GraalVM directly](./docs/binary-targets.md)
- [Support for Bazel 7-9 (Bzlmod)](./docs/modern-bazel.md)
- [Legacy API, drop-in replacement for `rules_graal`](./docs/legacy-bazel.md)
- Support for macOS, Linux, Windows (including Native Image!) ([support matrix](./docs/modern-bazel.md))
- Support for the latest modern GraalVM releases (Community Edition and Oracle GraalVM)

## Getting Started

- [Installation](#installation)
- [Examples](#examples)
- [Usage: Java Toolchains](#usage-java-toolchains)
- [Usage: Native Image](#usage-native-image-modern-bazel)
- [Usage: Native Image (legacy API)](#usage-native-image-legacy-bazel)
- [Hermeticity & Strictness](#hermeticity-strictness)
- [GraalVM Toolchains](#graalvm-toolchains)

## Installation

> API docs for [`graalvm_repository`](./api/repositories.md)

**Via `WORKSPACE.bazel`:**

| Artifact                   | SHA256 |
| -------------------------- | ------ |
| `rules_graalvm-0.12.0.zip` | ``     |
| `rules_graalvm-0.12.0.tgz` | ``     |

```starlark
http_archive(
    name = "rules_graalvm",
    sha256 = "",
    strip_prefix = "rules_graalvm-0.12.0",
    urls = [
        "https://github.com/sgammon/rules_graalvm/releases/download/v0.12.0/rules_graalvm-0.12.0.zip",
    ],
)
```

```starlark
load("@rules_graalvm//graalvm:repositories.bzl", "graalvm_repository")
```

```starlark
graalvm_repository(
    name = "graalvm",
    distribution = "ce",  # `oracle`, `ce`, or `community`
    java_version = "23",  # `17`, `20`, `22`, `23`, etc.
    version = "23.0.0",  # pass graalvm or specific jdk version supported by gvm
)
```

```starlark
load("@rules_graalvm//graalvm:workspace.bzl", "register_graalvm_toolchains", "rules_graalvm_repositories")
```

```starlark
rules_graalvm_repositories()

register_graalvm_toolchains()
```

**Or, via `MODULE.bazel`:**

| Artifact                   | Integrity value |
| -------------------------- | --------------- |
| `rules_graalvm-0.12.0.zip` | ``              |
| `rules_graalvm-0.12.0.tgz` | ``              |

```starlark
bazel_dep(name = "rules_graalvm", version = "0.12.0")
```

```starlark
gvm = use_extension("@rules_graalvm//:extensions.bzl", "graalvm")

gvm.graalvm(
    name = "graalvm",
    version = "23.0.0",  # pass graalvm or specific jdk version supported by gvm
    distribution = "ce",  # `oracle`, `ce`, or `community`
    java_version = "23",  # `17`, `20`, `22`, `23`, etc.
)
use_repo(gvm, "graalvm")
register_toolchains("@graalvm//:jvm")
register_toolchains("@graalvm//:sdk")
```

### Platform-aware toolchain registration (bzlmod)

By default, `gvm.graalvm(...)` generates JDK + native-image toolchains for **every**
supported platform (`linux-x64`, `linux-aarch64`, `macos-x64`, `macos-aarch64`,
`windows-x64`) and exposes them through a single `graalvm_toolchains` aggregator.
Register them all with one line:

```starlark
gvm = use_extension("@rules_graalvm//:extensions.bzl", "graalvm")

gvm.graalvm(
    name = "graalvm",
    version = "23.0.0",
    distribution = "ce",
    java_version = "23",
)
use_repo(gvm, "graalvm", "graalvm_toolchains")

register_toolchains("@graalvm_toolchains//:all")
```

This is the recommended setup for both local host builds and remote build execution
(RBE). Registering every platform is **free for host-only builds**: Bazel only fetches
the GraalVM SDK for a platform whose toolchain is actually selected, so a local build
downloads exactly one SDK while RBE workers resolve the toolchain matching their
platform. Toolchain resolution picks the right one via
`target_compatible_with`/`exec_compatible_with` constraints.

To narrow the set, use the `platforms` attribute:

```starlark
gvm.graalvm(
    name = "graalvm",
    version = "23.0.0",
    distribution = "ce",
    java_version = "23",
    platforms = ["host"],                    # host only
    # platforms = ["linux-x64", "linux-aarch64"],  # explicit subset (e.g. linux RBE)
)
```

`["host"]` generates only the host-platform toolchain; an explicit list selects a
subset. The `"host"` / `"all"` sentinels may not be combined with explicit platform
keys. Individual toolchains are addressable as `@graalvm_toolchains//:gvm_<platform>`,
`:jdk_<platform>`, and `:bootstrap_<platform>`; the host toolchains are also aliased as
`@graalvm_toolchains//:native_image` and `:java_runtime`.

See [`example/integration_tests/bzlmod_all_platforms`](./example/integration_tests/bzlmod_all_platforms)
for an end-to-end RBE example.

#### Consuming SDK files from the resolved toolchain

Toolchain *resolution* is per-platform, but a rule that reaches into the SDK by raw
`@graalvm//:lib/...` label always gets the **host** download — which breaks a cross/RBE build
(e.g. a macOS host building a Linux target gets macOS files even though native-image resolved
the Linux toolchain). To get the **target platform's** files, read them from the toolchain
provider instead:

```starlark
def _impl(ctx):
    gvm = ctx.toolchains["@rules_graalvm//graalvm/toolchain"].graalvm
    cc_info = gvm.static_link_libs[CcInfo]          # SVM + JDK static archives for a static link
    class_roots = gvm.class_roots.files             # lib/modules, lib/jrt-fs.jar, lib/ct.sym
    jdk = gvm.jdk_runtime                            # java_runtime target (JavaRuntimeInfo)
    # ...

my_rule = rule(_impl, toolchains = ["@rules_graalvm//graalvm/toolchain"])
```

Provider fields (`GraalVMToolchainInfo`): `native_image_bin`, `home`, `jdk_runtime`,
`class_roots`, `static_link_libs`, `static_link_libs_musl`, `version` (`gvm_files` is retained
for back-compat). Each resolves to the selected platform's SDK repo.

**libc:** `static_link_libs` follows `@rules_graalvm//graalvm/config:libc` (default `glibc`) for
direct references, and the `@graalvm//:static_link_libs_{glibc,musl}` targets are addressable
directly. Through the toolchain provider the flag resolves to its default (the toolchain is
analyzed in the exec configuration), so for a **musl** link read the `static_link_libs_musl`
field — a concrete target that survives the exec transition. On macOS/Windows the two are
identical (no libc split).

## Examples

See the list of [examples](./docs/examples.md), which are used as continuous integration tests. Examples are available
for Bazel 7-9.

## Usage: Java Toolchains

You can use the `graalvm_repository` as a Java toolchain, by registering it like below:

**Via `WORKSPACE.bazel`:**

```starlark
load("@rules_graalvm//graalvm:workspace.bzl", "register_graalvm_toolchains", "rules_graalvm_repositories")
```

```starlark
rules_graalvm_repositories()

register_graalvm_toolchains()
```

**Via Bzlmod:**

```starlark
register_toolchains("@graalvm//:jvm")
register_toolchains("@graalvm//:sdk")
```

**To _use_ the toolchain, add this to your `.bazelrc`:**

```
build --extra_toolchains=@graalvm//:toolchain
build --java_runtime_version=graalvm_22
```

> **Note**
> If you name your repository `example` and set the Java version to `21`, your `java_runtime_version` would be `example_21`.

<a id="usage-native-image-modern-bazel"></a>

## Usage: Native Image

> API docs for [`native_image`](./api/defs.md)

**In a `BUILD.bazel` file:**

```python
load("@rules_java//java:defs.bzl", "java_library")
load("@rules_graalvm//graalvm:defs.bzl", "native_image")

java_library(
    name = "main",
    srcs = glob(["Main.java"]),
)

native_image(
    name = "main-native",
    deps = [":main"],
    main_class = "Main",
    native_image_tool = "@graalvm//:native-image",
)
```

### Native image toolchains

It is supported to specify the `native-image` tool as above, using the `native_image_tool` attribute
on your target. In fact, you _must_ do this _unless_ you register the GraalVM toolchains as shown in
the installation instructions.

When using toolchains, the `native_image_tool` attribute can be omitted, which delegates to Bazel's
toolchain system to resolve the tool:

**Resolve via toolchains:**

```python
native_image(
    name = "main-native",
    deps = [":main"],
    main_class = "Main",
)
```

**Or point to a specific `native-image` tool:**

```python
native_image(
    name = "main-native",
    deps = [":main"],
    main_class = "Main",
    native_image_tool = "@graalvm//:native-image",
)
```

<a id="usage-native-image-legacy-bazel"></a>

For packaging a native image, set `output_directory = True`. The target produces a directory containing the image and the adjacent files written by Native Image. Set `executable_name` to select the image basename inside it. Consumers can declare the directory as a single input and read the tool's build artifact manifest when `-H:+GenerateBuildArtifactsFile` is enabled.

## Usage: Native Image (legacy API)

> API docs for legacy [`native_image`](./api/legacy.md) rule

**In a `BUILD.bazel` file:**

```python
load("@rules_java//java:defs.bzl", "java_library")
load("@rules_graalvm//graal:graal.bzl", "native_image")

java_library(
    name = "main",
    srcs = glob(["Main.java"]),
)

native_image(
    name = "main-native",
    deps = [":main"],
    main_class = "Main",
)
```

> [!IMPORTANT]
> In the legacy rules, you don't have to specify `native_image_tool`, but on the other hand, the default target `@graalvm//:native-image` is hard-coded in. If you use a different repository name make sure to add the `native_image_tool` attribute to point to `@yourrepo//:native-image`.

<a id="hermeticity-strictness"></a>

## Hermeticity & Strictness

These rules attempt to strike as optimal a balance as possible between older Bazel support (starting at Bazel 7) and the
maximum possible strictness/hermeticity for action execution.

[Bazel Toolchains][1] are used to resolve the C++ compiler which is provided to `native-image`.
Toolchains are additionally used within the rules to provide and resolve tools from GraalVM itself.

For information about strictness tuning on each operating system, see the [hermeticity guide][2].

<a id="graalvm-toolchains"></a>

### GraalVM toolchain type

The GraalVM-specific toolchain type is available at:

```
@rules_graalvm//graalvm/toolchain:toolchain_type
```

If you install GraalVM at a repository named `@graalvm`, the toolchain targets are:

**Java toolchain:**

```
@graalvm//:jvm
```

**GraalVM toolchain:**

```
@graalvm//:sdk
```

The default `WORKSPACE` and Bzlmod installation instructions register both types of toolchains.
**The GraalVM toolchain is required** to perform builds with `native-image` (or you must provide a `native_image_tool`
target).

# Adoption

`rules_graalvm` is used in the following organizations and in [Bazel itself](https://github.com/bazelbuild/bazel/pull/19361), as part of the [Turbine](https://github.com/google/turbine) toolchain.

If you are using `rules_graalvm`, let us know with a PR!

<br />

<img src="./docs/images/google.svg" alt="Google logo" height=40 />

> Bazel uses `rules_graalvm` for [Native Turbine](https://github.com/bazelbuild/bazel/pull/19361).

<br />

<img src="./docs/images/netflix.png" alt="Netflix logo" height=50 />

> Netflix apparently uses it somehow.

<br />

<img src="./docs/images/elide.png" alt="Elide logo" height=40 />

> Elide uses `rules_graalvm` as part of the tooling for the [Elide Runtime](https://elide.dev), and for [Buildless](https://less.build).

<br />

[![Star History Chart](https://api.star-history.com/svg?repos=sgammon/rules_graalvm&type=Date)](https://star-history.com/#sgammon/rules_graalvm&Date)

# Acknowledgements

Built on top of @andyscott's fantastic work with [rules_graal](https://github.com/andyscott/rules_graal). Several contributors helped greatly, especially with regard to Bazel's toolchains and C++ features: @fmeum and others.

[1]: https://bazel.build/extending/toolchains
[2]: ./docs/hermeticity.md

### Native Image layer bundles

Use `native_image_layer` to build a layer. Its `layer_bundle` output group
selects the single `.nil` archive for distribution. Import a published archive
with its original runtime jars to build another layer or an executable.

```starlark
load("@rules_graalvm//graalvm:defs.bzl", "native_image", "native_image_layer_import")

native_image_layer_import(
    name = "base",
    src = "libbase.nil",
    classpath = ["base.jar"],
)

native_image(
    name = "app",
    deps = [":app_java"],
    layers = [":base"],
    main_class = "example.Main",
)
```

Match the producer's GraalVM, OS, architecture and jar contents. Supply module
jars through `modulepath`. Set `parent` to inherit an earlier import's classpath
and runtime libraries. For a self-contained intermediate bundle, supply all
producer jars and list its embedded ancestor libraries in `embedded_libraries`
(for example, `["libbase.so"]` on Linux). Use `runtime_libraries` for additional
native dependencies distributed separately. If the archive was renamed, set
`library_name` to the embedded layer library's basename.
