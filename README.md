# GraalVM Rules for Bazel

Build native executables and C libraries from JVM applications, or use GraalVM as your Java toolchain on Linux, macOS and Windows.

[![Bazel Central Registry](https://img.shields.io/badge/Bazel%20Central%20Registry-rules__graalvm-247143)](https://registry.bazel.build/modules/rules_graalvm)
[![CI](https://github.com/sgammon/rules_graalvm/actions/workflows/on.push.yml/badge.svg)](https://github.com/sgammon/rules_graalvm/actions/workflows/on.push.yml)
[![Contributor Covenant](https://img.shields.io/badge/Contributor%20Covenant-v1.4-ff69b4.svg)](.github/CODE_OF_CONDUCT.md)
[![OpenSSF Best Practices](https://www.bestpractices.dev/projects/8287/badge)](https://www.bestpractices.dev/projects/8287)
[![OpenSSF Scorecard](https://api.securityscorecards.dev/projects/github.com/sgammon/rules_graalvm/badge)](https://securityscorecards.dev/viewer/?uri=github.com/sgammon/rules_graalvm)

[Native Image](./docs/native-image.md) · [Shared libraries](./docs/shared-libraries.md) · [Java toolchains](./docs/toolchain.md) · [Examples](./docs/examples.md) · [Contributing](./.github/CONTRIBUTING.md)

## Installation

Add the [published module](https://registry.bazel.build/modules/rules_graalvm) to `MODULE.bazel`.

```starlark
bazel_dep(name = "rules_graalvm", version = "0.12.0")
bazel_dep(name = "rules_java", version = "9.1.0")

gvm = use_extension("@rules_graalvm//:extensions.bzl", "graalvm")
gvm.graalvm(
    name = "graalvm",
    distribution = "ce",
    java_version = "23",
    version = "23.0.0",
)
use_repo(gvm, "graalvm")
register_toolchains("@graalvm//:jvm", "@graalvm//:sdk")
```

Choose `version` for the distribution release and `java_version` for the JDK feature level.
See the [repository API](./docs/api/repositories.md), [legacy setup](./docs/legacy-bazel.md)
and [Bazel support matrix](./docs/modern-bazel.md).

### Build your first native executable

Install the C compiler and development headers for your platform. Create
`Main.java` next to `MODULE.bazel`.

```java
public class Main {
    public static void main(String[] args) {
        System.out.println("Hello, GraalVM!");
    }
}
```

Create `BUILD.bazel` in the same directory.

```starlark
load("@rules_java//java:defs.bzl", "java_library")
load("@rules_graalvm//graalvm:defs.bzl", "native_image")

java_library(name = "main", srcs = ["Main.java"])

native_image(
    name = "main-native",
    main_class = "Main",
    deps = [":main"],
)
```

Run `bazel run //:main-native`. The executable prints `Hello, GraalVM!`.

### Upgrading an existing build

**In this checkout** you can also select [Elide GraalVM](./docs/elide.md)
with matching JavaScript and Python artifacts, use [a local SDK](./docs/toolchain.md#local-sdk)
or run the project build with [Banda](./docs/banda.md). These additions are pending release.

Existing targets keep their host SDK, output names and single-file defaults.
You can adopt the new features independently. See the [upgrade guide](./docs/upgrading.md)
for examples and compatibility checks.

### Keep rebuilds small

On the development branch, put files needed only by the running program in
`runtime_data`. Editing them updates the runfiles without recompiling the image.
Keep files that influence compilation in `data` or `additional_inputs`.

The [production guide](./docs/production.md) covers shared caches, Linux sandboxing,
ABI compatibility, build reports, JUnit and release verification. Try the
[downstream examples](./example/integration_tests/production) with Java, Kotlin,
Spring Boot, Micronaut, JPMS and a static container.

### Platform-aware toolchain registration (bzlmod)

Existing builds register the host SDK by default. For remote execution on other
platforms, replace the host registration above with the following in your module.
This example uses the development version of the rules.

```starlark
gvm = use_extension("@rules_graalvm//:extensions.bzl", "graalvm")

gvm.graalvm(
    name = "graalvm",
    version = "23.0.0",
    platforms = ["all"],
    distribution = "ce",
    java_version = "23",
)
use_repo(gvm, "graalvm", "graalvm_toolchains")

register_toolchains("@graalvm_toolchains//:all")
```

Bazel fetches toolchains on demand. Choose platforms that have a published SDK
for your version and distribution. Native Image needs a matching execution
platform for each target.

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

The installation above registers the SDK. To run Java binaries with the same
JDK, add `build --java_runtime_version=graalvm_23` to `.bazelrc`. Use your
`toolchain_prefix` and Java feature version if they differ. See the
[Java toolchain guide](./docs/toolchain.md) for compiler configuration.

<a id="usage-native-image-modern-bazel"></a>

## Usage: Native Image

The [first example](#build-your-first-native-executable) uses the registered
toolchain. A target can also override the compiler executable with
`native_image_tool`. Keep the SDK registered so the action has its runtime
files. See the [Native Image guide](./docs/native-image.md) and
[API reference for this checkout](./docs/api/defs.md).

For packaging in this checkout, `output_directory = True` produces a directory
containing the image and adjacent files. Give packaging its own target if other
rules need the executable.

<a id="usage-native-image-legacy-bazel"></a>

## Usage: Native Image (legacy API)

> API docs for legacy [`native_image`](./docs/api/legacy.md) rule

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

<br />

<img src="./docs/images/elide.svg" alt="Elide logo" height="72" />

> Elide uses `rules_graalvm` as part of the tooling for the [Elide Runtime](https://elide.dev), and for [Buildless](https://less.build).

<br />

## Star history

[![Cumulative star dates for current GitHub stargazers](./docs/images/star-history.svg)](https://github.com/sgammon/rules_graalvm/stargazers)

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
