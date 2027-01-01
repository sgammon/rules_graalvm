#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
# Only the root requests Linux. The child version is deliberately invalid.
bazel query --lockfile_mode=off '@sdk_toolchains//:all' | grep -Fx '@sdk_toolchains//:jdk_linux_x64'
