#!/usr/bin/env python3
"""Stage a registered SMS ROM for Gearsystem CI without publishing ROM bytes."""

from __future__ import annotations

import argparse
import hashlib
import json
import os
import shutil
import subprocess
import tempfile
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
MANIFEST = ROOT / "tests" / "gearsystem" / "rom_manifest.json"


def sha256(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as stream:
        for chunk in iter(lambda: stream.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--game-id", required=True)
    parser.add_argument("--output", required=True, type=Path)
    parser.add_argument("--metadata", required=True, type=Path)
    args = parser.parse_args()

    registry = json.loads(MANIFEST.read_text(encoding="utf-8"))
    try:
        entry = registry["games"][args.game_id]
    except KeyError as exc:
        raise SystemExit(f"Unknown game_id {args.game_id!r}; registered IDs: {', '.join(registry['games'])}") from exc

    output = args.output.resolve()
    metadata_path = args.metadata.resolve()
    output.parent.mkdir(parents=True, exist_ok=True)
    metadata_path.parent.mkdir(parents=True, exist_ok=True)

    if entry["kind"] == "synthetic_fixture":
        result = subprocess.run(
            [os.environ.get("PYTHON", "python3"), str(ROOT / entry["generator"]), str(output)],
            check=True, capture_output=True, text=True,
        )
        generated = json.loads(result.stdout)
        metadata = {
            "game_id": args.game_id,
            "kind": entry["kind"],
            "title": entry["description"],
            "source": "generated in CI from versioned original fixture code",
            "size_bytes": output.stat().st_size,
            "sha256": sha256(output),
            "sha256_verified": True,
        }
        if metadata["size_bytes"] != entry["expected_size_bytes"]:
            raise RuntimeError(f"Synthetic fixture size mismatch: {metadata['size_bytes']}")
        if metadata["sha256"] != generated["sha256"]:
            raise RuntimeError("Synthetic fixture generator SHA-256 disagrees with staged file")
    elif entry["kind"] == "github_release_asset":
        if entry.get("status") == "asset_pending":
            raise SystemExit(
                f"{args.game_id}: private Release asset {entry['asset_name']!r} "
                f"has not yet been published to release {entry['release_tag']!r}."
            )
        if not os.environ.get("GH_TOKEN"):
            raise SystemExit("GH_TOKEN is required to download private GitHub Release assets.")
        with tempfile.TemporaryDirectory(prefix="sms2msx-rom-") as temp:
            temp_dir = Path(temp)
            subprocess.run([
                "gh", "release", "download", entry["release_tag"],
                "--repo", os.environ["GITHUB_REPOSITORY"],
                "--pattern", entry["asset_name"],
                "--dir", str(temp_dir),
            ], check=True)
            downloaded = temp_dir / entry["asset_name"]
            if not downloaded.is_file():
                raise RuntimeError(f"Release download did not produce {entry['asset_name']}")
            actual_size = downloaded.stat().st_size
            actual_hash = sha256(downloaded)
            if actual_size != entry["size_bytes"]:
                raise RuntimeError(f"ROM size mismatch: expected {entry['size_bytes']}, got {actual_size}")
            if actual_hash.lower() != entry["sha256"].lower():
                raise RuntimeError(f"ROM SHA-256 mismatch: expected {entry['sha256']}, got {actual_hash}")
            shutil.copyfile(downloaded, output)
        metadata = {
            "game_id": args.game_id,
            "kind": entry["kind"],
            "title": entry["title"],
            "variant": entry["variant"],
            "source": "private GitHub Release asset",
            "release_tag": entry["release_tag"],
            "asset_name": entry["asset_name"],
            "size_bytes": output.stat().st_size,
            "sha256": sha256(output),
            "sha256_verified": True,
            "scenario_profile": entry.get("scenario_profile"),
            "scenario_profiles": entry.get("scenario_profiles", []),
        }
    else:
        raise SystemExit(f"Unsupported ROM registry kind: {entry['kind']!r}")

    metadata_path.write_text(json.dumps(metadata, indent=2) + "\n", encoding="utf-8")
    print(json.dumps({"rom_path": str(output), "metadata_path": str(metadata_path), **metadata}, indent=2))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
