"Describes binary distribution coordinates for GraalVM releases."

load(
    "@bazel_skylib//lib:new_sets.bzl",
    "sets",
)
load(
    "@bazel_skylib//lib:paths.bzl",
    "paths",
)
load(
    "@bazel_skylib//lib:versions.bzl",
    "versions",
)
load("//graalvm:elide.bzl", "elide_distribution", "install_elide_addons")
load(
    "//internal:graalvm_bindist_legacy.bzl",
    _graal_archive_internal_prefixes = "graal_archive_internal_prefixes",
    _graal_native_image_version_configs = "graal_native_image_version_configs",
    _graal_version_configs = "graal_version_configs",
)
load(
    "//internal:graalvm_bindist_map.bzl",
    "ComponentDependencies",
    "VmReleaseVersions",
    "VmReleaseVersionsOracle",
    "resolve_distribution_artifact",
    "resolve_version_pair",
    Component = "DistributionComponent",
    Distribution = "DistributionType",
    Platform = "DistributionPlatform",
)
load(
    "//internal:jdk_build_file.bzl",
    _JDK_BUILD_TEMPLATE = "JDK_BUILD_TEMPLATE",
    _JDK_BUILD_TEMPLATE_BAZEL5 = "JDK_BUILD_TEMPLATE_BAZEL5",
)

_graal_v2_archive_internal_prefixes = {
    "macos": "Contents/Home",
    "linux": "",
    "windows": "",
}

_LEGACY_X86_TAG = "amd64"
_NONLEGACY_X86_TAG = "x64"
_LEGACY_DARWIN_TAG = "darwin"
_NONLEGACY_DARWIN_TAG = "macos"

_PLATFORM_CONSTRAINTS = {
    Platform.LINUX_X64: ["@platforms//os:linux", "@platforms//cpu:x86_64"],
    Platform.LINUX_AARCH64: ["@platforms//os:linux", "@platforms//cpu:aarch64"],
    Platform.MACOS_X64: ["@platforms//os:macos", "@platforms//cpu:x86_64"],
    Platform.MACOS_AARCH64: ["@platforms//os:macos", "@platforms//cpu:aarch64"],
    Platform.WINDOWS_X64: ["@platforms//os:windows", "@platforms//cpu:x86_64"],
}

_OS_ARCHIVE_TYPE = {
    "linux": "tar.gz",
    "macos": "tar.gz",
    "windows": "zip",
}

def _get_artifact_info(ctx, dist, platform, version, component = None, strict = True):
    info = resolve_distribution_artifact(
        dist,
        platform,
        version,
        ctx.attr.java_version,
        component,
        strict,
    )
    if info == None:
        return None
    return struct(component = component, **info)

def _get_platform_legacy(ctx, legacy):
    tag = not legacy and _NONLEGACY_X86_TAG or _LEGACY_X86_TAG

    if ctx.os.name == "linux":
        return ("linux-%s" % tag, "linux", "tar.gz")
    elif ctx.os.name == "mac os x":
        name = not legacy and _NONLEGACY_DARWIN_TAG or _LEGACY_DARWIN_TAG
        return ("%s-%s" % (name, tag), "macos", "tar.gz")
    else:
        fail("Unsupported operating system: " + ctx.os.name)

def _detect_host_platform_key(ctx):
    """Detect the platform key from the host OS."""
    os = ctx.os.name
    arch = ctx.os.arch
    if os == "linux":
        if arch in ("x86_64", "amd64"):
            return Platform.LINUX_X64
        elif arch == "aarch64":
            return Platform.LINUX_AARCH64
    elif os == "mac os x":
        if arch in ("x86_64", "amd64"):
            return Platform.MACOS_X64
        elif arch == "aarch64":
            return Platform.MACOS_AARCH64
    elif "windows" in os:
        if arch in ("x86_64", "amd64"):
            return Platform.WINDOWS_X64
    fail("Unsupported platform: %s %s" % (os, arch))

def _check_version(version, java_version, newdist):
    java_version_numeric = int(java_version)
    gvm_version_major = None

    if version != "latest":
        gvm_version_major = int(version.split(".")[0])

    if newdist:
        # rule 1: java less than 17 is not supported in the new distribution
        if java_version_numeric < 17:
            fail("Modern GraalVM distribution not available for Java version: '%s'" % java_version)

    elif gvm_version_major and gvm_version_major > 22:
        fail("Legacy GraalVM distributions not available at version '%s'" % version)

