#!/usr/bin/env bash
set -euo pipefail

bazel_command="${RULES_GRAALVM_BAZEL_COMMAND:-bazelisk}"
export MSYS2_ARG_CONV_EXCL='*'
"$bazel_command" build --incompatible_disallow_ctx_resolve_tools //sample

action="$("$bazel_command" aquery 'mnemonic("NativeImage", //sample:main-native)' --output=text)"
# Host-only toolchains must still resolve to a platform-specific SDK.
grep -Eq 'graalvm_(linux|macos|windows)_(x64|aarch64)' <<<"$action" || {
    echo "Native Image did not use the platform-specific SDK" >&2
    exit 1
}
grep -Eq -- '-J-Dpolyglot.engine.userResourceCache=.*main-native.polyglot-resources' <<<"$action" || {
    echo "Missing writable builder cache without emit_intermediate_dir" >&2
    exit 1
}

# One default file, including when the requested name already ends in .exe.
files="$("$bazel_command" cquery //sample:main-native --output=files | tr -d '\r')"
if [[ "$files" == *$'\n'* || ! "$files" =~ main-native(-bin|\.exe)$ ]]; then
    echo "Unexpected Native Image outputs: $files" >&2
    exit 1
fi
