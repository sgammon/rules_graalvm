#!/bin/sh
set -eu
case "$0" in
  /*) self=$0 ;;
  *) self=$PWD/$0 ;;
esac
root=${self%/"$RULES_GRAALVM_CC_DRIVER"}
case "$RULES_GRAALVM_CC" in
  /*) compiler=$RULES_GRAALVM_CC ;;
  *) compiler=$root/$RULES_GRAALVM_CC ;;
esac
# Native Image runs the compiler from its temporary build directory.
for dir in external bazel-out; do
  if [ -d "$root/$dir" ] && [ ! -e "$dir" ]; then
    ln -s "$root/$dir" "$dir" 2>/dev/null || test -e "$dir"
  fi
done
# The rule shell-quotes each flag before passing the list to this driver.
eval 'set -- '"$RULES_GRAALVM_CC_FLAGS"' "$@"'
exec "$compiler" "$@"
