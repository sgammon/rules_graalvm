# GraalVM Rules for Bazel

Build native executables and C libraries from JVM applications, or use GraalVM as your Java toolchain on Linux, macOS and Windows.

[![Bazel Central Registry](https://img.shields.io/badge/Bazel%20Central%20Registry-rules__graalvm-247143)](https://registry.bazel.build/modules/rules_graalvm)
[![CI](https://github.com/sgammon/rules_graalvm/actions/workflows/on.push.yml/badge.svg)](https://github.com/sgammon/rules_graalvm/actions/workflows/on.push.yml)
[![Contributor Covenant](https://img.shields.io/badge/Contributor%20Covenant-v1.4-ff69b4.svg)](.github/CODE_OF_CONDUCT.md)
[![OpenSSF Best Practices](https://www.bestpractices.dev/projects/8287/badge)](https://www.bestpractices.dev/projects/8287)
[![OpenSSF Scorecard](https://api.securityscorecards.dev/projects/github.com/sgammon/rules_graalvm/badge)](https://securityscorecards.dev/viewer/?uri=github.com/sgammon/rules_graalvm)

[Quick start](#installation) · [Build performance](#build-performance) · [Native Image](./docs/native-image.md) · [Shared libraries](./docs/shared-libraries.md) · [Java toolchains](./docs/toolchain.md) · [Examples](#examples) · [Contributing](./.github/CONTRIBUTING.md)

## Installation

Add the [published module](https://registry.bazel.build/modules/rules_graalvm) to `MODULE.bazel`.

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

This example uses GraalVM CE 21.0.2 with JDK 21. The bootstrap toolchain lets
Bazel compile Java tools even when the machine has a different JDK installed.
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

Run `bazel run --java_runtime_version=graalvm_21 //:main-native`. The executable
prints `Hello, GraalVM!`. To keep this runtime for future builds, add
`build --java_runtime_version=graalvm_21` to `.bazelrc`.

### Upgrading an existing build

**Bazel 8 fails at `ctx.resolve_tools`?** Upgrade `rules_graalvm` from `0.11.1`
to [`0.12.0`](https://registry.bazel.build/modules/rules_graalvm/0.12.0) and
remove `--noincompatible_disallow_ctx_resolve_tools`. See the
[upgrade steps](./docs/upgrading.md#bazel-8-and-rules_graalvm-011x) if the error persists.

**In this checkout** you can also select [Elide GraalVM](./docs/elide.md)
with matching JavaScript and Python artifacts, use [a local SDK](./docs/toolchain.md#local-sdk)
or run the project build with [Banda](./docs/banda.md). These additions are pending release.

Existing targets keep their host SDK, output names and single-file defaults.
You can adopt the new features independently. See the [upgrade guide](./docs/upgrading.md)
for examples and compatibility checks.

<a id="keep-rebuilds-small"></a>

## Build performance

**A runtime config edit took 0.52 seconds and skipped native compilation.**
Use `runtime_data` for files the running program reads from runfiles. Keep files
that affect compilation in `data` or `additional_inputs`. These improvements
are available in this checkout and pending release.

| Workload | Baseline | With optimization | Savings |
| --- | ---: | ---: | ---: |
| Edit a config file | 26.10 s with `data` | **0.52 s** with `runtime_data` | **98%** less time |
| Build with a fresh Bazel output directory | 125.3 s with an empty disk cache | **14.6 s** with a warm disk cache | **88%** less time |

### Smaller compiler inputs

On supported Linux JDK 25 toolchains, existing targets automatically use fewer
SDK files. The isolated compiler launcher also reuses GraalVM's Java. For a
standalone image in our [Java example](./example/integration_tests/production/BUILD.bazel)
these changes cut the total declared input size by **60%**.

| Execution environment | SDK files | SDK bytes | All compiler inputs |
| --- | ---: | ---: | ---: |
| [Previous development build](https://github.com/sgammon/rules_graalvm/commit/c54464c3b8bff37e035258776bf3652ecd43c6a8) | 711 | 727 MB | 837 files · 967 MB |
| Default, including ordinary remote workers | 368 | 391 MB | **376 files · 391 MB** |
| [Workers with access to the pinned SDK](./docs/production.md#share-an-immutable-sdk) | 1 | 701 B | **9 files · 11 KB** |

The last row requires an immutable SDK on the execution platform. The one file
identifies the SDK and launches the compiler. Debug builds retain the full SDK.

We measured the timings and file sizes on a shared Linux x86-64 host with
Banda and GraalVM CE 25.5.5.0.3. The timed run used the previous development
build with the SDK already in the repository cache. The warm disk cache
restored both executables and the base layer. Input sizes come from Bazel
execution logs and use decimal units. The SDK download size stays the same.
Actual network transfers depend on cache contents.

[Set up a shared cache and check ABI compatibility](./docs/production.md#share-the-right-results) ·
[Compare layered and standalone Spring builds](./example/integration_tests/production#benchmark-a-spring-layer)

<details>
<summary>Reproduce the timings and check what rebuilds</summary>

From a checkout with Bazelisk, Python 3, a C toolchain and zlib development headers, run

```sh
cd example/integration_tests/production
BENCHMARK=1 python3 cache_test.py --jobs=1
python3 cache_test.py --jobs=1 --extra_execution_platforms=//:shared_sdk_host
```

The [test](./example/integration_tests/production/cache_test.py) times each Bazel
invocation, then runs both binaries and checks the execution log. It uses
separate output directories for the first build and the cache replay. It also
checks that changing Java code rebuilds both executables while reusing the
base layer, and that a heap flag change rebuilds only the affected image.

Compare the `//:plain` input counts printed by both commands. For a layered
executable, the total also includes its parent layer.

</details>

## Platform-aware toolchain registration (bzlmod)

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

| `platforms` | SDKs registered |
| --- | --- |
| Omitted or `["host"]` | Host only |
| `["linux-x64", "linux-aarch64"]` | Only the listed execution platforms |
| `["all"]` | All supported platforms for the selected release |

Use `"host"` and `"all"` on their own. Individual toolchains are available as
`@graalvm_toolchains//:gvm_<platform>`, `:jdk_<platform>` and `:bootstrap_<platform>`.
The host aliases are `@graalvm_toolchains//:native_image` and `:java_runtime`.

If developers on different hosts build for the same remote platform, set
`platform_repositories = True` in `gvm.graalvm` to give that SDK the same
repository name on every client. Keep the toolchain registration above.
You can omit `platforms` to try the naming change on the host alone.

See [`example/integration_tests/bzlmod_all_platforms`](./example/integration_tests/bzlmod_all_platforms)
for an end-to-end RBE example.

### Consuming SDK files from the resolved toolchain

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

| Goal | Start here |
| --- | --- |
| Build a native Java executable | [Quick start](#build-your-first-native-executable) · [Bazel 7–9 examples](./docs/examples.md) |
| Build Kotlin, Spring Boot or Micronaut applications | [Framework targets and tracing agent](./example/integration_tests/production/frameworks/BUILD.bazel) |
| Run native tests and measure coverage | [JUnit 4](./example/integration_tests/production/BUILD.bazel) · [JaCoCo](./example/integration_tests/production/coverage) |
| Link a native library into C or C++ | [Shared library example](./example/integration_tests/shared-lib) |
| Ship a standalone executable | [Static musl container](./example/integration_tests/production#package-a-static-executable) · [Cosmopolitan on Elide](./docs/elide.md#run-the-cosmopolitan-example) |
| Embed JavaScript and Python | [Elide SDK with aligned language artifacts](./example/integration_tests/elide) |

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

| Purpose | Label |
| --- | --- |
| Toolchain type for rule authors | `@rules_graalvm//graalvm/toolchain` |
| Java toolchain registration | `@graalvm//:jvm` |
| Native Image toolchain registration | `@graalvm//:sdk` |

The [installation example](#installation) registers both toolchains. If you
choose another repository name, replace `@graalvm` in the registration labels.

## Adoption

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

## Acknowledgements

Built on top of @andyscott's fantastic work with [rules_graal](https://github.com/andyscott/rules_graal). Several contributors helped greatly, especially with regard to Bazel's toolchains and C++ features: @fmeum and others.

[1]: https://bazel.build/extending/toolchains
[2]: ./docs/hermeticity.md

### Composing standalone Bazel modules

When a dependency declares a `graalvm.graalvm` SDK, the root module must
declare the same SDK name. The root declaration supplies the complete SDK
configuration, including platforms, downloads, setup actions and components.
Dependency SDK settings are ignored. Explicit `component` tags still
contribute to the shared SDKs. Include all platforms imported by consumers.