def _toolchain_config_impl(ctx):
    # The host platform of the machine evaluating this repo. Always auto-detected: this repo
    # aggregates toolchains across platforms, so it is never pinned to a single `platform_key`.
    host_pk = ctx.attr.platform_key or _detect_host_platform_key(ctx)
    sdk_repo = ctx.attr.sdk_repo

    # An empty `extra_platforms` is host-only mode; otherwise generate the requested set.
    selected = list(ctx.attr.extra_platforms) if ctx.attr.extra_platforms else [host_pk]
    host_in_set = host_pk in selected

    # (platform_key, sdk_repo_name) per selected platform. The host platform reuses the primary
    # `@<sdk_repo>//` SDK repo (which users also address directly, e.g. `@graalvm//:native-image`)
    # rather than a duplicate `@<sdk_repo>_<host>//`, so the host SDK is downloaded only once.
    # With `platform_repositories`, the host platform also uses its `@<sdk_repo>_<platform>//` repo, so a label
    # and the action input paths under it name the same repository on every host: a Linux client and a macOS
    # client building for Linux then share remote cache entries.
    toolchains = []
    for pk in selected:
        per_platform = ctx.attr.platform_repositories or pk != host_pk
        repo_name = "%s_%s" % (sdk_repo, pk.replace("-", "_")) if per_platform else sdk_repo
        toolchains.append((pk, repo_name))
    host_repo = "%s_%s" % (sdk_repo, host_pk.replace("-", "_")) if ctx.attr.platform_repositories else sdk_repo

    host_entry = "gvm_%s" % host_pk.replace("-", "_")
    host_jdk_entry = "jdk_%s" % host_pk.replace("-", "_")
    host_bootstrap_entry = "bootstrap_%s" % host_pk.replace("-", "_")

    platform_content = ""
    for pk, repo_name in toolchains:
        entry_name = "gvm_%s" % pk.replace("-", "_")
        constraints = ", ".join(['"%s"' % c for c in _PLATFORM_CONSTRAINTS[pk]])
        platform_content += """
alias(
    name = "toolchain_{entry_name}",
    actual = "{entry_name}",
    visibility = ["//visibility:public"],
)
toolchain(
    name = "{entry_name}",
    exec_compatible_with = [{constraints}],
    target_compatible_with = [{constraints}],
    toolchain = "@{repo_name}//:gvm",
    toolchain_type = "@rules_graalvm//graalvm/toolchain",
    visibility = ["//visibility:public"],
)
""".format(entry_name = entry_name, repo_name = repo_name, constraints = constraints)

    # Host convenience aliases for the native-image toolchain. Only emitted when the host platform
    # is in the selected set (an explicit host-excluding subset is a pure cross/RBE setup). Names:
    # `gvm` / `toolchain_gvm` are kept for backward compatibility; `native_image` is the ergonomic
    # alias.
    gvm_content = ""
    if host_in_set:
        gvm_content = """
alias(
    name = "toolchain_gvm",
    actual = "{host_entry}",
    visibility = ["//visibility:public"],
)
alias(
    name = "gvm",
    actual = "{host_entry}",
    visibility = ["//visibility:public"],
)
alias(
    name = "native_image",
    actual = "{host_entry}",
    visibility = ["//visibility:public"],
)
""".format(host_entry = host_entry)

    # Java runtime toolchain — only emitted when enable_java_toolchain is set.
    # Users can disable this with `toolchain = False` in graalvm_repository() if they
    # only need GraalVM for native-image and don't want to register it as a Java runtime.
    java_content = ""
    java_compiler_load = ""
    if ctx.attr.enable_java_toolchain:
        prefix = ctx.attr.toolchain_prefix or "graalvm"
        java_version = ctx.attr.java_version

        java_content = """
config_setting(
    name = "prefix_version_setting",
    values = {{"java_runtime_version": "{prefix}_{version}"}},
    visibility = ["//visibility:private"],
)
""".format(prefix = prefix, version = java_version)

        for pk, repo_name in toolchains:
            jdk_entry_name = "jdk_%s" % pk.replace("-", "_")
            constraints = ", ".join(['"%s"' % c for c in _PLATFORM_CONSTRAINTS[pk]])
            java_content += """
toolchain(
    name = "{jdk_entry_name}",
    exec_compatible_with = [{constraints}],
    target_compatible_with = [{constraints}],
    target_settings = [":prefix_version_setting"],
    toolchain_type = "@bazel_tools//tools/jdk:runtime_toolchain_type",
    toolchain = "@{repo_name}//:jdk",
    visibility = ["//visibility:public"],
)
""".format(jdk_entry_name = jdk_entry_name, constraints = constraints, repo_name = repo_name)

        # Host convenience aliases for the Java runtime: `toolchain` (back-compat) and `java_runtime`.
        if host_in_set:
            java_content += """
alias(
    name = "toolchain",
    actual = "{host_jdk_entry}",
    visibility = ["//visibility:public"],
)
alias(
    name = "java_runtime",
    actual = "{host_jdk_entry}",
    visibility = ["//visibility:public"],
)
""".format(host_jdk_entry = host_jdk_entry)

            # Java compiler toolchain for `--java_language_version=<java_version>`. `rules_java` only
            # defines compilers for the Java releases it knows (8 to 21, plus 25 in newer releases),
            # so builds targeting any other GraalVM Java version find no compiler at all. This one runs
            # javac on the GraalVM JDK itself, which always supports `--release <java_version>`.
            java_compiler_load = """load(
    "@rules_java//toolchains:default_java_toolchain.bzl",
    "DEFAULT_TOOLCHAIN_CONFIGURATION",
    "default_java_toolchain",
)
"""
            java_content += """
default_java_toolchain(
    name = "java_compiler",
    configuration = dict(DEFAULT_TOOLCHAIN_CONFIGURATION, java_runtime = "@{host_repo}//:jdk"),
    source_version = "{version}",
    target_version = "{version}",
    exec_compatible_with = [{constraints}],
    visibility = ["//visibility:public"],
)
alias(
    name = "java_compile_toolchain",
    actual = ":java_compiler_definition",
    visibility = ["//visibility:public"],
)
""".format(
                host_repo = host_repo,
                version = java_version,
                constraints = ", ".join(['"%s"' % c for c in _PLATFORM_CONSTRAINTS[host_pk]]),
            )

        if versions.is_at_least("7", versions.get()):
            for pk, repo_name in toolchains:
                bootstrap_entry_name = "bootstrap_%s" % pk.replace("-", "_")
                constraints = ", ".join(['"%s"' % c for c in _PLATFORM_CONSTRAINTS[pk]])
                java_content += """
toolchain(
    name = "{bootstrap_entry_name}",
    exec_compatible_with = [{constraints}],
    target_compatible_with = [{constraints}],
    target_settings = [":prefix_version_setting"],
    toolchain_type = "@bazel_tools//tools/jdk:bootstrap_runtime_toolchain_type",
    toolchain = "@{repo_name}//:jdk",
    visibility = ["//visibility:public"],
)
""".format(bootstrap_entry_name = bootstrap_entry_name, constraints = constraints, repo_name = repo_name)

            if host_in_set:
                java_content += """
alias(
    name = "bootstrap_runtime_toolchain",
    actual = "{host_bootstrap_entry}",
    visibility = ["//visibility:public"],
)
""".format(host_bootstrap_entry = host_bootstrap_entry)

    ctx.file("WORKSPACE", "workspace(name = \"{name}\")\n".format(name = ctx.name))
    ctx.file("BUILD.bazel", java_compiler_load + platform_content + gvm_content + java_content)
    if hasattr(ctx, "repo_metadata"):
        return ctx.repo_metadata(reproducible = True)
    return None

def _graal_updater_path(os):
    cmd = paths.join("bin", "gu")
    if "windows" in os:
        cmd = paths.join("bin", "gu.cmd")
    return cmd

def _graal_postinstall_actions(ctx, os):
    cmd = _graal_updater_path(os)
    if ctx.attr.setup_actions and len(ctx.attr.setup_actions) > 0:
        for action in ctx.attr.setup_actions:
            if not action.startswith("gu "):
                fail("GraalVM setup action did not start with 'gu'. Please only run GraalVM updater commands.")

            action_cmd = action.replace("gu ", "").split(" ")
            exec_result = ctx.execute([cmd] + action_cmd, quiet = False)
            if exec_result.return_code != 0:
                fail("Unable to run GraalVM setup action '{cmd}':\n{stdout}\n{stderr}".format(
                    cmd = action,
                    stdout = exec_result.stdout,
                    stderr = exec_result.stderr,
                ))

def _relative_binpath(tail, name, tail_override = None, prefix = "bin"):
    tail_fmt = ""
    if len(tail) > 0 or (tail_override != None and len(tail_override) > 0):
        tail_fmt = ".%s" % (tail_override or tail)
    return paths.join(prefix, "%s%s" % (name, tail_fmt))

def _render_alias(name, actual):
    return """
alias(
    name = "{name}",
    actual = "{actual}",
)
""".format(
        name = name,
        actual = actual,
    )

def _render_bin_alias(name, actual):
    return _render_alias(name, ":bin-%s" % actual)

def _render_bin_target(name, path, deps):
    fmt_deps = "[]"
    if len(deps) > 0:
        fmt_deps = "[\n%s\n]" % "\n".join(["        \"%s\"," % d for d in deps])

    return """
alias(
    name = "bin-{name}",
    actual = ":{path}",
)
filegroup(
    name = "bin-{name}-filegroup",
    srcs = [
        ":{path}",
    ],
    data = {deps},
)
""".format(
        name = name,
        path = path,
        deps = fmt_deps,
    )

def _build_component_graph(components):
    """Resolve dependencies for all components, returning each set first in a list which is eventually flattened.

    If there are no dependencies, the component itself is returned as the only list member."""

    effective_components = []
    unique_components = sets.make(components)
    for component in components:
        deps = ComponentDependencies.get(component, None)
        if deps != None:
            stanza = [i for i in deps if not sets.contains(unique_components, i)]
            for item in stanza:
                sets.insert(unique_components, item)

            # component itself + unique deps, with component last (reverse-topological)
            effective_components += (stanza + [component])
            sets.insert(unique_components, component)
        else:
            effective_components.append(component)
    return effective_components

