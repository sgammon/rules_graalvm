#!/usr/bin/env bash

set -o errexit -o nounset -o pipefail

# Manual re-releases pass a tag even when the dispatch ref is a branch.
TAG=${1:-${GITHUB_REF_NAME:?missing release tag}}
[[ $TAG =~ ^v[0-9]+\.[0-9]+\.[0-9]+([.-][a-zA-Z0-9.-]+)?$ ]] || exit 2
# The prefix is chosen to match what GitHub generates for source archives
PREFIX="rules_graalvm-${TAG:1}"
ARCHIVE="rules_graalvm-${TAG:1}.tar.gz"
git archive --format=tar --prefix="${PREFIX}/" "refs/tags/$TAG" | gzip -n > "$ARCHIVE"
SHA=$(shasum -a 256 "$ARCHIVE" | awk '{print $1}')

cat << EOF
## GraalVM Rules for Bazel

Verify this archive with \`tools/verify-release ${TAG}\` from a trusted checkout.
The SHA-256 digest of \`${ARCHIVE}\` is \`${SHA}\`.

## Using Bzlmod with Bazel 6+

1. Enable with \`common --enable_bzlmod\` in \`.bazelrc\`.
2. Add to your \`MODULE.bazel\` file:

\`\`\`starlark
bazel_dep(name = "rules_graalvm", version = "${TAG:1}")
\`\`\`

## Using WORKSPACE

Paste this snippet into your \`WORKSPACE.bazel\` file:

\`\`\`starlark
load("@bazel_tools//tools/build_defs/repo:http.bzl", "http_archive")
http_archive(
    name = "rules_graalvm",
    sha256 = "${SHA}",
    strip_prefix = "${PREFIX}",
    url = "https://github.com/sgammon/rules_graalvm/releases/download/${TAG}/${ARCHIVE}",
)
EOF

awk 'f;/--SNIP--/{f=1}' example/integration_tests/bzlmod/WORKSPACE.bazel
echo "\`\`\`"
