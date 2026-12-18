<!-- Generated with Stardoc: http://skydoc.bazel.build -->

Toolchain types and rules for GraalVM.

<a id="graalvm_engine"></a>

## graalvm_engine

<pre>
load("@rules_graalvm//graalvm:toolchain.bzl", "graalvm_engine")

graalvm_engine(<a href="#graalvm_engine-name">name</a>, <a href="#graalvm_engine-component">component</a>, <a href="#graalvm_engine-jvm">jvm</a>, <a href="#graalvm_engine-language">language</a>, <a href="#graalvm_engine-launcher">launcher</a>, <a href="#graalvm_engine-sdk">sdk</a>)
</pre>

Defines a GraalVM Engine Toolchain, which maps a GraalVM `component` to language-specific
tools and dependencies. If a `launcher` is supported for this component, it is also
mapped in this target.

GraalVM Engines implement native functionality in GVM; components are provided for things
such as `regex` and `icu4j`. Additionally, language implementations are modeled as
components: those are the tools which are described by a `graalvm_engine` target.

**ATTRIBUTES**


| Name  | Description | Type | Mandatory | Default |
| :------------- | :------------- | :------------- | :------------- | :------------- |
| <a id="graalvm_engine-name"></a>name |  A unique name for this target.   | <a href="https://bazel.build/concepts/labels#target-names">Name</a> | required |  |
| <a id="graalvm_engine-component"></a>component |  Name of the component which this GraalVM Engine maps and implements (for example, `js`).   | String | required |  |
| <a id="graalvm_engine-jvm"></a>jvm |  Java toolchain target provided by the GraalVM repository which hosts this engine. This target is used to resolve Java and the Java Compiler if needed.   | <a href="https://bazel.build/concepts/labels">Label</a> | required |  |
| <a id="graalvm_engine-language"></a>language |  Language implemented by this GraalVM Engine. This value is an arbitrary display label which may be used in mnemonics and other display values during the build. Optional. If no such value is provided and one is needed at runtime, the `component` name is used instead.   | String | optional |  `""`  |
| <a id="graalvm_engine-launcher"></a>launcher |  If this GraalVM Engine provides a language launcher binary, it is mapped for use in this attribute. If a language launcher is present, target aliases are created to easily be able to run it from the command line.   | <a href="https://bazel.build/concepts/labels">Label</a> | optional |  `None`  |
| <a id="graalvm_engine-sdk"></a>sdk |  Main GraalVM toolchain which hosts this engine. This target is used to propagate toolchain dependencies from the SDK installation, as GraalVM components rely on built-in libraries which reside in the GRAALVM_HOME path.   | <a href="https://bazel.build/concepts/labels">Label</a> | required |  |


<a id="register_graalvm_toolchains"></a>

## register_graalvm_toolchains

<pre>
load("@rules_graalvm//graalvm:toolchain.bzl", "register_graalvm_toolchains")

register_graalvm_toolchains(<a href="#register_graalvm_toolchains-name">name</a>, <a href="#register_graalvm_toolchains-register_java_toolchain">register_java_toolchain</a>, <a href="#register_graalvm_toolchains-register_gvm_toolchain">register_gvm_toolchain</a>)
</pre>

Register Bazel toolchains via the installed GraalVM repository.

The default repository `name` is `@graalvm`, but this should be set to whatever the target repository
is named (in the call to `graalvm_repository` or `graal_bindist_repository`).

The GraalVM toolchain registers a custom Bazel toolchain which allows resolution of tools like
`native-image`. If you opt out of installing the GraalVM toolchain, make sure you properly declare the
target tool in your `native_image` binary targets.


**PARAMETERS**


| Name  | Description | Default Value |
| :------------- | :------------- | :------------- |
| <a id="register_graalvm_toolchains-name"></a>name |  Name of the target repository; defaults to `@graalvm`.   |  `"@graalvm"` |
| <a id="register_graalvm_toolchains-register_java_toolchain"></a>register_java_toolchain |  Whether to register GraalVM as a Java toolchain. Defaults to `True`.   |  `True` |
| <a id="register_graalvm_toolchains-register_gvm_toolchain"></a>register_gvm_toolchain |  Whether to register a GraalVM-typed toolchain. Defaults to `True`.   |  `True` |


