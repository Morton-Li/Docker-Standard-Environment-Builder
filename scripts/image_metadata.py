#!/usr/bin/env python3
"""Validate image.yaml and derive a rolling compatibility tag."""

import argparse
import json
import re
import subprocess
import sys
from pathlib import Path

FIELDS = {"repository", "base_image", "debian", "php", "node", "stable_default"}
LINE = re.compile(r"([a-z_]+):[ \t]+([A-Za-z0-9./:_-]+)")


def load_manifest(source):
    values = {}
    for number, raw in enumerate(source.splitlines(), 1):
        line = raw.strip()
        if not line or line.startswith("#"):
            continue
        match = LINE.fullmatch(line)
        if not match:
            raise ValueError(f"image.yaml:{number}: expected a flat, unquoted key: value entry")
        key, value = match.groups()
        if key in values:
            raise ValueError(f"image.yaml:{number}: duplicate field {key}")
        values[key] = value

    if set(values) != FIELDS:
        raise ValueError(f"image.yaml fields must be exactly: {', '.join(sorted(FIELDS))}")
    if not re.fullmatch(r"[a-z0-9][a-z0-9._-]*/[a-z0-9][a-z0-9._-]*", values["repository"]):
        raise ValueError("repository must be a Docker Hub namespace/image name")
    if not re.fullmatch(r"[0-9]+\.[0-9]+", values["php"]):
        raise ValueError("php must be a major.minor version")
    if not re.fullmatch(r"[0-9]+", values["node"]):
        raise ValueError("node must be a major version")
    debian_names = {"12": "bookworm", "13": "trixie"}
    if values["debian"] not in debian_names:
        raise ValueError("debian must be a supported major version")
    expected_base = f'node:{values["node"]}-{debian_names[values["debian"]]}'
    if values["base_image"] != expected_base:
        raise ValueError(f"base_image must be {expected_base}")
    if values["stable_default"] not in {"true", "false"}:
        raise ValueError("stable_default must be true or false")

    values["tag"] = f'php{values["php"]}-node{values["node"]}-{debian_names[values["debian"]]}'
    return values


def release_required(ref, path):
    check = subprocess.run(["git", "cat-file", "-e", f"{ref}^{{commit}}"], capture_output=True)
    if check.returncode:
        raise ValueError(f"previous ref is not a local commit: {ref}")
    result = subprocess.run(
        ["git", "diff", "--quiet", ref, "HEAD", "--", path, str(Path(path).parent / "Dockerfile")]
    )
    if result.returncode not in (0, 1):
        raise ValueError("could not compare image source with the previous commit")
    return result.returncode == 1


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("manifest", type=Path)
    parser.add_argument("--previous-ref")
    parser.add_argument("--force-release", action="store_true")
    parser.add_argument("--github-output", type=Path)
    args = parser.parse_args()
    current = load_manifest(args.manifest.read_text(encoding="utf-8"))
    release = args.force_release or (
        release_required(args.previous_ref, str(args.manifest)) if args.previous_ref else False
    )
    current["release"] = "true" if release else "false"
    if args.github_output:
        with args.github_output.open("a", encoding="utf-8") as output:
            for key, value in current.items():
                print(f"{key}={value}", file=output)
    print(json.dumps(current, sort_keys=True))


if __name__ == "__main__":
    try:
        main()
    except (OSError, ValueError) as error:
        print(f"image metadata error: {error}", file=sys.stderr)
        sys.exit(1)
