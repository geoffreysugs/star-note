#!/usr/bin/env python3
"""Verify the Flutter Windows Release bundle for Star Note.

Checks that `build/windows/x64/runner/Release` contains the executable,
native DLLs (`flutter_windows.dll`, `sn_astro.dll`, `sqlite3.dll`),
AOT snapshot (`data/app.so`), ICU data (`data/icudtl.dat`), and every asset
and font declared in `pubspec.yaml`.

Optionally launches `star_note.exe` in an isolated temporary APPDATA directory
(`--smoke-test`) to confirm the release binary starts without crashing or
missing DLLs.
"""

from __future__ import annotations

import argparse
import os
import re
import subprocess
import sys
import tempfile
import time
from pathlib import Path

REQUIRED_TOP_LEVEL_FILES = (
    "star_note.exe",
    "flutter_windows.dll",
    "sn_astro.dll",
    "sqlite3.dll",
)

REQUIRED_DATA_FILES = (
    "data/app.so",
    "data/icudtl.dat",
    "data/flutter_assets/AssetManifest.bin",
    "data/flutter_assets/FontManifest.json",
)

FORBIDDEN_SUFFIXES = frozenset(
    {".pdb", ".pfx", ".p12", ".key", ".jks", ".keystore"}
)


def parse_pubspec_assets(repo_root: Path) -> tuple[list[str], list[str]]:
    """Return (asset_entries, font_asset_paths) declared in pubspec.yaml."""
    pubspec_path = repo_root / "pubspec.yaml"
    lines = pubspec_path.read_text(encoding="utf-8").splitlines()

    assets: list[str] = []
    fonts: list[str] = []
    in_flutter = False
    section: str | None = None

    for raw in lines:
        stripped = raw.strip()
        if not stripped or stripped.startswith("#"):
            continue

        indent = len(raw) - len(raw.lstrip(" "))
        if indent == 0:
            in_flutter = stripped == "flutter:"
            section = None
            continue

        if not in_flutter:
            continue

        if indent == 2:
            if stripped == "assets:":
                section = "assets"
            elif stripped == "fonts:":
                section = "fonts"
            else:
                section = None
            continue

        if section == "assets" and stripped.startswith("- "):
            entry = stripped[2:].strip().strip("'\"")
            if entry:
                assets.append(entry)
        elif section == "fonts":
            match = re.match(r"^-\s*asset:\s*(.+)$", stripped)
            if match:
                entry = match.group(1).strip().strip("'\"")
                if entry:
                    fonts.append(entry)

    return assets, fonts


def expected_asset_files(repo_root: Path) -> list[str]:
    """Expand pubspec.yaml asset and font entries into relative asset file paths."""
    asset_entries, font_entries = parse_pubspec_assets(repo_root)
    expected: set[str] = set()

    for entry in asset_entries:
        if entry.endswith("/"):
            source_dir = repo_root / entry
            if not source_dir.is_dir():
                expected.add(entry)
                continue
            for child in sorted(source_dir.iterdir()):
                if child.is_file():
                    rel = child.relative_to(repo_root).as_posix()
                    expected.add(rel)
        else:
            expected.add(entry)

    for font in font_entries:
        expected.add(font)

    return sorted(expected)


def verify_release_bundle(repo_root: Path, release_dir: Path) -> list[str]:
    """Return a list of verification error strings (empty if all checks pass)."""
    errors: list[str] = []

    if not release_dir.is_dir():
        return [f"Release directory does not exist: {release_dir}"]

    for rel in REQUIRED_TOP_LEVEL_FILES + REQUIRED_DATA_FILES:
        target = release_dir / rel
        if not target.is_file():
            errors.append(f"Missing required runtime file: {rel}")
        elif target.stat().st_size == 0:
            errors.append(f"Required runtime file is empty: {rel}")

    flutter_assets_dir = release_dir / "data" / "flutter_assets"
    for rel in expected_asset_files(repo_root):
        target = flutter_assets_dir / rel
        if not target.is_file():
            errors.append(f"Missing bundled asset: data/flutter_assets/{rel}")
        elif target.stat().st_size == 0:
            errors.append(f"Bundled asset is empty: data/flutter_assets/{rel}")

    # Guard against unexpected top-level files or directories that star_note.iss
    # would not package (only .exe, .dll, and data/ are expected at top level).
    for entry in sorted(release_dir.iterdir(), key=lambda p: p.name.lower()):
        if entry.is_dir():
            if entry.name.lower() != "data":
                errors.append(
                    f"Unexpected top-level directory in release bundle: "
                    f"{entry.name}/"
                )
        elif entry.is_file():
            suffix = entry.suffix.lower()
            if suffix not in {".exe", ".dll"} and suffix not in FORBIDDEN_SUFFIXES:
                errors.append(
                    f"Unexpected top-level file in release bundle: {entry.name}"
                )

    # Guard against accidentally shipping debug symbols or private keys.
    for path in release_dir.rglob("*"):
        if not path.is_file():
            continue
        suffix = path.suffix.lower()
        if suffix in FORBIDDEN_SUFFIXES:
            rel = path.relative_to(release_dir).as_posix()
            errors.append(f"Unexpected non-release file in bundle: {rel}")

    return errors


