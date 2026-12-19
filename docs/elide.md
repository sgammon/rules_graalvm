# Elide GraalVM

Use the [Elide SDK](https://github.com/elide-dev/graal) with matching
[GraalJS](https://github.com/elide-dev/graaljs) and [GraalPy](https://github.com/elide-dev/graalpython).
The [runnable example](../example/integration_tests/elide) uses this checkout.
Add the following after declaring the rules module.

```starlark
gvm = use_extension("@rules_graalvm//:extensions.bzl", "graalvm")
gvm.graalvm(
    name = "graalvm",
    distribution = "elide",
    java_version = "25",
    version = "25.7.0-elide.8",
)
use_repo(gvm, "graalvm", "graalvm_toolchains", "graalvm_maven")
register_toolchains("@graalvm_toolchains//:all")
```

Select `elide` or `elide-ce` for CE, or `elide-ee` for EE. Check the distribution's
license before redistribution. Both editions have Linux x86-64 and arm64,
macOS arm64 and Windows x86-64 archives. Use the exact SDK release in
`version` and the Java feature level in `java_version`.

| SDK | JS | Python | Replay and DAP |
| --- | --- | --- | --- |
| 25.7.0-elide.8 | 25.7.0-elide.8.5 | 25.7.0-elide.8.4 | 25.7.0-elide.8.1 |
| 25.7.0-elide.7 | 25.7.0-elide.7.5 | 25.7.0-elide.7.5 | DAP in core, no replay |

Depend on `@graalvm_maven//:polyglot` and add `js-language`, `python-resources`
and `truffle-runtime` from the same repository to `runtime_deps`. The imports
resolve transitively and download on demand. For an existing Maven resolver,
load `elide_release` from `@rules_graalvm//graalvm:elide.bzl` in a .bzl file
and pass its `artifacts` and `repositories` to the resolver. Avoid mixing SDKs.

```sh
cd example/integration_tests/elide
bazel run --java_runtime_version=graalvm_25 //:languages
bazel run //:hello
bazel build @graalvm_asan//:manifest @graalvm_maven//:truffle-replay
```

## Run the Cosmopolitan example

On Linux x86-64, from `example/integration_tests/elide`, run

```sh
../../../tools/banda run --run_under=@cosmocc//:bin/ape-x86_64.elf //:cosmo
```

This manual target fetches the pinned Cosmocc 5.1.0 archive. Its setup converts
the host tools to ELF with the bundled assimilate utility. The generated
`bazel-bin/cosmo-bin.com` remains an Actually Portable Executable (APE).
Using the bundled loader also works on WSL without changing system binary
format handlers. The example explicitly includes the context header required
by the Elide compiler probes. The test prints `org.graalvm.polyglot.Context`.

## Native Image options

* For a Cosmopolitan executable on Linux x86-64 use `libc = "cosmo"` and
  `cosmo_tools = ["//tools:cosmocc"]` on `native_image`. Supply a filegroup of
  the complete unpacked compiler tree with one `x86_64-unknown-cosmo-cc`.
  The action adds its directory to PATH and produces a .com file. The default
  is `march = "compatibility"`. Choose `gc` and `march` supported by your SDK.
* On Linux add `elide_addons = ["llvm"]` to the SDK tag. Set `llvm_backend`
  to `"llvm"` or `"bitcode"` on the image and supply `llvm_tools` as a list
  of labels covering the host LLVM distribution with one opt executable.
* For Linux x86-64 add `elide_sanitizers = ["asan", "msan", "tsan"]` to the
  SDK tag and import the desired repositories with `use_repo`. Each exposes
  `archives`, `headers`, `jars` and `manifest` for explicit use in instrumented
  builds. Selecting a bundle alone does not instrument the application.
* Preview static libraries require a compiler implementing `--static-lib`
  (planned for .9, unavailable in both pinned SDKs). With a capable custom SDK,
  use `native_image(name = "calc", deps = [":entrypoints"], static_library = True)`.
  Supply C entry points and omit main_class. Link the target from cc_binary
  via CcInfo or request the image and headers output groups. This mode
  produces a library archive, distinct from a fully static executable.

## Pinning another release

Run the generator with the matching release versions. Review the hashes and
dependencies, format with buildifier and register the record in graalvm/elide.bzl.
The script checks archive sidecars and rejects conflicting POM dependency versions.

```sh
python3 tools/scripts/pin_elide.py --main 25.7.0-elide.8 --js 25.7.0-elide.8.5 \
  --python 25.7.0-elide.8.4 --replay 25.7.0-elide.8.1 > internal/elide_8.bzl
```
