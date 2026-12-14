#!/usr/bin/env python3
"""Unit tests for tool/packaging/verify_windows_release.py."""

from __future__ import annotations

import tempfile
import unittest
from pathlib import Path

from verify_windows_release import (
    REQUIRED_DATA_FILES,
    REQUIRED_TOP_LEVEL_FILES,
    expected_asset_files,
    parse_pubspec_assets,
    verify_release_bundle,
)


def _write_non_empty(path: Path, data: bytes = b"ok") -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(data)


class VerifyWindowsReleaseTest(unittest.TestCase):
    def _make_fake_repo_and_release(
        self, root: Path
    ) -> tuple[Path, Path]:
        repo = root / "repo"
        release = root / "release"
        repo.mkdir()
        release.mkdir()

        (repo / "pubspec.yaml").write_text(
            "\n".join(
                [
                    "name: star_note",
                    "version: 1.0.0+1",
                    "flutter:",
                    "  assets:",
                    "    - assets/data/catalog.sqlite",
                    "    - assets/content/tutorials/",
                    "  fonts:",
                    "    - family: IBM Plex Sans",
                    "      fonts:",
                    "        - asset: assets/fonts/IBMPlexSans-Regular.ttf",
                    "          weight: 400",
                ]
            ),
            encoding="utf-8",
        )

        # Source assets in repo
        _write_non_empty(repo / "assets/data/catalog.sqlite", b"sqlite")
        _write_non_empty(repo / "assets/content/tutorials/index.json", b"{}")
        _write_non_empty(repo / "assets/fonts/IBMPlexSans-Regular.ttf", b"ttf")

        # Complete release bundle
        for rel in REQUIRED_TOP_LEVEL_FILES + REQUIRED_DATA_FILES:
            _write_non_empty(release / rel)
        for rel in expected_asset_files(repo):
            _write_non_empty(release / "data/flutter_assets" / rel)

        return repo, release

    def test_valid_bundle_passes(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            repo, release = self._make_fake_repo_and_release(Path(tmp))
            errors = verify_release_bundle(repo, release)
            self.assertEqual(errors, [])

    def test_missing_sn_astro_dll_fails(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            repo, release = self._make_fake_repo_and_release(Path(tmp))
            (release / "sn_astro.dll").unlink()
            errors = verify_release_bundle(repo, release)
            self.assertTrue(
                any("sn_astro.dll" in e for e in errors),
                f"Expected sn_astro.dll error, got {errors}",
            )

    def test_missing_asset_fails(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            repo, release = self._make_fake_repo_and_release(Path(tmp))
            (
                release / "data/flutter_assets/assets/data/catalog.sqlite"
            ).unlink()
            errors = verify_release_bundle(repo, release)
            self.assertTrue(
                any("catalog.sqlite" in e for e in errors),
                f"Expected catalog.sqlite error, got {errors}",
            )

    def test_empty_file_fails(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            repo, release = self._make_fake_repo_and_release(Path(tmp))
            (release / "data/app.so").write_bytes(b"")
            errors = verify_release_bundle(repo, release)
            self.assertTrue(
                any("data/app.so" in e and "empty" in e for e in errors),
                f"Expected empty data/app.so error, got {errors}",
            )

    def test_stray_pdb_or_pfx_fails(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            repo, release = self._make_fake_repo_and_release(Path(tmp))
            _write_non_empty(release / "star_note.pdb")
            _write_non_empty(release / "cert.pfx")
            errors = verify_release_bundle(repo, release)
            self.assertTrue(any("star_note.pdb" in e for e in errors))
            self.assertTrue(any("cert.pfx" in e for e in errors))

    def test_extra_plugin_dll_passes(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            repo, release = self._make_fake_repo_and_release(Path(tmp))
            _write_non_empty(release / "foo_plugin.dll")
            errors = verify_release_bundle(repo, release)
            self.assertEqual(errors, [])

    def test_unexpected_top_level_file_or_dir_fails(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            repo, release = self._make_fake_repo_and_release(Path(tmp))
            _write_non_empty(release / "extra.bin")
            _write_non_empty(release / "extra_dir" / "nested.txt")
            errors = verify_release_bundle(repo, release)
            self.assertTrue(
                any("extra.bin" in e for e in errors),
                f"Expected extra.bin error, got {errors}",
            )
            self.assertTrue(
                any("extra_dir" in e for e in errors),
                f"Expected extra_dir error, got {errors}",
            )

    def test_parses_real_pubspec(self) -> None:
        repo_root = Path(__file__).resolve().parents[2]
        assets, fonts = parse_pubspec_assets(repo_root)
        self.assertIn("assets/data/catalog.sqlite", assets)
        self.assertIn("assets/data/skyglow.bin", assets)
        self.assertIn("assets/data/target_notes.json", assets)
        self.assertIn("assets/geo/timezones.bin", assets)
        self.assertIn("assets/fonts/IBMPlexSans-Regular.ttf", fonts)
        expanded = expected_asset_files(repo_root)
        self.assertIn("assets/content/tutorials/index.json", expanded)
        self.assertIn(
            "assets/content/tutorials/solar-safety/zh_TW.md", expanded
        )


if __name__ == "__main__":
    unittest.main()
