#!/bin/sh
set -eu
case "$0" in
  /*) self=$0 ;;
  *) self=$PWD/$0 ;;
esac
root=${self%/"$RULES_GRAALVM_CC_DRIVER"}
exec "$root/$RULES_GRAALVM_CC_WRAPPER" "$@"
