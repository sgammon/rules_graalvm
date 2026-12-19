# Production builds

The additions below are on the development branch. See the
[complete consumer module](../example/integration_tests/production/MODULE.bazel)
and [generated API](api/defs.md). Start with the defaults, then change one
setting at a time. Existing targets can keep their SDK, data and output names.

## Give each file the right lifetime

| Attribute | Use it for | Effect of editing a file |
| --- | --- | --- |
| `runtime_data` | Templates, external configuration and assets read by a running program | Updates runfiles, preserves the image action |
| `additional_inputs` | Build-only files referenced by flags such as `$(execpath :profile)` | Rebuilds the image |
| `data` | Existing targets and files needed by the compiler and program | Rebuilds the image |
| `deps` | Java runtime classpath | Changes to implementation jars invalidate the image |
| `build_time_deps` | Direct full jars for hosted features, including `neverlink` libraries | Changes invalidate that compiler invocation |
| `configuration_file_directories` | Agent-generated metadata or a directory of reachability files | Rebuilds the image |

Runfiles travel with `bazel run` and `bazel test`. A deployment that copies
only the executable must also package any external files it reads. Resources
embedded by Native Image belong in the compiler inputs. Hosted jars are visible
to reachability analysis, so avoid runtime references to hosted-only classes.
Declare any helper jars they need explicitly.

```starlark
load("@rules_graalvm//graalvm:defs.bzl", "native_image")

native_image(
    name = "service",
    deps = [":app"],
    main_class = "example.Main",
    runtime_data = ["service.conf"],
    march = "compatibility",
    build_report = True,
)
```

## Read-only home directories

If Native Image fails while writing `$HOME/.cache/org.graalvm.polyglot`, set
`relocate_polyglot_cache = True` on the affected `native_image`. Bazel gives
the builder a writable directory for its Truffle resources. It stays out of
the binary's default outputs and runfiles. With `emit_intermediate_dir = True`,
the cache lives under that existing directory instead.

For a Linux builder that also needs a writable home and temporary directory, use
`isolated_build = True` on its own. Both options affect build time only.

## Compiler inputs

On Linux, pinned JDK 25 distributions from the built-in catalog and Elide
SDKs without overlays automatically use a smaller compiler file set. Both
`native_image` and `native_image_layer` retain the module image, SVM builder
jars, JNI headers, security policies and native libraries for glibc and musl.
They omit JMODs, `ct.sym`, HotSpot's static JVM archives, tracing agents and
documentation. Java compilation, tracing and packaging can still use the full
installation. The SDK download stays the same size.

Debug builds, explicit `native_image_tool` overrides, mutable local homes,
custom archives, post-install actions and other platforms keep the full
compiler inputs. If you tried the earlier development branch, remove
`compact_sdk` from your targets. Published versions never required it.

## Share an immutable SDK

The default works with sandboxing and remote execution. Leave it in place
unless **every worker on the execution platform** can access the exact
repository-managed SDK outside the action input tree.

For a Linux host using Bazel's symlink sandbox, add this to your platform
package or add the constraint to an existing execution platform.

```starlark
platform(
    name = "shared_sdk_host",
    parents = ["@platforms//host"],
    constraint_values = ["@rules_graalvm//graalvm/toolchain:shared_sdk"],
)
```

Try the platform on one build with
`bazel build --extra_execution_platforms=//platforms:shared_sdk_host //:service`
if the package is `//platforms`. Keep the existing GraalVM toolchain registration.
The constraint belongs on the **execution** platform. It does not select a
remote worker pool by itself. Configure the pool through your executor's
platform properties.

The repository generates one executable stamp from the pinned archive SHA-256,
platform, extraction prefix and launcher recipe. The action key includes that
file. In a local symlink sandbox the launcher resolves its real path inside the
SDK. On workers that materialize ordinary files, provision the SDK as follows.

1. Verify the archive against the pinned SHA-256 and extract the same SDK home
   as the repository rule under `/opt/rules_graalvm/<archive-sha256>/`.
2. Copy the matching `@graalvm//:sdk-launcher` into that directory as
   `sdk-launcher`. Mount the whole tree read-only. Include `/bin/sh`, `dirname`,
   `readlink -f` and `cmp` on the worker.
3. Advertise `shared_sdk` only on platforms backed by those workers. Refresh
   the SDK and launcher together when updating the rules or distribution.

A missing or mismatched worker marker stops compilation. The marker identifies
the provisioned tree. Bazel cannot detect edits inside it, so never modify a
shared installation in place. Remove the constraint to return to declared
files. A shared action cache alone does not provide an SDK.

