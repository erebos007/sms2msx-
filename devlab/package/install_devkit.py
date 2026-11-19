#!/usr/bin/env python3
"""Install the pinned SMS2MSX DevLab bundle from GitHub multipart files."""
from __future__ import annotations
import argparse, hashlib, pathlib, subprocess, sys, tarfile, urllib.request

BUNDLE = "sms2msx-devlab-linux-x86_64-2026.11.19.tar.xz"
BUNDLE_SHA256 = "78712aba01e884202a22fe63e8b4ca75cdfdb0ceb433a3365be6472f6de65565"
BUNDLE_SIZE = 69616072
BASE_URL = "https://raw.githubusercontent.com/erebos007/sms2msx-/main/devlab/package/"
PARTS = [
    "sms2msx-devlab-linux-x86_64-2026.11.19_MULTIPART.tar.xz.001",
    "sms2msx-devlab-linux-x86_64-2026.11.19_MULTIPART.tar.xz.002",
    "sms2msx-devlab-linux-x86_64-2026.11.19_MULTIPART.tar.xz.003",
]

def digest(path):
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for block in iter(lambda: f.read(1024 * 1024), b""):
            h.update(block)
    return h.hexdigest()

def download_multipart(destination):
    temporary = destination.with_suffix(destination.suffix + ".parts")
    temporary.mkdir(parents=True, exist_ok=True)
    try:
        with open(destination, "wb") as out:
            for name in PARTS:
                url = BASE_URL + name
                print("Downloading", name)
                with urllib.request.urlopen(url, timeout=60) as response:
                    while True:
                        block = response.read(1024 * 1024)
                        if not block:
                            break
                        out.write(block)
        if destination.stat().st_size != BUNDLE_SIZE:
            raise RuntimeError(f"size mismatch: {destination.stat().st_size} != {BUNDLE_SIZE}")
        if digest(destination) != BUNDLE_SHA256:
            raise RuntimeError("reconstructed archive SHA-256 mismatch")
    except Exception:
        destination.unlink(missing_ok=True)
        raise
    finally:
        import shutil
        shutil.rmtree(temporary, ignore_errors=True)

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--workspace", default=".")
    ap.add_argument("--bundle", help="use a locally supplied joined archive")
    ap.add_argument("--force", action="store_true")
    a = ap.parse_args()
    root = pathlib.Path(a.workspace).resolve()
    bundle = pathlib.Path(a.bundle).resolve() if a.bundle else root / BUNDLE
    if not bundle.exists():
        print("Reconstructing DevLab archive from GitHub multipart files...")
        try:
            bundle.parent.mkdir(parents=True, exist_ok=True)
            download_multipart(bundle)
        except Exception as e:
            raise SystemExit(
                f"GitHub multipart retrieval failed ({e}). Ask the project owner for "
                + ", ".join(PARTS) + " or a joined " + BUNDLE + "."
            )
    actual = digest(bundle)
    if bundle.stat().st_size != BUNDLE_SIZE or actual != BUNDLE_SHA256:
        raise SystemExit(f"Bundle integrity failure: size={bundle.stat().st_size}, sha256={actual}")
    stage = root / ".tools" / "devlab-package"
    stage.mkdir(parents=True, exist_ok=True)
    with tarfile.open(bundle, "r:xz") as tf:
        base = stage.resolve()
        for member in tf.getmembers():
            target = (base / member.name).resolve()
            if target != base and base not in target.parents:
                raise SystemExit(f"Unsafe archive member: {member.name}")
        tf.extractall(base)
    script = stage / "installer" / "install_devkit.py"
    subprocess.run([sys.executable, str(script), "--workspace", str(root)]
                   + (["--force"] if a.force else []), check=True)

if __name__ == "__main__":
    main()
