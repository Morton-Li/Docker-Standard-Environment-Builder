import subprocess
import tempfile
import unittest
from contextlib import chdir
from pathlib import Path

from image_metadata import load_manifest, release_required


CI = Path(__file__).resolve().parents[1] / "images" / "ci"


class ImageMetadataTests(unittest.TestCase):
    def test_tags_and_build_arguments(self):
        for name, tag, argument in (
            ("php-node", "php8.5-node24-trixie", "PHP_VERSION=8.5"),
            ("python-node", "python3.13-node24-trixie", "PYTHON_VERSION=3.13"),
        ):
            with self.subTest(image=name):
                meta = load_manifest((CI / name / "image.yaml").read_text())
                self.assertEqual(meta["repository"], f"mortonli/ci-{name}")
                self.assertEqual(meta["debian"], "13")
                self.assertEqual(meta["base_image"], "node:24-trixie")
                self.assertEqual(meta["tag"], tag)
                self.assertEqual(meta["version_arg"], argument)

    def test_dockerfile_defaults_match_manifests(self):
        for manifest in CI.glob("*/image.yaml"):
            with self.subTest(image=manifest.parent.name):
                meta = load_manifest(manifest.read_text())
                lines = (manifest.parent / "Dockerfile").read_text().splitlines()
                self.assertIn(f'ARG NODE_BASE_IMAGE={meta["base_image"]}', lines)
                self.assertIn(f'ARG {meta["version_arg"]}', lines)
                self.assertEqual(manifest.parent.name, f'{meta["runtime"]}-node')

    def test_reject_invalid_metadata(self):
        source = (CI / "python-node" / "image.yaml").read_text()
        for invalid in (
            source + "\nphp: 8.5", source + "\nnode: 24", source + "\nextra: true",
            source.replace("python: 3.13", ""), source.replace("python: 3.13", "python: 3"),
            source.replace("24-trixie", "24-slim"), source.replace("true", "yes"),
            source.replace("debian: 13", "debian: 14"),
        ):
            with self.subTest(source=invalid), self.assertRaises(ValueError):
                load_manifest(invalid)

    def test_release_scope(self):
        def git(*args):
            subprocess.run(["git", "-c", "user.name=CI", "-c", "user.email=ci@example.org",
                            "-c", "commit.gpgsign=false", *args], check=True)

        with tempfile.TemporaryDirectory(dir=CI.parents[1]) as tmp, chdir(tmp):
            git("init", "-q")
            git("commit", "-qm", "base", "--allow-empty")
            for changed, php, python in (
                ("php-node/Dockerfile", True, False),
                ("python-node/image.yaml", False, True),
                ("common/install.sh", True, True),
                ("common/pnpm-version", True, True),
                ("python-node/README.md", False, False),
                ("php-node/test.sh", False, False),
                ("test.sh", False, False),
                (".github/workflows/ci-image.yml", False, False),
            ):
                with self.subTest(changed=changed):
                    file = Path(changed)
                    file.parent.mkdir(parents=True, exist_ok=True)
                    file.touch()
                    git("add", changed)
                    git("commit", "-qm", changed)
                    self.assertEqual(release_required("HEAD^", "php-node/image.yaml"), php)
                    self.assertEqual(release_required("HEAD^", "python-node/image.yaml"), python)
