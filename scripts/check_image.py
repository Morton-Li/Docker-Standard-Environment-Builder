#!/usr/bin/env python3
"""Build and smoke-test one CI image on the selected platform."""

import argparse
import json
import subprocess
from pathlib import Path

from image_metadata import load_manifest


def main():
    root = Path(__file__).resolve().parents[1] / "images" / "ci"
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("image", choices=sorted(p.parent.name for p in root.glob("*/image.yaml")))
    parser.add_argument("platform", choices=["linux/amd64", "linux/arm64"])
    parser.add_argument("--skip-build", action="store_true", help="test an existing local check image")
    args = parser.parse_args()
    directory = root / args.image
    meta = load_manifest((directory / "image.yaml").read_text(encoding="utf-8"))
    arch = args.platform.split("/")[1]
    tag = f"ci-{args.image}:check-{arch}"
    if not args.skip_build:
        subprocess.run([
            "docker", "buildx", "build", "--platform", args.platform, "--load",
            "-t", tag, "-f", directory / "Dockerfile",
            "--build-arg", f'NODE_BASE_IMAGE={meta["base_image"]}',
            "--build-arg", meta["version_arg"], root,
        ], check=True)

    image = json.loads(subprocess.check_output(["docker", "image", "inspect", tag]))[0]
    config = image["Config"]
    if (image["Os"], image["Architecture"]) != ("linux", arch):
        raise SystemExit(f"{tag}: expected {args.platform}")
    if config["WorkingDir"] != "/workspace" or config["Cmd"] != ["bash"]:
        raise SystemExit(f"{tag}: expected WORKDIR /workspace and CMD [\"bash\"]")
    subprocess.run([
        "docker", "run", "--rm", "--platform", args.platform, "--network", "none",
        "-e", f'EXPECTED_NODE_MAJOR={meta["node"]}',
        "-e", f'EXPECTED_DEBIAN_MAJOR={meta["debian"]}',
        "-e", f'EXPECTED_RUNTIME_VERSION={meta[meta["runtime"]]}',
        "-v", f"{root}:/ci:ro", tag, "bash", "/ci/test.sh", args.image,
    ], check=True)


if __name__ == "__main__":
    main()
