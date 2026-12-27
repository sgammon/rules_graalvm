# Building rules_graalvm with Banda

Install [Bazelisk](https://github.com/bazelbuild/bazelisk) as `bazelisk` or
`bazel`. The Makefile and root CI build, test and coverage jobs use
[Banda](https://github.com/elide-dev/banda) by default.

```sh
./tools/banda --version
make unit-tests COVERAGE=no
./tools/banda build //example/native
```

The launcher selects [Banda Preview 8](https://github.com/elide-dev/banda/releases/tag/v9.4.0-trufflestar.8)
(`9.4.0-trufflestar.8`). Bazelisk downloads the release from GitHub, checks
the platform-specific SHA-256 and caches it separately from stock Bazel.
Set `BANDA_CACHE` to change the cache directory.
No separate installer or GitHub login is required.

The preview provides binaries for Apple Silicon, Linux arm64 and Linux x86-64
(glibc and musl). On other platforms the launcher runs the upstream version
from `.bazelversion`. The examples and compatibility matrix use upstream
Bazelisk directly. To compare a result with upstream Bazel from the root,
run `bazelisk test //tests/...`. Consumers of rules_graalvm keep their own
Bazel version and do not install Banda.
