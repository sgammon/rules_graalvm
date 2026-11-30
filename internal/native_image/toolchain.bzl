"Utilities for using native compilers."

load(
    "@bazel_skylib//lib:dicts.bzl",
    "dicts",
)
load(
    "@bazel_skylib//lib:paths.bzl",
    "paths",
)
load("@bazel_skylib//lib:shell.bzl", "shell")
load(
    "@bazel_tools//tools/build_defs/cc:action_names.bzl",
    "CPP_LINK_DYNAMIC_LIBRARY_ACTION_NAME",
    "CPP_LINK_EXECUTABLE_ACTION_NAME",
    "CPP_LINK_STATIC_LIBRARY_ACTION_NAME",
    "C_COMPILE_ACTION_NAME",
)
load(
    "@bazel_tools//tools/cpp:toolchain_utils.bzl",
    "find_cpp_toolchain",
)
load(
    "@rules_cc//cc/common:cc_common.bzl",
    "cc_common",
)

def _compiler_wrapper(ctx, compiler, flags):
    wrapper = ctx.actions.declare_file(ctx.label.name + "_native_compiler.sh")
    ctx.actions.write(wrapper, """#!/bin/sh
set -eu
case "$0" in
  /*) self=$0 ;;
  *) self=$PWD/$0 ;;
esac
root=${self%%/%s}
# Native Image invokes this compiler from its temporary build directory. Keep its
# relative object paths and expose the execroot paths used by the Bazel toolchain.
for dir in external bazel-out; do
  if [ -d "$root/$dir" ] && [ ! -e "$dir" ]; then
    ln -s "$root/$dir" "$dir" 2>/dev/null || test -e "$dir"
  fi
done
exec %s %s "$@"
""" % (shell.quote(wrapper.path), shell.quote(compiler) if compiler.startswith("/") else '"$root"/' + shell.quote(compiler), " ".join([shell.quote(flag) for flag in flags])), is_executable = True)
    return wrapper

def resolve_cc_toolchain(ctx, transitive_inputs, *, is_windows):
    """Build a context struct for accessing the native C toolchain.

    Available struct properties:
    - `c_compiler_path`: Resolved path to the C compiler which should be used for the native image build.
    - `env`: Environment to use; includes an assembled `PATH` for older rule invocations.
    - `execution_requirements`: Resolved link and compile requirements.

    Args:
        ctx: Context from the rule implementation.
        transitive_inputs: List of transitive inputs (mutated).
        is_windows: Whether the target (and hence execution) platform is Windows.

    Returns:
        Resulting struct; see method documentation for parameters."""

    # begin resolving native toolchains
    cc_toolchain = find_cpp_toolchain(ctx)
    transitive_inputs.append(cc_toolchain.all_files)

    feature_configuration = cc_common.configure_features(
        ctx = ctx,
        cc_toolchain = cc_toolchain,
        requested_features = ctx.features,
        unsupported_features = ctx.disabled_features,
    )
    c_compiler_path = cc_common.get_tool_for_action(
        feature_configuration = feature_configuration,
        action_name = C_COMPILE_ACTION_NAME,
    )
    ld_executable_path = cc_common.get_tool_for_action(
        feature_configuration = feature_configuration,
        action_name = CPP_LINK_EXECUTABLE_ACTION_NAME,
    )
    ld_static_lib_path = cc_common.get_tool_for_action(
        feature_configuration = feature_configuration,
        action_name = CPP_LINK_STATIC_LIBRARY_ACTION_NAME,
    )
    ld_dynamic_lib_path = cc_common.get_tool_for_action(
        feature_configuration = feature_configuration,
        action_name = CPP_LINK_DYNAMIC_LIBRARY_ACTION_NAME,
    )
    compile_variables = cc_common.create_compile_variables(
        cc_toolchain = cc_toolchain,
        feature_configuration = feature_configuration,
    )
    compile_env = cc_common.get_environment_variables(
        feature_configuration = feature_configuration,
        action_name = C_COMPILE_ACTION_NAME,
        variables = compile_variables,
    )
    compile_requirements = cc_common.get_execution_requirements(
        feature_configuration = feature_configuration,
        action_name = C_COMPILE_ACTION_NAME,
    )
    link_variables = cc_common.create_link_variables(
        cc_toolchain = cc_toolchain,
        feature_configuration = feature_configuration,
    )

    # We assume that all link actions use the same environment and execution requirements.
    link_env = cc_common.get_environment_variables(
        feature_configuration = feature_configuration,
        action_name = CPP_LINK_EXECUTABLE_ACTION_NAME,
        variables = link_variables,
    )
    link_requirements = cc_common.get_execution_requirements(
        feature_configuration = feature_configuration,
        action_name = CPP_LINK_EXECUTABLE_ACTION_NAME,
    )

    # build final env and execution requirements
    env = dicts.add(compile_env, link_env)
    execution_requirements = compile_requirements + link_requirements

    path_set = {}
    tool_paths = [c_compiler_path, ld_executable_path, ld_static_lib_path, ld_dynamic_lib_path]
    for tool_path in tool_paths:
        tool_dir, _, _ = tool_path.rpartition("/")
        path_set[tool_dir] = None

    paths = sorted(path_set.keys())
    if is_windows:
        # Graal verifies the Visual Studio setup by looking for cl.exe in PATH,
        # which in turn relies on cmd.exe being in PATH.
        # https://github.com/oracle/graal/blob/46de6045d403bb373f65d5e3303f9d3d09f838df/substratevm/src/com.oracle.svm.driver/src/com/oracle/svm/driver/WindowsBuildEnvironmentUtil.java#L130-L135
        paths.append("C:\\Windows\\System32")
    else:
        # The tools returned above may be bash scripts that reference commands
        # in directories we might not otherwise include. For example,
        # on macOS, wrapped_ar calls dirname.
        if "/bin" not in path_set:
            paths.append("/bin")
            if "/usr/bin" not in path_set:
                paths.append("/usr/bin")

    # seal paths with hack above
    env["PATH"] = ctx.configuration.host_path_separator.join(paths)

    if getattr(ctx.attr, "cc_toolchain_flags", False):
        if is_windows:
            fail("cc_toolchain_flags requires a Unix C toolchain")
        flags = []
        for action, variables in [(C_COMPILE_ACTION_NAME, compile_variables), (CPP_LINK_EXECUTABLE_ACTION_NAME, link_variables)]:
            flags.extend(cc_common.get_memory_inefficient_command_line(
                feature_configuration = feature_configuration,
                action_name = action,
                variables = variables,
            ))
        wrapper = _compiler_wrapper(ctx, c_compiler_path, flags)
        driver = ctx.file._native_compiler_driver
        transitive_inputs.append(depset([driver, wrapper]))
        # Graal checks the compiler option for exact equality across all layers.
        env["RULES_GRAALVM_CC_DRIVER"] = driver.path
        env["RULES_GRAALVM_CC_WRAPPER"] = wrapper.path
        c_compiler_path = driver.path

    return struct(
        c_compiler_path = c_compiler_path,
        # The C toolchain's sysroot (a hermetic toolchain's libc and headers), or None.
        sysroot = cc_toolchain.sysroot,
        env = env,
        execution_requirements = execution_requirements,
    )
