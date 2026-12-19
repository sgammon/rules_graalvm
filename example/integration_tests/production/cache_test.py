"""Exercise downstream action reuse with two Bazel servers and an isolated fixture."""

import hashlib
import json
import os
import shutil
import subprocess
import sys
import tempfile
import time
from pathlib import Path

FIXTURE = Path(__file__).resolve().parent
ROOT = FIXTURE.parents[2]
BAZEL = os.environ.get("RULES_GRAALVM_BAZEL_COMMAND", str(ROOT / "tools/banda"))


def records(path):
    decoder = json.JSONDecoder()
    text = path.read_text()
    while text.strip():
        record, end = decoder.raw_decode(text.lstrip())
        yield record
        text = text.lstrip()[end:]


def input_bytes(files):
    return sum(int(i.get("digest", {}).get("sizeBytes", 0)) for i in files)


def check_inputs(actions):
    """Measure declared files, including the launcher, from actual compiler spawns."""
    for target, action in sorted(actions.items()):
        inputs = action["inputs"]
        sdk = [i for i in inputs if "+graalvm/" in i["path"]]
        paths = [i["path"].split("+graalvm/", 1)[1] for i in sdk]
        assert sdk, target
        assert not any("sysroot_launcher.runfiles/" in i["path"] for i in inputs)
        if (
            "--extra_execution_platforms=//:shared_sdk_host" in sys.argv
            or "sdk-launcher" in paths
        ):
            assert paths == ["sdk-launcher"], (target, paths)
        else:
            assert "lib/modules" in paths
            assert "lib/svm/builder/svm.jar" in paths
            assert "lib/ct.sym" not in paths
            assert not any(p.startswith("jmods/") for p in paths)

        print(
            f"{target}: SDK files = {len(sdk)} ({input_bytes(sdk):,} bytes), "
            f"{len(inputs)} total inputs ({input_bytes(inputs):,} bytes)",
            flush=True,
        )