def _detect_older_gvm_version(ctx):
    """Checks if a version should be treated as an "older" GraalVM version, before release alignment."""

    version = ctx.attr.version
    java_version = ctx.attr.java_version

    if java_version != "21" and not int(java_version) > 20:
        return version != None and _graal_version_configs.get(version) != None
    return False  # force newer resolution on java 21+

def _link_local_sdk(ctx, os):
    """Link an existing SDK without writing generated Bazel metadata into it."""
    path = ctx.attr.local_home
    if not (path.startswith("/") or (os == "windows" and path[1:3] in [":/", ":\\"])):
        fail("local_home requires an absolute path")
    home = ctx.path(path)
    tools = ["java.exe", "javac.exe", "native-image.cmd"] if os == "windows" else ["java", "javac", "native-image"]
    for tool in tools:
        if not home.get_child("bin").get_child(tool).exists:
            fail("local_home %r is missing bin/%s. Use the SDK home containing bin/." % (path, tool))
    for entry in home.readdir():
        if entry.basename not in ["BUILD", "BUILD.bazel", "MODULE.bazel", "MODULE.bazel.lock", "WORKSPACE", "WORKSPACE.bazel", "REPO.bazel"]:
            ctx.symlink(entry, entry.basename)

# The script doubles as the immutable SDK identity. On a local symlink-based
# sandbox its real path is inside the repository. A worker with ordinary files
# must supply the same immutable tree and marker at the digest-specific path.
_SDK_LAUNCHER = """#!/bin/sh
# rules_graalvm SDK v1 {platform} {prefix}
set -eu
home=$(dirname "$(readlink -f "$0")")
if [ ! -x "$home/bin/native-image" ] || [ ! -f "$home/lib/modules" ]; then
    home=/opt/rules_graalvm/{sha}
    if ! cmp -s "$0" "$home/sdk-launcher"; then
        echo "Missing or mismatched GraalVM SDK at $home. Check the shared_sdk execution platform." >&2
        exit 1
    fi
fi
if [ "$#" -gt 0 ] && [ "$1" = --rules-graalvm-launcher ]; then
    jar=$2
    shift 2
    exec "$home/bin/java" -cp "$jar" build.bazel.rules_graalvm.SysrootLauncher "$home/bin/native-image" "$@"
fi
exec "$home/bin/native-image" "$@"
"""

