# Contributing to rules_graalvm

Public macros live in `graalvm/`. The module extension in `extensions.bzl` connects
SDK declarations to `internal/graalvm_bindist.bzl`. Native Image action construction
lives in `internal/native_image/`. Add analysis tests to `tests/analysis/` and
consumer examples to `example/integration_tests/`.

Install Bazelisk. The Makefile and project CI use it to fetch [Banda](../docs/banda.md).
Run integration examples from their own directories with Bazelisk to test upstream releases.

```sh
./tools/banda test //tests/... //tools/... //.aspect/... //example/native:hello_test
./tools/banda build //example/native
git diff --check
```

Format changed Starlark with buildifier. Update the relevant guides in `docs/`.
To refresh the star chart, authenticate gh and run `python3 tools/scripts/star_history.py`.
The chart counts current stargazers by their star date, so removed stars are excluded.

Sign off commits with `git commit -s` under the [DCO](DCO.md). Preserve author
credit when combining patches. Include the commands and platforms you tested
in your PR. Draft PRs run the smaller Linux matrix.

## Make targets

Run `make help` to list targets and `make config` to inspect the selected flags.
Use `make unit-tests COVERAGE=no` for a quick pass, `make integration-test TEST=elide`
for a single example or `make test` for both suites. Scope the build with
`TARGETS` or tests with `TESTS`. Pass additional Bazel flags in `ARGS`.
Use `make docs` to regenerate the API reference and review the diff.
Put machine-specific settings in the ignored `local.bazelrc`.
