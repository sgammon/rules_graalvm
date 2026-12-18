#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
if [[ $(uname -s) != Linux ]]; then
    echo "Skipping Linux production integration suite"
    exit 0
fi
bazel="${RULES_GRAALVM_BAZEL_COMMAND:-../../../tools/banda}"
"$bazel" test --jobs=1 --test_output=errors --nozip_undeclared_test_outputs \
    //:unit //coverage:native_coverage "$@"
"$bazel" run //coverage:cli "$@" -- execinfo "$PWD/bazel-testlogs/coverage/native_coverage/test.outputs/native.exec" |
    grep -E '1 of +2 +base/Base'
"$bazel" build --jobs=1 --stamp --output_groups=default,build_report,build_status \
    //:plain //:example_engine //modules:module //frameworks:kotlin //frameworks:spring //frameworks:micronaut "$@"
grep -q 'image_details' bazel-bin/plain.report.html
test "$(bazel-bin/modules/module-bin)" = "sample.app"
test "$(bazel-bin/frameworks/kotlin-bin)" = "Hello Kotlin"
test "$(bazel-bin/frameworks/spring-bin)" = "Hello Spring"
test "$(bazel-bin/frameworks/micronaut-bin)" = "Hello Micronaut"