def _graal_bindist_repository_impl(ctx):
    """Implements the GraalVM repository rule (`graalvm_repository`)."""

    _platform_key = getattr(ctx.attr, "platform_key", None) or None

    downloads_pinned = True
    archive_sha = None
    archive_prefix = None
    _is_custom_url = bool(ctx.attr.url or ctx.attr.urls or ctx.attr.url_per_platform)

    # `maven_resource_bundle` is only meaningful for custom-URL toolchains; a map-resolved
    # distribution already knows its own Maven coordinates.
    if ctx.attr.maven_resource_bundle and not _is_custom_url:
        fail("`maven_resource_bundle` is only valid when a custom toolchain URL is set " +
             "(`url`, `urls`, or `url_per_platform`). Remove it, or switch to a custom URL.")
    if ctx.attr.maven_resource_bundle_sha256 and not ctx.attr.maven_resource_bundle:
        fail("`maven_resource_bundle_sha256` is only valid together with `maven_resource_bundle`.")

    # Filled in (custom-URL path) when a Maven resource bundle is downloaded; appended to the
    # generated BUILD so the extracted tree is exposed as the `maven_resource_bundle` filegroup.
    maven_bundle_build = ""

    # Custom URL / EA path: bypass the bindist map entirely. Used for Early Adopter / nightly /
    # dev builds whose URL is not yet known to the rules. The user supplies a URL (via `url`,
    # `urls`, or `url_per_platform`), `sha256` (or `sha256_per_platform`), and `strip_prefix`
    # (or `strip_prefix_per_platform`); the rule downloads that archive and wires it up the
    # same way as a map-resolved distribution.
    if _is_custom_url or ctx.attr.local_home:
        platform = _platform_key or _detect_host_platform_key(ctx)
        os = platform.split("-")[0]
        archive = _OS_ARCHIVE_TYPE[os]
        version = ctx.attr.version
        java_version = ctx.attr.java_version

        if ctx.attr.local_home:
            if platform != _detect_host_platform_key(ctx):
                fail("local_home can only provide the host SDK")
            _link_local_sdk(ctx, os)
        else:
            if ctx.attr.url_per_platform:
                # Multi-platform form — select by the detected platform tag.
                platform_url = ctx.attr.url_per_platform.get(platform)
                if not platform_url:
                    fail(("`url_per_platform` does not contain an entry for '{platform}'. " +
                          "Declared platforms: {known}. Add an entry for this host or use " +
                          "`target_compatible_with` on the consuming targets to skip it.").format(
                        platform = platform,
                        known = sorted(ctx.attr.url_per_platform.keys()),
                    ))
                urls = [platform_url]
                sha256 = ctx.attr.sha256_per_platform.get(platform, ctx.attr.sha256)
                strip_prefix = ctx.attr.strip_prefix_per_platform.get(platform, ctx.attr.strip_prefix)
            elif ctx.attr.urls:
                urls = list(ctx.attr.urls)
                sha256 = ctx.attr.sha256
                strip_prefix = ctx.attr.strip_prefix
            else:
                urls = [ctx.attr.url]
                sha256 = ctx.attr.sha256
                strip_prefix = ctx.attr.strip_prefix

            # Pre-flight URL validation — Bazel's downloader otherwise produces an opaque
            # NullPointerException when a URL lacks an http(s) scheme (the usual case being a
            # malformed format string). Catch the problem at the rule layer with a clear message.
            for candidate in urls:
                if not (candidate.startswith("http://") or candidate.startswith("https://")):
                    fail("not a url: %r (expected http:// or https://)" % candidate)

            # Accept hashes with a leading "sha256:" multihash/OCI-style prefix — common when
            # pasting from OCI manifests or `sha256sum --tag` output. Strip it so Bazel's
            # downloader sees the bare hex digest it expects.
            if sha256 and sha256.startswith("sha256:"):
                sha256 = sha256[len("sha256:"):]

            if not sha256:
                downloads_pinned = False

                # buildifier: disable=print
                print("rules_graalvm: custom GraalVM URL '%s' has no sha256; downloads will not be hermetic." % urls[0])

            dist_label = "GraalVM (custom URL)"
            if ctx.attr.distribution == "oracle":
                dist_label = "Oracle GraalVM (custom URL)"
            elif ctx.attr.distribution in ("ce", "community"):
                dist_label = "GraalVM CE (custom URL)"
            ctx.report_progress("Downloading %s %s" % (dist_label, version))

            ctx.download_and_extract(
                url = urls,
                sha256 = sha256,
                stripPrefix = strip_prefix,
            )

            if ctx.attr.distribution in ("elide", "elide-ce", "elide-ee") and not ctx.attr.elide_addons:
                archive_sha = sha256
                archive_prefix = strip_prefix
            install_elide_addons(ctx, platform)

            # Maven resource bundle: download + extract under `maven-bundle/`, hash-verified by
            # `maven_resource_bundle_sha256` (hermetic + hash-locked when provided). Exposed as the
            # `maven_resource_bundle` filegroup in the generated BUILD (below).
            if ctx.attr.maven_resource_bundle:
                bundle_sha256 = ctx.attr.maven_resource_bundle_sha256
                if bundle_sha256 and bundle_sha256.startswith("sha256:"):
                    bundle_sha256 = bundle_sha256[len("sha256:"):]
                if not bundle_sha256:
                    downloads_pinned = False

                    # buildifier: disable=print
                    print("rules_graalvm: maven_resource_bundle '%s' has no sha256; download will not be hermetic." % ctx.attr.maven_resource_bundle)
                ctx.report_progress("Downloading GraalVM Maven resource bundle")
                ctx.download_and_extract(
                    url = [ctx.attr.maven_resource_bundle],
                    output = "maven-bundle",
                    sha256 = bundle_sha256,
                )
                maven_bundle_build = "\n".join([
                    "",
                    "filegroup(",
                    '    name = "maven_resource_bundle",',
                    '    srcs = glob(["maven-bundle/**"], allow_empty = True),',
                    '    visibility = ["//visibility:public"],',
                    ")",
                    "",
                ])

        bin_tail = ""
        shell_tail = ""
        if "windows" in os:
            bin_tail = "exe"
            shell_tail = "cmd"

        _bin_paths = [
            ("gu", _relative_binpath(bin_tail, "gu", shell_tail), []),
            ("java", _relative_binpath(bin_tail, "java"), []),
            ("javac", _relative_binpath(bin_tail, "javac"), []),
            ("polyglot", _relative_binpath(bin_tail, "polyglot"), []),
            (Component.NATIVE_IMAGE, _relative_binpath(shell_tail, "native-image"), []),
        ]

        # `gu` component install is intentionally unsupported on custom URLs — EA and nightly
        # builds rarely ship a working `gu`, and we'd need per-URL component coordinates we
        # don't have. Users that need components should fall back to a map-resolved version.
        if ctx.attr.components and len(ctx.attr.components) > 0:
            fail("`components` is not supported together with `url` / `urls` / `url_per_platform`; " +
                 "components require a map-resolved GraalVM version.")

    elif ctx.attr.distribution == None or _detect_older_gvm_version(ctx):
        platform, os, archive = _get_platform_legacy(ctx, True)
        version = ctx.attr.version
        java_version = ctx.attr.java_version
        format_args = {
            "version": version,
            "platform": platform,
            "java_version": java_version,
            "archive": archive,
        }

        _check_version(version, java_version, False)

        # download graal
        config = _graal_version_configs[version]
        sha = config["sha256"][java_version][platform]
        urls = [url.format(**format_args) for url in config["urls"]]
        archive_internal_prefix = _graal_archive_internal_prefixes[platform].format(**format_args)

        ctx.download_and_extract(
            url = urls,
            sha256 = sha,
            stripPrefix = archive_internal_prefix,
        )

        # download native image
        native_image_config = _graal_native_image_version_configs[version]
        native_image_sha = native_image_config["sha256"][java_version][platform]
        native_image_urls = [url.format(**format_args) for url in native_image_config["urls"]]

        ctx.download(
            url = native_image_urls,
            sha256 = native_image_sha,
            output = "native-image-installer.jar",
        )

        cmd = _graal_updater_path(os)
        bin_tail = ""
        shell_tail = ""
        if "windows" in os:
            bin_tail = "exe"
            shell_tail = "cmd"

        _bin_paths = [
            ("gu", cmd, []),
            ("java", _relative_binpath(bin_tail, "java"), []),
            ("javac", _relative_binpath(bin_tail, "javac"), []),
            ("polyglot", _relative_binpath(bin_tail, "polyglot"), []),
            (Component.NATIVE_IMAGE, _relative_binpath(shell_tail, "native-image"), []),
        ]

        exec_result = ctx.execute([cmd, "install", "--local-file", "native-image-installer.jar"], quiet = False)
        if exec_result.return_code != 0:
            fail("Unable to install native image:\n{stdout}\n{stderr}".format(stdout = exec_result.stdout, stderr = exec_result.stderr))

        ctx.file("BUILD", """exports_files(glob(["**/*"]))""")
        ctx.file("WORKSPACE", "workspace(name = \"{name}\")".format(name = ctx.name))
        _graal_postinstall_actions(ctx, os)

    else:
        platform = _platform_key or _detect_host_platform_key(ctx)
        os = platform.split("-")[0]
        archive = _OS_ARCHIVE_TYPE[os]
        version_spec = ctx.attr.version
        distribution = ctx.attr.distribution or Distribution.COMMUNITY
        java_version_spec = ctx.attr.java_version

        dist_names = {
            "ce": "ce",
            "community": "ce",
            "oracle": "oracle",
            "gvm": "oracle",
        }
        dist_name = dist_names.get(distribution)
        if not dist_name:
            fail("Cannot find distribution name for GraalVM: " + distribution)

        # resolves potentially symbolic version strings; `latest` differs per distribution
        (java_version, version) = resolve_version_pair(java_version_spec, version_spec, dist_name)

        # new gvm distribution check
        _check_version(version, java_version, True)
        ctx.report_progress("Downloading GraalVM")

        # resolve & download vm
        dist_tag = "{dist}-{version}".format(dist = dist_name, version = version)
        format_args = {
            "version": version,
            "platform": platform,
            "java_version": java_version,
            "archive": archive,
        }

        # download graal
        config = _graal_version_configs.get(dist_tag) or resolve_distribution_artifact(
            dist_name,
            platform,
            version,
            java_version,
            strict = True,
        )
        if config == None:
            fail("Unable to locate GraalVM distribution '%s' at version '%s' for platform '%s'" % (
                dist_name,
                version,
                platform,
            ))

        sha = None
        prefix = None
        urls = []
        if "compatible_with" in config:
            # new-style config is completely flat
            sha = config["sha256"]

            # map other properties
            urls = [config["url"]]

            # an explicit per-entry prefix wins over the computed one; this is
            # needed for releases whose archives do not follow the usual
            # `graalvm-community-openjdk-<version>` layout (e.g. the
            # "Innovation" line of GraalVM releases).
            if "prefix" in config:
                prefix = config["prefix"]
            elif dist_name == Distribution.ORACLE and version in VmReleaseVersionsOracle:
                prefix = "graalvm-jdk-%s" % (VmReleaseVersionsOracle[version])
            elif dist_name != Distribution.ORACLE and version in VmReleaseVersions:
                prefix = "graalvm-community-openjdk-%s" % (VmReleaseVersions[version])
            else:
                fail("Unable to determine prefix value for archive '%s' at version '%s'" % (
                    dist_tag,
                    version,
                ))

        else:
            # old-style config
            if platform not in config["sha256"]:
                fail("Platform %s not supported at GraalVM version '%s' (distribution '%s'). Available: %s." % (
                    platform,
                    version,
                    distribution,
                    ", ".join(config["sha256"].keys()),
                ))
            if platform in config["sha256"]:
                sha = config["sha256"][platform]
            elif ctx.attr.sha256:
                sha = ctx.attr.sha256

            prefix = config["prefix"][os]
            urls = [url.format(**format_args) for url in config["urls"]]

        archive_internal_prefix = _graal_v2_archive_internal_prefixes[os].format(**format_args)
        effective_prefix = "%s/%s" % (prefix, archive_internal_prefix)
        archive_sha = sha or ctx.attr.sha256
        archive_prefix = effective_prefix
        dist_label = "GraalVM CE"
        if dist_name == "oracle":
            dist_label = "Oracle GraalVM"
        ctx.report_progress("Downloading %s %s" % (dist_label, version))

        ctx.download_and_extract(
            url = urls,
            sha256 = sha or ctx.attr.sha256,
            stripPrefix = effective_prefix,
        )
        bin_tail = ""
        shell_tail = ""
        if "windows" in os:
            bin_tail = "exe"
            shell_tail = "cmd"

        # pluck `gu` because we need to use it
        gu_cmd = _relative_binpath(bin_tail, "gu", shell_tail)

        _bin_paths = [
            ("gu", gu_cmd, []),
            ("java", _relative_binpath(bin_tail, "java"), []),
            ("javac", _relative_binpath(bin_tail, "javac"), []),
            ("polyglot", _relative_binpath(bin_tail, "polyglot"), []),
            (Component.NATIVE_IMAGE, _relative_binpath(shell_tail, "native-image"), []),
        ]

        _conditional_paths = [
            (Component.WASM, "wasm", _relative_binpath(bin_tail, "wasm"), []),
            (Component.PYTHON, "python", _relative_binpath(bin_tail, "python"), []),
            (Component.RUBY, "ruby", _relative_binpath(bin_tail, "ruby"), []),
            (Component.LLVM, "lli", _relative_binpath(bin_tail, "lli"), []),
            (Component.JS, "js", _relative_binpath(bin_tail, "js"), [
                _relative_binpath(bin_tail, paths.join("languages", "js", "bin", "js")),
            ]),
        ]

        all_components = []
        if ctx.attr.components and len(ctx.attr.components) > 0:
            ctx.report_progress("Downloading %s GraalVM components" % len(ctx.attr.components))

            # address dependencies
            resolved_components = _build_component_graph(ctx.attr.components)

            all_url_hash_pairs = [
                (c, _get_artifact_info(ctx, distribution, platform, version, component = c, strict = False))
                for c in resolved_components
            ]
            downloads = []
            manual = []
            for (component, info) in all_url_hash_pairs:
                if info == None:
                    manual.append(component)
                    continue

                # assemble file name
                file = info.url.split("/")[-1]
                downloads.append((info, file))

                # download component
                ctx.download(
                    url = [info.url],
                    sha256 = info.sha256,
                    output = file,
                )

            for (info, file) in downloads:
                ctx.report_progress("Installing GraalVM %s component" % info.component)

                exec_result = ctx.execute([gu_cmd, "install", "--local-file", file], quiet = True)
                if exec_result.return_code != 0:
                    fail("Unable to install component '{component}':\n{stdout}\n{stderr}".format(
                        component = info.component,
                        stdout = exec_result.stdout,
                        stderr = exec_result.stderr,
                    ))

            if len(manual) > 0:
                for manual_component in manual:
                    ctx.report_progress("Installing GraalVM %s component via gu" % manual_component)
                    exec_result = ctx.execute([gu_cmd, "install", manual_component], quiet = True)
                    if exec_result.return_code != 0:
                        fail("Unable to install component '{component}':\n{stdout}\n{stderr}".format(
                            component = manual_component,
                            stdout = exec_result.stdout,
                            stderr = exec_result.stderr,
                        ))

            all_components.extend(resolved_components)
            _bin_paths.extend(
                [(n, v, d) for (k, n, v, d) in _conditional_paths if k in all_components],
            )

    if ctx.name in ["native-image", "toolchain_native_image", "toolchain_gvm", "entry", "bootstrap_runtime_toolchain", "toolchain", "jdk", "jre", "jre-lib"]:
        fail("Cannot use name '%s' for repository name: It will clash with other targets" % ctx.name)

    ctx_alias = ctx.name
    if ctx.name == "graalvm":
        ctx_alias = "gvm_entry"

    ## render bin targets and aliases
    rendered_bin_targets = "\n".join([_render_bin_target(n, p, d) for (n, p, d) in _bin_paths])
    rendered_bin_aliases = "\n".join([_render_bin_alias(n, n) for (n, p, d) in _bin_paths])

    _bin_paths_map = {}
    _bin_paths_map.update([(k, v) for (k, v, d) in _bin_paths])
    rendered_bin_paths = struct(**_bin_paths_map)

    bootstrap_toolchain_alias = """
alias(
    name = "bootstrap_runtime_toolchain",
    actual = "@{repo}//:bootstrap_runtime_toolchain",
    visibility = ["//visibility:public"],
)
""".format(
        repo = ctx.attr.toolchain_config,
    )

    # if we're running on Bazel before 7, we need to omit the bootstrap toolchain, because
    # it doesn't yet exist in Bazel's internals.
    if not versions.is_at_least("7", versions.get()):
        bootstrap_toolchain_alias = ""

    # bazel 6+ has support for the `version` attribute on the `java_runtime` rule. earlier
    # versions do not, so we omit it.
    toolchain_template = _JDK_BUILD_TEMPLATE
    if not versions.is_at_least("6", versions.get()):
        toolchain_template = _JDK_BUILD_TEMPLATE_BAZEL5

    reproducible = downloads_pinned and not ctx.attr.local_home and not ctx.attr.components and not ctx.attr.setup_actions

    # Keep unknown layouts, mutable homes and post-install steps on the full SDK.
    # The stamp covers the entire extracted distribution, including the selected
    # subtree. Never embed the output base, a clock or an unverified URL.
    optimize = ctx.attr.enable_toolchain and reproducible and archive_sha and os == "linux" and java_version == "25"
    sdk_args = ""
    compiler_files = '    srcs = [":files"],'
    stamp_files = ""
    if optimize:
        sdk_args = '    native_image_files = ":native_image_files",\n    sdk_stamp = ":sdk_stamp",'
        ctx.file("sdk-launcher", _SDK_LAUNCHER.format(
            platform = platform,
            prefix = archive_prefix,
            sha = archive_sha,
        ), executable = True)
        stamp_files = """
filegroup(
    name = "sdk_stamp",
    srcs = select({
        "@rules_graalvm//graalvm/toolchain:shared_sdk": ["sdk-launcher"],
        "//conditions:default": [],
    }),
)
"""

        # Preserve both libc variants, JNI headers, the complete security
        # configuration and the SVM builder and link libraries. HotSpot's
        # static libjvm is distinct from SVM's required libjvm.
        compiler_files = """    srcs = glob(["**/*"], exclude = [
        "BUILD.bazel", "WORKSPACE", "WORKSPACE.bazel", "MODULE.bazel", "sdk-launcher",
        "lib/src.zip", "src.zip", "man/**", "docs/**", "legal/**", "jmods/**", "lib/ct.sym",
        "lib/static/**/libjvm.a", "lib/svm/**/*.src.zip",
        "lib/libnative-image-agent.so", "lib/libnative-image-diagnostics-agent.so",
    ]),"""

    toolchain_aliases_template = """
# Entry Aliases
alias(
    name = "entry",
    actual = ":{bin_java_path}",
)
alias(
    name = "graalvm",
    actual = ":entry",
)
alias(
    name = "{name}",
    actual = ":entry",
)

# Toolchains
alias(
    name = "jvm",
    actual = "toolchain",
)
alias(
    name = "java_compiler",
    actual = "@{repo}//:java_compile_toolchain",
    visibility = ["//visibility:public"],
)
alias(
    name = "toolchain",
    actual = "@{repo}//:toolchain",
    visibility = ["//visibility:public"],
)
{bootstrap_toolchain_alias}

load(
    "@rules_graalvm//internal:toolchain.bzl",
    "graalvm_sdk",
    "graalvm_engine",
)
graalvm_sdk(
    name = "gvm",
    native_image_bin = ":native-image",
    gvm_files = ":files",
{sdk_args}
    java_bin = ":bin-java",
    home = ":files",
    jdk_runtime = ":jdk",
    class_roots = ":class_roots",
    static_link_libs = ":static_link_libs",
    static_link_libs_musl = ":static_link_libs_musl",
    version = "{gvm_version}",
)
alias(
    name = "sdk",
    actual = "toolchain_gvm",
)
alias(
    name = "toolchain_gvm",
    actual = "@{repo}//:toolchain_gvm",
)

# Tool Aliases
{rendered_bin_aliases}
        """.format(
        name = ctx_alias,
        repo = ctx.attr.toolchain_config,
        bootstrap_toolchain_alias = bootstrap_toolchain_alias,
        rendered_bin_aliases = rendered_bin_aliases,
        bin_java_path = rendered_bin_paths.java,
        gvm_version = version,
        sdk_args = sdk_args,
    )

    # Static archives for a fully-static native-image link, exposed as cc_library targets so a
    # consumer can feed `static_link_libs` straight into a cc_* rule. The on-disk layout varies by
    # GraalVM version/OS, so the globs are recursive and only the libc dimension is split:
    #   - SVM clibraries: `lib/svm/clibraries/<plat>/*.a` (flat: CE 21, macOS) OR
    #     `lib/svm/clibraries/<plat>/{glibc,musl}/*.a` (libc-nested: GraalVM 24/25+).
    #   - SVM macros (e.g. truffle's libffi): `lib/svm/macros/**/...*.a` (depth varies by version).
    #   - JDK static libs: `lib/static/<plat>/*.a` (flat: macOS) OR `lib/static/<plat>/{glibc,musl}/*.a`.
    # Each per-platform SDK repo holds only its own platform dir. Recursive `**` catches every depth;
    # the per-variant `exclude` drops the other libc (a no-op on flat layouts, so both variants are
    # identical there). Kept out of the .format()'d alias template so the select()'s braces need no
    # escaping.
    static_link_libs_build = """
load("@rules_cc//cc:defs.bzl", "cc_library")

cc_library(
    name = "static_link_libs_glibc",
    srcs = glob(
        [
            "lib/svm/clibraries/**/*.a",
            "lib/svm/macros/**/*.a",
            "lib/static/**/*.a",
        ],
        exclude = ["**/musl/**"],
        allow_empty = True,
    ),
    visibility = ["//visibility:public"],
)

cc_library(
    name = "static_link_libs_musl",
    srcs = glob(
        [
            "lib/svm/clibraries/**/*.a",
            "lib/svm/macros/**/*.a",
            "lib/static/**/*.a",
        ],
        exclude = ["**/glibc/**"],
        allow_empty = True,
    ),
    visibility = ["//visibility:public"],
)

# `static_link_libs` follows `@rules_graalvm//graalvm/config:libc` for *direct* references (built
# in the target configuration). Accessed through the toolchain provider it resolves with the
# libc value in the toolchain's exec configuration (glibc by default); musl consumers read the
# provider's `static_link_libs_musl` field, which is a concrete target and so survives the
# toolchain's exec transition.
alias(
    name = "static_link_libs",
    actual = select({
        "@rules_graalvm//graalvm/config:musl": ":static_link_libs_musl",
        "//conditions:default": ":static_link_libs_glibc",
    }),
    visibility = ["//visibility:public"],
)
"""

    ctx.file(
        "BUILD.bazel",
        """
exports_files(glob(["**/*"]))

filegroup(
    name = "files",
    srcs = glob(["**/*"], exclude = ["sdk-launcher"]),
)

# Preserve the full home for Java, debug source lookup and SDK consumers.
filegroup(
    name = "native_image_files",
{compiler_files}
)
{stamp_files}

# Tool Targets
{rendered_bin_targets}

# Toolchain
{toolchain}

# Aliases
{aliases}

# Maven resource bundle (custom-URL toolchains that set `maven_resource_bundle`; empty otherwise)
{maven_bundle}
""".format(
            toolchain = toolchain_template.format(RUNTIME_VERSION = java_version),
            aliases = ctx.attr.enable_toolchain and (toolchain_aliases_template + static_link_libs_build) or "",
            rendered_bin_targets = rendered_bin_targets,
            maven_bundle = maven_bundle_build,
            compiler_files = compiler_files,
            stamp_files = stamp_files,
        ),
    )

    ctx.file("WORKSPACE.bazel", """
workspace(name = \"{name}\")
""".format(name = ctx.name))

    _graal_postinstall_actions(ctx, os)
    # Done.

    if hasattr(ctx, "repo_metadata"):
        # Installing components and running setup actions invokes the GraalVM Updater, which may
        # download artifacts that aren't pinned by a checksum.
        return ctx.repo_metadata(reproducible = reproducible)
    return None

