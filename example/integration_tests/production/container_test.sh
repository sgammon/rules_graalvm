#!/usr/bin/env bash
# Linux with musl-tools, Docker, and Bazelisk. The build context contains only the executable.
set -euo pipefail
cd "$(dirname "$0")"
bazel="${RULES_GRAALVM_BAZEL_COMMAND:-../../../tools/banda}"
"$bazel" build //:static --repo_env=CC="$(command -v musl-gcc)" \
    --@rules_graalvm//graalvm/nativeimage:target_abi=linux-musl "$@"
context=$(mktemp -d)
trap 'rm -rf "$context"' EXIT
cp bazel-bin/static-bin "$context/server"
if readelf -l "$context/server" | grep -q INTERP; then
    echo "Expected a static binary, found a program interpreter" >&2
    exit 1
fi
image=$(docker build -q -f Dockerfile "$context")
test "$(docker run --rm --network none --read-only "$image")" = "production v1"
echo "Verified scratch image $image"
