"""Analyze the published README example in a clean consumer module (issue #555)."""

import re
import shlex
import subprocess
import tempfile
from pathlib import Path


def main():
    readme = (Path(__file__).resolve().parents[2] / "README.md").read_text(encoding="utf-8")
    installation = readme.split("## Installation\n", 1)[1].split("### Upgrading", 1)[0]
    module, java, build = re.findall(r"```(?:starlark|java)\n(.*?)```", installation, re.DOTALL)
    (command,) = re.findall(r"`bazel run ([^`]+)`", installation)

    with tempfile.TemporaryDirectory() as directory:
        root = Path(directory)
        (root / "MODULE.bazel").write_text(module, encoding="utf-8")
        (root / "Main.java").write_text(java, encoding="utf-8")
        (root / "BUILD.bazel").write_text(build, encoding="utf-8")
        subprocess.run(
            [
                "bazel",
                "--batch",
                f"--output_base={root / 'output'}",
                "build",
                "--nobuild",
                "--incompatible_disallow_ctx_resolve_tools",
                *shlex.split(command),
            ],
            check=True,
            cwd=root,
        )


if __name__ == "__main__":
    main()