_graalvm_bindist_repository = repository_rule(
    attrs = {
        "version": attr.string(
            mandatory = True,
            doc = """
GraalVM engine version, like `23.0.1`. Note that this version aligns with
OpenJDK release versions only for newer releases; in some cases, the
`java_version` and `version` differ, and in others they align.

GraalVM's "Innovation" releases carry their own version line and diverge from
the JDK version they ship: `25.1.3` provides JDK 25.0.3, `25.2.4` provides
JDK 25.0.4, and `25.5.5.0.3` provides JDK 25.0.5.0.3. Either version may be
named here. Note that GraalVM Community only publishes Innovation releases as
of JDK 25.0.3, so for the community distribution a JDK version at or above
that always resolves to one.

`latest` resolves per distribution: for Java 25 it is GraalVM CE 25.5.5.0.3
(Innovation 5) for `ce`, and Oracle GraalVM 25.0.4 for `oracle`.

This version is required in order to properly resolve artifacts for a given
GraalVM engine version.
            """,
        ),
        "java_version": attr.string(
            mandatory = True,
            doc = """
Specific (`17.0.8`) or major (`17`) Java version provided by the desired
GraalVM SDK release. This value is mandatory so that components and SDK
artifacts can properly be resolved; GraalVM releases each provide support
for multiple Java versions.

Early versions of GraalVM provide Java 8 and 11. This window slides as the
GraalVM release approaches current; at the time of this writing, Java 17
and Java 20 are provided, with Java 17 and Java 21 being the next release.
            """,
        ),
        "elide_addons": attr.string_list(),
        "distribution": attr.string(
            mandatory = False,
            doc = """
Specifies the type of distribution to download, install, and use. GraalVM
is distributed as Community Edition (also known as "CE"), and Oracle GraalVM,
which carries a different license and offers commercial support.

For these reasons, the default distribution is Community, and you can opt-in
to using the Oracle GVM distribution with the value `oracle`.

Before the Java 17/20 release (known internally as `23.0.1`), Oracle GraalVM
was known as GraalVM Enterprise Edition, or "GraalVM EE." To use an EE
distribution of GraalVM, use the `artifacts` attribute with a custom artifact
coordinate definition.
            """,
        ),
        "toolchain_prefix": attr.string(
            mandatory = False,
            doc = """
String prefix to use for the Java toolchain; if no value is provided, the
default value is `graalvm`, resulting in `graalvm_<java_major_version>` as the
name of the registered Java toolchain.

For example, if you install a GraalVM SDK with `java_version` set to `20`, the
toolchain will be named `graalvm_20`, and you can use it in a `.bazelrc` file
or on the command line with:

```
# run with your graalvm
build --java_runtime_version=graalvm_20

# build with your graalvm
build --tool_java_runtime_version=graalvm_20
```

Both flags are optional, and each are required for the related use case.
            """,
        ),
        "components": attr.string_list(
            mandatory = False,
            doc = """
Specifies the set of component names which should be installed or resolved for
this GraalVM SDK installation.

GraalVM "components" are language or engine modules, typically implemented via
the Truffle API. For example, GraalJs, GraalPy, and TruffleRuby are all made
available via this mechanism.

The GraalVM Rules know about component dependencies for components which ship
as part of GraalVM. For example, specifying `js` will install requisite component
dependencies (`regex` and `icu4j`).

If you want to define your own components or use third-party components which
are not shipped with GraalVM, see the `artifacts` attribute.
            """,
        ),
        "setup_actions": attr.string_list(
            mandatory = False,
            doc = """
Set of shell actions to run with the Graal Updater (`gu`) tool after SDK and
component installation is complete.

Some components need after-installation actions, like Espresso, which requires the
user to run `gu rebuild-images`. These commands can be defined and performed using
this attribute.
""",
        ),
        "enable_toolchain": attr.bool(
            mandatory = False,
            doc = """
Whether to define Java and GraalVM toolchain targets. These toolchain targets are
used by the modern version of the Native Image rules, and optionally by Baazel as
a Java Toolchain.
""",
        ),
        "toolchain_config": attr.string(
            mandatory = True,
            doc = """
Name to use for the toolchain configuration repository which is installed and set
up with GraalVM and Java toolchains. This repository is used as the actual host for
these toolchain configurations, with aliases from the main GraalVM repository.

Normally this name is generated and the user does not have to provide it.
""",
        ),
        "sha256": attr.string(
            mandatory = False,
            doc = """
SHA-256 fingerprint for the downloaded archive. Primary integrity input when `url` or `urls` is
set (a warning is emitted if absent). Otherwise used only as a fallback when a map-resolved
version is missing its per-platform hash.
""",
        ),
        "local_home": attr.string(doc = "Absolute path to an existing host GraalVM home."),
        "url": attr.string(
            mandatory = False,
            doc = """
Custom download URL for a GraalVM distribution. When set, this short-circuits the built-in
bindist lookup and uses the provided URL directly — useful for Early Adopter, nightly, or
private dev builds that are not yet in `graalvm_bindist_map.bzl`.

Requires `strip_prefix`. Strongly recommends `sha256` (a non-hermetic warning is emitted when
it is absent). Mutually shaped with `urls`: if both are set, `urls` wins.

`components` cannot be combined with `url` / `urls`; EA and nightly builds rarely ship a
functional `gu` component installer.
""",
        ),
        "urls": attr.string_list(
            mandatory = False,
            doc = """
Alternate form of `url` accepting a list of mirror URLs. Identical semantics otherwise; if both
`url` and `urls` are set, `urls` wins.
""",
        ),
        "strip_prefix": attr.string(
            mandatory = False,
            doc = """
Archive-internal prefix to strip during extraction. Required when using `url` / `urls`; the
rule cannot template this value for custom distributions. Ignored otherwise.
""",
        ),
        "url_per_platform": attr.string_dict(
            mandatory = False,
            doc = """
Per-host-platform download URLs, keyed by platform tag: `linux-x64`, `linux-aarch64`,
`macos-x64`, `macos-aarch64`, or `windows-x64`. When set, the rule selects the entry matching
the current host platform — a host missing from the map causes an analysis-time fail with a
clear diagnostic listing the declared platforms.

Use this instead of `url` / `urls` when the same `graalvm_repository` declaration needs to
support multiple host operating systems or architectures (the typical case for cross-platform
CI). Combine with `sha256_per_platform` and `strip_prefix_per_platform` for full per-platform
configuration.

Mutually exclusive with `url` and `urls`.
""",
        ),
        "sha256_per_platform": attr.string_dict(
            mandatory = False,
            doc = """
Per-platform SHA-256 fingerprints, keyed by the same platform tags as `url_per_platform`.
Optional but strongly recommended; missing entries fall back to the top-level `sha256` attr,
and a non-hermetic warning is printed when neither is set.
""",
        ),
        "strip_prefix_per_platform": attr.string_dict(
            mandatory = False,
            doc = """
Per-platform archive-internal prefixes, keyed by the same platform tags as `url_per_platform`.
Useful when the same distribution packages its archives differently across platforms (for
example, macOS archives that include a `Contents/Home` bundle wrapper). Missing entries fall
back to the top-level `strip_prefix` attr.
""",
        ),
        "maven_resource_bundle": attr.string(
            mandatory = False,
            doc = """
Optional URL pointing to a GraalVM Maven resource bundle to associate with a custom toolchain.

**Only valid with a custom URL** — that is, when `url`, `urls`, or `url_per_platform` is set.
A map-resolved distribution already carries its own Maven coordinates, so passing this attr
without a custom URL fails at analysis time with a clear diagnostic.

When set, the bundle is downloaded and extracted under `maven-bundle/` in the repo and exposed
as the `maven_resource_bundle` filegroup. Provide `maven_resource_bundle_sha256` to make the
download hermetic + hash-locked (a warning is printed otherwise). The bundle is not yet
consumed to resolve components; this makes it available + verified for that future feature.
""",
        ),
        "maven_resource_bundle_sha256": attr.string(
            mandatory = False,
            doc = """
SHA-256 of the `maven_resource_bundle` archive. **Only valid with `maven_resource_bundle`**;
setting it without the bundle URL fails at analysis time. Strongly recommended when the bundle
is set — without it the download is non-hermetic (a warning is printed). Accepts a leading
`sha256:` multihash prefix (stripped automatically).
""",
        ),
        "platform_key": attr.string(
            mandatory = False,
            doc = """
Explicit platform to download GraalVM for, instead of auto-detecting the host.
Must be a key from _PLATFORM_CONSTRAINTS (e.g. 'linux-x64', 'macos-aarch64').
Used by multi-platform `platforms` selection to create per-platform SDK repositories.
""",
        ),
    },
    implementation = _graal_bindist_repository_impl,
)