def check(tmp):
    project = tmp / "consumer"
    project.mkdir()
    for src in FIXTURE.iterdir():
        if src.is_file() and src.suffix in (
            ".java",
            ".txt",
            ".bazel",
            ".lock",
            ".json",
        ):
            shutil.copy(src, project)
    module = project / "MODULE.bazel"
    module.write_text(module.read_text().replace('"../../.."', json.dumps(str(ROOT))))
    servers = set()
    remote = any(
        arg.startswith(("--remote_cache=", "--remote_executor=")) for arg in sys.argv
    )
    executor = any(arg.startswith("--remote_executor=") for arg in sys.argv)
    cache = [] if remote else ["--disk_cache=" + str(tmp / "disk")]
    if executor:
        cache += ["--strategy=NativeImage=remote", "--strategy=NativeImageLayer=remote"]

    def run(base, command, *args):
        servers.add(base)
        subprocess.run(
            [BAZEL, "--output_base=" + str(tmp / base), command, *args],
            cwd=project,
            check=True,
        )

    def build(base, label, version, *flags):
        log = tmp / (label + ".json")
        start = time.perf_counter()
        run(
            base,
            "build",
            *cache,
            "--execution_log_json_file=" + str(log),
            "--java_runtime_version=graalvm_25",
            "--output_groups=+build_output_json",
            *sys.argv[1:],
            *flags,
            "//:plain",
            "//:layered",
        )
        elapsed = time.perf_counter() - start
        actions = {
            a["targetLabel"]: a
            for a in records(log)
            if a["mnemonic"] in ("NativeImage", "NativeImageLayer")
        }
        runners = {key: a["runner"] for key, a in actions.items()}
        print(f"{label}: {elapsed:.2f}s {runners}", flush=True)
        for target in ("plain", "layered"):
            binary = project / "bazel-bin" / (target + "-bin")
            assert (
                subprocess.check_output([binary], text=True).strip()
                == "production " + version
            )
        stats = json.loads((project / "bazel-bin/plain.build.json").read_text())
        assert stats["image_details"]["total_bytes"] > 0
        return actions

    try:
        cold = build("first", "cold", "v1")
        assert set(cold) == {"//:plain", "//:layered", "//:libbase"}
        check_inputs(cold)
        if executor:
            assert any(
                a["runner"] == "remote" and not a["cacheHit"] for a in cold.values()
            ), "Use a fresh remote cache namespace to exercise actual remote execution"
        inputs = [i["path"] for i in cold["//:plain"]["inputs"]]
        assert not any(
            p.endswith(("+graalvm/lib/src.zip", "config.txt")) for p in inputs
        )
        assert any(p.endswith("libhosted.jar") for p in inputs)
        if os.getenv("COMPARE_BINARIES"):
            binary = project / "bazel-bin/plain-bin"
            before = hashlib.sha256(binary.read_bytes()).hexdigest()
            run(
                "uncached",
                "build",
                *sys.argv[1:],
                "--java_runtime_version=graalvm_25",
                "--disk_cache=",
                "--noremote_accept_cached",
                "--noremote_upload_local_results",
                "//:plain",
            )
            after = hashlib.sha256(binary.read_bytes()).hexdigest()
            print("Independent SHA-256 values", before, after, flush=True)
            if os.getenv("COMPARE_BINARIES") == "strict":
                assert before == after, "Independent native binaries differ"
        warm = build("second", "warm", "v1")
        assert set(warm) == set(cold) and all(a["cacheHit"] for a in warm.values())
        spec = project / "BUILD.bazel"
        source = project / "config.txt"
        original = source.read_text()
        source.write_text("changed")
        assert not build("second", "runtime", "v1")
        config = project / "bazel-bin/plain-bin.runfiles/_main/config.txt"
        assert config.read_text() == "changed"
        if os.getenv("BENCHMARK") == "1":
            # Repeat the same file edit with the traditional data attribute.
            # Keep the extra native compilations out of the default CI run.
            rules = spec.read_text()
            spec.write_text(rules.replace("runtime_data =", "data ="))
            source.write_text(original)
            build("second", "data baseline", "v1")
            source.write_text("changed")
            rebuilt = build("second", "data edit", "v1")
            assert set(rebuilt) == {"//:plain"} and not rebuilt["//:plain"]["cacheHit"]
            spec.write_text(rules)
            build("second", "restore runtime_data", "v1")
        main = project / "Main.java"
        main.write_text(main.read_text().replace(" v1", " v2"))
        edited = build("second", "application", "v2")
        assert set(edited) == {"//:plain", "//:layered"}
        assert not any(a["cacheHit"] for a in edited.values())
        spec.write_text(spec.read_text().replace("-Xmx128m", "-Xmx160m"))
        changed = build("second", "flags", "v2")
        assert set(changed) == {"//:plain"} and not changed["//:plain"]["cacheHit"]

        # Check both images without compiling a second pair of debug builds.
        def aquery(*flags):
            return subprocess.check_output(
                [
                    BAZEL,
                    "--output_base=" + str(tmp / "second"),
                    "aquery",
                    "--java_runtime_version=graalvm_25",
                    *sys.argv[1:],
                    *flags,
                    'mnemonic("NativeImage.*", deps(//:layered))',
                ],
                cwd=project,
                text=True,
            )

        debug = aquery("--compilation_mode=dbg", "--output=text")
        assert debug.count("+graalvm/lib/src.zip") == 2
        assert "+graalvm/sdk-launcher" not in debug
        query = aquery(
            "--@rules_graalvm//graalvm/nativeimage:target_abi=glibc-test",
            "--output=jsonproto",
        )
        abi_actions = [
            a
            for a in json.loads(query)["actions"]
            if a["mnemonic"] in ("NativeImage", "NativeImageLayer")
        ]
        assert len(abi_actions) == 2
        for action in abi_actions:
            assert {"key": "RULES_GRAALVM_TARGET_ABI", "value": "glibc-test"} in action[
                "environmentVariables"
            ]
    finally:
        for base in sorted(servers):
            run(base, "shutdown")


if __name__ == "__main__":
    if not __debug__:
        sys.exit("Cache checks require Python assertions")
    with tempfile.TemporaryDirectory() as directory:
        check(Path(directory))