[Reproduce the measurements](../example/integration_tests/production/README.md)
and compare the [input counts](../README.md#smaller-compiler-inputs).

## Share the right results

Keep the repository cache for SDK downloads and use a disk cache for compiled
outputs. For example, on Linux start with the following command.

```sh
bazel build --disk_cache="$HOME/.cache/bazel-actions" //:service
```

For a shared cache, use an endpoint your organization controls. Give ordinary
consumers read access and let trusted CI populate it.

```sh
bazel build --remote_cache="$CACHE_URL" --noremote_upload_local_results \
  --@rules_graalvm//graalvm/nativeimage:target_abi=linux-x86_64-glibc-2.35 //:service
```

The ABI string partitions Native Image and layer actions. Choose a value that
describes the **worker** toolchain and sysroot, such as an immutable worker
image ID. It cannot detect libc by itself or lower the minimum libc a binary
requires. For local Linux builds using system GCC, one possible value is
`"$(getconf GNU_LIBC_VERSION | tr ' ' -)"`. Use the same value for a layer and
its consumers. A pinned Bazel C toolchain with a declared sysroot is preferable
to relying on system headers and libraries.

Match the execution and target OS and CPU using
[platform registration](../README.md#platform-aware-toolchain-registration-bzlmod).
Use `march = "compatibility"` for a portable baseline on supporting SDKs.
For per-platform choices, use `select()` on CPU constraints in `march` or
`native_image_settings`. Reserve `native` for homogeneous workers and recipients.
A platform name alone cannot distinguish all host CPU features.

On Linux, `isolated_build = True` gives the compiler a private scratch directory
under the output parent, including a temporary home and polyglot cache.
The launcher cleans it up after compilation. It uses the SDK’s Java on optimized
toolchains and a separate Java runtime on the fallback path. Leave it off if
your builder already supplies writable private paths.
Use `emit_intermediate_dir` when you want to retain compiler intermediates.

## Measure before adding layers

The [cache regression test](../example/integration_tests/production/cache_test.py)
builds a separate consumer with two output bases. It verifies cache hits, actual
binary output, a runtime edit, a reachable Java edit, a heap flag change, and
ABI partitioning. It never rewrites the checkout.

```sh
cd example/integration_tests/production
python3 cache_test.py --jobs=1
COMPARE_BINARIES=1 python3 cache_test.py --jobs=1
```

The comparison prints hashes from independent compilations. Use
`COMPARE_BINARIES=strict` to fail on a mismatch. Our CE 25 Linux test produced
different binary hashes even though disk and HTTP cache hits restored working
executables. Pin the SDK, compiler, sysroot, CPU target and build flags. Compare
the executable separately from build timing and memory statistics.

To test your own remote executor, supply `--remote_executor=...` and, if needed,
`--remote_cache=...` with a **fresh, isolated cache namespace** and matching
execution platforms. The script requires remote Native Image actions and checks
the second build for cache hits. The fixture uses local Linux C tooling by
default. Provision matching workers or register a hermetic C toolchain first.
Keep credentials in your Bazel configuration.

The small example took about 14 seconds after an app edit with either strategy.
Building the base layer cost tens of seconds and produced a large bundle.
Benchmark an actual framework shared by multiple executables before adopting
layers. See the [layer examples](../example/integration_tests/layers/sample).

## Diagnostics and outputs

```sh
bazel build //:service --output_groups=default,build_report,build_output_json
jq '.image_details.total_bytes, .resource_usage, .analysis_results' bazel-bin/service.build.json
jq -e '.image_details.total_bytes < 30000000' bazel-bin/service.build.json
```

`build_report = True` renders an offline HTML view of compiler JSON.
`build_output_json = True` requests JSON alone. Both require an SDK supporting
`-H:BuildOutputJSONFile`. The default file set stays unchanged.
`stamp = -1` follows Bazel's `--stamp`, `1` always exposes stable workspace
status and `0` is the default. Request the `build_status` output group to use it
as a sidecar. Inspect it before publication because it may contain host and
user information. No stamp is embedded in the executable.

Use `builder_jvm_flags` for options such as `-Xmx4g` for the compiler.
`runtime_jvm_flags` translates `-Xms`, `-Xmx` and `-Xss` to native defaults.
Share these through `native_image_settings`. Settings apply in order before
target-specific flags. Arbitrary Java launcher flags are not inherited.

For JPMS, set `main_module`, `modulepath` and optionally `main_class`.
`inherit_javac_module_flags` forwards only `--add-modules`, `--add-reads`
and `--add-exports` from direct Java dependencies with compilation information.
Other javac options remain on the Java compilation.

## Testing and metadata

Use [native_image_trace](api/defs.md#native_image_trace) to run a trusted,
deterministic JVM workload under the GraalVM agent during a build. Pass its
directory to `configuration_file_directories`. Declare all inputs. Avoid network
calls, credentials and destructive side effects. Exercise all relevant paths.
Review generated metadata before distributing it.

[native_junit_test](api/defs.md#native_junit_test) takes JUnit 4 class or suite
names. JUnit discovers methods. Tests execute once to collect metadata and
again as a native binary. For tests that cannot run at build time, use
`native_image_test` with an explicit main and reviewed metadata.

The [coverage example](../example/integration_tests/production/coverage) uses
matching offline JaCoCo instrumentation and runtime versions. It compiles the
measured class to Java 8 bytecode so probes initialize in the executable.
The test writes a JaCoCo execution file. This is an explicit workflow outside
Bazel's automatic LCOV collection.

## Verify a release

From a trusted checkout, run `tools/verify-release v0.12.0`. The script downloads
the archive and its attestation, checks the source repository, tag and reusable
release workflow, and prints the verified digest. Compare that digest to the
archive used in your build. Use the same command with your release tag.