_toolchain_config = repository_rule(
    local = True,
    implementation = _toolchain_config_impl,
    attrs = {
        "sdk_repo": attr.string(mandatory = True),
        "platform_key": attr.string(mandatory = False),
        "extra_platforms": attr.string_list(mandatory = False),
        "enable_java_toolchain": attr.bool(default = True),
        "toolchain_prefix": attr.string(mandatory = False),
        "java_version": attr.string(mandatory = False),
        "target_compatible_with": attr.string_list(mandatory = False),
        "platform_repositories": attr.bool(default = False),
    },
)

def _resolve_platforms(platforms, register_all):
    """Resolve the `platforms` / legacy `register_all` inputs to a list of platform keys.

    Returns an empty list for host-only mode (the toolchain config repo then auto-detects the
    host platform) or a non-empty list of platform keys for multi-platform mode.
    """
    all_keys = list(_PLATFORM_CONSTRAINTS.keys())

    if register_all != None:
        if platforms != None:
            fail("Set either `platforms` or the legacy `register_all`, not both.")
        return all_keys if register_all else []

    # Legacy WORKSPACE entry point with neither attr set: preserve host-only behavior.
    if platforms == None:
        return []

    # An explicit empty list and the explicit `["all"]` sentinel mean every platform.
    if platforms == [] or platforms == ["all"]:
        return all_keys
    if platforms == ["host"]:
        return []

    for p in platforms:
        if p in ("all", "host"):
            fail(("`platforms` may not combine the '{sentinel}' sentinel with explicit platform " +
                  "keys; use [\"{sentinel}\"] alone, or list only platform keys.").format(sentinel = p))
        if p not in _PLATFORM_CONSTRAINTS:
            fail("Unknown platform '%s' in `platforms`. Valid keys: %s (or 'host' / 'all')." % (
                p,
                sorted(all_keys),
            ))
    return {key: True for key in platforms}.keys()

