"""Pinned Elide GraalVM releases and Maven coordinates."""

load("@bazel_tools//tools/build_defs/repo:http.bzl", "http_file")
load("//internal:elide_7.bzl", _a7 = "ARCHIVES", _j7 = "JARS", _v7 = "VERSIONS")
load("//internal:elide_8.bzl", _a8 = "ARCHIVES", _j8 = "JARS", _v8 = "VERSIONS")

ELIDE_VERSION = _v8["main"]
_RELEASES = {_v7["main"]: (_v7, _a7, _j7), _v8["main"]: (_v8, _a8, _j8)}

_BASE = "https://maven.elide.dev/gvm-elide/"
_PLATFORMS = {
    "linux-x64": "linux-amd64",
    "linux-aarch64": "linux-aarch64",
    "macos-aarch64": "macos-aarch64",
    "windows-x64": "windows-amd64",
}

def elide_release(version = ELIDE_VERSION):
    """Return the SDK and its matching language, replay, and Maven pins.

    Args:
        version: Exact Elide release, never a floating alias.

    Returns:
        A struct with versions, repositories and Maven artifacts.
    """
    if version not in _RELEASES:
        fail("Unknown Elide release %s. Expected one of %s" % (version, _RELEASES.keys()))
    versions, archives, jars = _RELEASES[version]
    repos = {k: _BASE + prefix + versions[k] for k, prefix in {
        "main": "",
        "js": "graaljs/",
        "python": "graalpython/",
        "replay": "replay/",
    }.items() if k in versions}
    return struct(
        versions = versions,
        archives = archives,
        jars = jars,
        repositories = repos.values(),
        artifacts = [ga + ":" + versions[info[0]] for ga, info in jars.items()],
        repos = repos,
    )

def _maven_impl(ctx):
    ctx.file("BUILD.bazel", ctx.attr.build_file)

_maven = repository_rule(implementation = _maven_impl, attrs = {"build_file": attr.string()})

def _maven_imports(name, release):
    lines = ['load("@rules_java//java:defs.bzl", "java_import")', 'package(default_visibility = ["//visibility:public"])']
    for ga, (train, sha, deps) in release.jars.items():
        group, artifact = ga.split(":")
        version = release.versions[train]
        repo = name + "_" + artifact.replace("-", "_")
        jar = artifact + "-" + version + ".jar"
        http_file(
            name = repo,
            urls = ["/".join([release.repos[train], group.replace(".", "/"), artifact, version, jar])],
            downloaded_file_path = jar,
            sha256 = sha,
        )
        lines.append("java_import(name = %r, jars = [%r], deps = %r, tags = [%r])" % (
            artifact,
            "@" + repo + "//file",
            [":" + d for d in deps],
            "maven_coordinates=" + ga + ":" + version,
        ))
    _maven(name = name, build_file = "\n".join(lines))

def elide_distribution(name, version, edition, platforms, addons):
    """Resolve per-platform archives and declare lazy imports for an Elide SDK.

    Args:
        name: SDK repository name.
        version: Exact pinned release.
        edition: Either ce or ee.
        platforms: Requested Bazel platform keys.
        addons: Optional SDK overlays.

    Returns:
        Per-platform URL, hash and archive prefix maps for the SDK repository.
    """
    release = elide_release(version)
    urls, hashes, prefixes = {}, {}, {}
    for key, platform in _PLATFORMS.items():
        prefix = "graalvm-%s-%s-%s" % (edition, version, platform)
        archive = prefix + (".zip" if key == "windows-x64" else ".tar.gz")
        urls[key] = release.repos["main"] + "/dist/" + archive
        hashes[key] = release.archives[archive]
        prefixes[key] = prefix + ("/Contents/Home" if key == "macos-aarch64" else "")
    for key in platforms:
        if key not in urls and key not in ("all", "host"):
            fail("Elide %s has no SDK for %s" % (version, key))
    if addons and addons != ["llvm"]:
        fail("The supported Elide SDK add-on is llvm")
    _maven_imports(name + "_maven", release)
    return dict(url_per_platform = urls, sha256_per_platform = hashes, strip_prefix_per_platform = prefixes)

def install_elide_addons(ctx, platform):
    """Overlay the backend tools for hosts with a published LLVM add-on.

    Args:
        ctx: SDK repository context.
        platform: Selected Bazel platform key.
    """
    if not ctx.attr.elide_addons:
        return
    release = elide_release(ctx.attr.version)
    archive = "graalvm-llvm-backend-%s-%s.tar.gz" % (ctx.attr.version, _PLATFORMS[platform])
    if archive not in release.archives:
        fail("No Elide LLVM add-on for " + platform)
    ctx.download_and_extract(url = _BASE + ctx.attr.version + "/dist/" + archive, sha256 = release.archives[archive])

def elide_sanitizer_repository(name, sanitizer, version = ELIDE_VERSION):
    """Fetch the Linux AMD64 instrumented SVM archives and replacement Truffle jars.

    Args:
        name: Repository name.
        sanitizer: asan, msan or tsan.
        version: Exact Elide release.
    """
    release = elide_release(version)
    archive = "graalvm-natives-%s-linux-amd64-sanitizer-%s.tar.xz" % (version, sanitizer)
    if archive not in release.archives:
        fail("Unsupported Elide sanitizer: " + sanitizer)
    _sanitizer(name = name, url = release.repos["main"] + "/dist/" + archive, sha256 = release.archives[archive])

def _sanitizer_impl(ctx):
    ctx.download_and_extract(url = ctx.attr.url, sha256 = ctx.attr.sha256)
    ctx.file("BUILD.bazel", """
package(default_visibility = ["//visibility:public"])
filegroup(name = "archives", srcs = glob(["**/*.a"]))
filegroup(name = "headers", srcs = glob(["**/*.h"]))
filegroup(name = "jars", srcs = glob(["**/*.jar"]))
filegroup(name = "manifest", srcs = glob(["**/manifest.json"]))
""")

_sanitizer = repository_rule(implementation = _sanitizer_impl, attrs = {"url": attr.string(), "sha256": attr.string()})
