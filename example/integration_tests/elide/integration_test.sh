#!/usr/bin/env bash
set -euo pipefail
bazel="${RULES_GRAALVM_BAZEL_COMMAND:-bazelisk}"
"$bazel" run --java_runtime_version=graalvm_25 //:languages
"$bazel" run //:hello
"$bazel" build @graalvm_maven//:truffle-replay @graalvm_asan//:manifest