def graalvm_repository(
        name,
        java_version,
        version = "latest",
        distribution = None,
        toolchain = True,
        toolchain_prefix = "graalvm",
        target_compatible_with = [],
        components = [],
        setup_actions = [],
        register_all = None,
        toolchain_repo_name = None,
        platforms = None,
        platform_repositories = False,
        **kwargs):
    """Declare a GraalVM distribution repository, and optionally a Java toolchain to match.

    To register and use the GraalVM distribution as a toolchain, follow the Toolchains guide in the docs
    (`docs/toolchain.md`).

    If `distribution` is set to `oracle`, an Oracle GraalVM installation is downloaded. This variant of
    GraalVM may be subject to different license obligations; please consult Oracle's docs for more info.

    Oracle GraalVM distributions are downloaded directly from Oracle, which provides a `latest` download
    endpoint. Set `version` to `latest` (the default value) to download the latest available version of
    GraalVM matching the provided `java_version`.

    When installing the `latest` version of GraalVM, it is probably ideal to provide your own `sha256`.
    In this case, the `rules_graalvm` package does not provide an SHA256 hash otherwise.

    Args:
        name: Name of the VM repository.
        java_version: Java version to use/declare.
        version: Version of the GraalVM release.
        distribution: Which GVM distribution to download - `ce`, `community`, or `oracle`.
        toolchain: Whether to create a Java runtime toolchain from this GVM installation.
        toolchain_prefix: Name prefix to use for the Java toolchain; defaults to `graalvm`.
        target_compatible_with: Compatibility tags to apply.
        components: Components to install in the target GVM installation.
        setup_actions: GraalVM Updater commands that should be run; pass complete command strings that start with "gu".
        platforms: Which platforms to generate and register toolchains for. `None` (the default for the
          legacy WORKSPACE entry point) or `["host"]` generates only the host-platform toolchain; `[]` or
          `["all"]` generates toolchains for every supported platform; an explicit list such as
          `["linux-x64", "linux-aarch64"]` selects a subset. The Bzlmod `gvm.graalvm` tag defaults this to
          `["host"]`. Valid keys: `linux-x64`, `linux-aarch64`, `macos-x64`, `macos-aarch64`,
          `windows-x64`. The `"host"` / `"all"` sentinels may not be combined with explicit keys.
        register_all: Deprecated alias for `platforms` retained for the legacy WORKSPACE entry point.
          `True` is equivalent to `platforms = []` (all platforms); `False` to `platforms = ["host"]`.
          Cannot be combined with `platforms`.
        platform_repositories: Use `<name>_<platform>` for every selected platform, the host's included, instead
          of `<name>` for the host. Labels and action input paths then do not depend on the host, so clients on
          different operating systems share remote cache entries.
        toolchain_repo_name: Explicit name to give to the toolchain config repo; if `None` (default), a sensible
          name is used in the format `<name>_toolchains`.
        **kwargs: Passed to the underlying bindist repository rule.
    """

    if (version == "21.0.0" and (java_version != "21" and java_version != "21.0.0")):
        # buildifier: disable=print
        print("""
            Selected older GraalVM version at tag `21.0.0`; if you meant to select the newer Java 21 release,
            please set the `java_version` to `21`, and the GraalVM `version` to `23.1.0` or greater.
        """)

    if ((java_version == "21" or java_version == "22") or (
        version == "21.0.0" or
        version == "21.0.1" or
        version == "21.0.2" or
        version == "23.1.0" or
        version == "23.1.1" or
        version == "24.0.0" or
        version == "latest"
    )):
        if len(components) > 0:
            fail("""
                Components are no longer distributed via the GraalVM Updater (gu) tool at GraalVM 23.1.0+/Java 21+.
                Please use Maven components instead.

                To learn more about this transition, see: https://medium.com/graalvm/truffle-unchained-13887b77b62c
            """)

    toolchain_repo_name = toolchain_repo_name or (name + "_toolchains")

    # Resolve the requested platform set. An empty `extra_platforms` selects host-only mode (the
    # toolchain config repo auto-detects the host); a non-empty list selects multi-platform mode.
    extra_platforms = _resolve_platforms(platforms, register_all)

    custom_download = any([kwargs.get(k) for k in [
        "url",
        "urls",
        "url_per_platform",
        "sha256",
        "sha256_per_platform",
        "strip_prefix",
        "strip_prefix_per_platform",
        "maven_resource_bundle",
        "maven_resource_bundle_sha256",
    ]])
    if kwargs.get("local_home"):
        if platforms and platforms != ["host"] or register_all:
            fail("local_home supports only the host platform")
        if components or setup_actions or distribution in ("elide", "elide-ee", "elide-ce") or custom_download:
            fail("local_home cannot be combined with SDK downloads or setup actions")
        extra_platforms = []

    addons = kwargs.get("elide_addons", [])
    if distribution in ("elide", "elide-ce", "elide-ee"):
        if java_version != "25" or components or setup_actions:
            fail("Elide requires java_version = '25' and Maven dependencies instead of gu components")
        if custom_download:
            fail("Elide uses pinned SDK and Maven downloads. Do not mix it with custom URLs or hashes.")
        sdk = elide_distribution(name, version, "ee" if distribution == "elide-ee" else "ce", platforms or [], addons)
        kwargs.update(sdk)
        if extra_platforms:
            extra_platforms = [k for k in extra_platforms if k in sdk["url_per_platform"]]
    elif addons:
        fail("elide_addons requires an Elide distribution")

    _toolchain_config(
        name = toolchain_repo_name,
        sdk_repo = name,
        extra_platforms = extra_platforms,
        enable_java_toolchain = toolchain,
        toolchain_prefix = toolchain_prefix,
        java_version = java_version,
        target_compatible_with = target_compatible_with,
        platform_repositories = platform_repositories,
    )

    _graalvm_bindist_repository(
        name = name,
        version = version,
        java_version = java_version,
        distribution = distribution,
        components = components,
        setup_actions = setup_actions,
        enable_toolchain = toolchain,
        toolchain_config = toolchain_repo_name,
        **kwargs
    )

    # Host-only selection leaves extra_platforms empty. The config repository
    # discovers the host later, so declare its possible names lazily without
    # registering additional toolchains or probing the module extension host.
    sdk_platforms = extra_platforms
    if platform_repositories and not sdk_platforms:
        sdk_platforms = _PLATFORM_CONSTRAINTS.keys()
    for pk in sdk_platforms:
        _graalvm_bindist_repository(
            name = "%s_%s" % (name, pk.replace("-", "_")),
            version = version,
            java_version = java_version,
            distribution = distribution,
            components = components,
            setup_actions = setup_actions,
            enable_toolchain = toolchain,
            toolchain_config = toolchain_repo_name,
            platform_key = pk,
            **kwargs
        )