def smoke_test_executable(release_dir: Path, seconds: float = 4.0) -> list[str]:
    """Launch star_note.exe briefly with an isolated APPDATA to check startup."""
    exe = release_dir / "star_note.exe"
    if not exe.is_file():
        return [f"Cannot smoke-test missing executable: {exe}"]

    with tempfile.TemporaryDirectory(prefix="star_note_smoke_") as tmpdir:
        env = os.environ.copy()
        env["APPDATA"] = tmpdir
        env["LOCALAPPDATA"] = tmpdir

        proc = subprocess.Popen(
            [str(exe)],
            cwd=str(release_dir),
            env=env,
            stdout=subprocess.PIPE,
            stderr=subprocess.PIPE,
        )
        try:
            time.sleep(seconds)
            exit_code = proc.poll()
            if exit_code is not None:
                stdout, stderr = proc.communicate(timeout=5)
                msg = (
                    f"star_note.exe exited prematurely with code {exit_code}. "
                    f"stderr={stderr.decode('utf-8', errors='replace').strip()!r}"
                )
                return [msg]
        finally:
            if proc.poll() is None:
                proc.terminate()
                try:
                    proc.wait(timeout=5)
                except subprocess.TimeoutExpired:
                    proc.kill()
                    proc.wait(timeout=5)

    return []


def bundle_size_mb(release_dir: Path) -> tuple[int, float]:
    file_count = 0
    total_bytes = 0
    for path in release_dir.rglob("*"):
        if path.is_file():
            file_count += 1
            total_bytes += path.stat().st_size
    return file_count, total_bytes / (1024 * 1024)


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(
        description="Verify Star Note Windows release bundle."
    )
    parser.add_argument(
        "--repo-root",
        type=Path,
        default=Path(__file__).resolve().parents[2],
        help="Repository root directory.",
    )
    parser.add_argument(
        "--release-dir",
        type=Path,
        default=None,
        help="Path to build/windows/x64/runner/Release.",
    )
    parser.add_argument(
        "--smoke-test",
        action="store_true",
        help="Launch star_note.exe briefly in an isolated APPDATA to verify startup.",
    )
    parser.add_argument(
        "--smoke-seconds",
        type=float,
        default=4.0,
        help="Seconds to keep star_note.exe alive during --smoke-test.",
    )
    args = parser.parse_args(argv)

    repo_root = args.repo_root.resolve()
    release_dir = (
        args.release_dir.resolve()
        if args.release_dir is not None
        else repo_root / "build" / "windows" / "x64" / "runner" / "Release"
    )

    errors = verify_release_bundle(repo_root, release_dir)
    if not errors and args.smoke_test:
        errors.extend(
            smoke_test_executable(release_dir, seconds=args.smoke_seconds)
        )

    if errors:
        print("Windows release verification FAILED:")
        for err in errors:
            print(f"  - {err}")
        return 1

    file_count, size_mb = bundle_size_mb(release_dir)
    print(
        f"Windows release verification OK: {file_count} files, "
        f"{size_mb:.2f} MiB in {release_dir}"
    )
    if args.smoke_test:
        print(
            f"Smoke test OK: star_note.exe stayed healthy for "
            f"{args.smoke_seconds:.1f}s with isolated APPDATA."
        )
    return 0


if __name__ == "__main__":
    sys.exit(main())
