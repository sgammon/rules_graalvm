"Target rule definitions, intended for use by rule users."

load(
    "//graalvm/nativeimage:layer_rules.bzl",
    _native_image_layer = "native_image_layer",
    _native_image_layer_import = "native_image_layer_import",
)
load(
    "//graalvm/nativeimage:rules.bzl",
    _native_image = "native_image",
    _native_image_shared_library = "native_image_shared_library",
    _native_image_test = "native_image_test",
)
load("//graalvm/nativeimage:testing.bzl", _native_image_trace = "native_image_trace", _native_junit_test = "native_junit_test")
load(
    "//graalvm/reachability:rules.bzl",
    _reachability_metadata = "reachability_metadata",
)
load(
    "//graalvm/webimage:rules.bzl",
    _web_image = "web_image",
)
load(
    "//internal/native_image:settings.bzl",
    _NativeImageLayerInfo = "NativeImageLayerInfo",
    _native_image_settings = "native_image_settings",
)

## Exports
native_image = _native_image
native_image_settings = _native_image_settings
native_image_shared_library = _native_image_shared_library
native_image_test = _native_image_test
native_image_layer = _native_image_layer
reachability_metadata = _reachability_metadata
web_image = _web_image

# buildifier: disable=name-conventions
NativeImageLayerInfo = _NativeImageLayerInfo
native_image_layer_import = _native_image_layer_import
native_image_trace = _native_image_trace
native_junit_test = _native_junit_test
