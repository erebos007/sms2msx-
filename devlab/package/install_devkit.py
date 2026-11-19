#!/usr/bin/env python3
"""Install the pinned SMS2MSX DevLab bundle. See devlab/PACKAGE.md."""
from __future__ import annotations
import argparse, hashlib, os, pathlib, subprocess, sys, tarfile

BUNDLE = "sms2msx-devlab-linux-x86_64-2026.11.19.tar.xz"
BUNDLE_SHA256 = "217a6d9987a69cd1ff1b81ed17636a856e386c73c9179dea0fd9b8867f3dc3a4"
URL = "https://github.com/erebos007/sms2msx-/raw/refs/heads/main/devlab/package/" + BUNDLE

def digest(path):
    h=hashlib.sha256()
    with open(path,"rb") as f:
        for block in iter(lambda:f.read(1024*1024),b""): h.update(block)
    return h.hexdigest()

def main():
    ap=argparse.ArgumentParser()
    ap.add_argument("--workspace",default=".")
    ap.add_argument("--bundle",help="use a locally supplied bundle instead of downloading")
    ap.add_argument("--force",action="store_true")
    a=ap.parse_args()
    root=pathlib.Path(a.workspace).resolve()
    bundle=pathlib.Path(a.bundle).resolve() if a.bundle else root/BUNDLE
    if not bundle.exists():
        import urllib.request
        bundle.parent.mkdir(parents=True,exist_ok=True)
        print("Downloading pinned DevLab bundle from GitHub...")
        try: urllib.request.urlretrieve(URL,bundle)
        except Exception as e:
            bundle.unlink(missing_ok=True)
            raise SystemExit(f"GitHub download failed ({e}). Ask the project owner to provide {BUNDLE}.")
    actual=digest(bundle)
    if actual != BUNDLE_SHA256: raise SystemExit(f"Bundle SHA-256 mismatch: {actual}")
    stage=root/".tools"/"devlab-package"
    stage.mkdir(parents=True,exist_ok=True)
    with tarfile.open(bundle,"r:xz") as tf:
        base=stage.resolve()
        for m in tf.getmembers():
            target=(base/m.name).resolve()
            if target != base and base not in target.parents: raise SystemExit(f"Unsafe archive member: {m.name}")
        tf.extractall(base)
    script=stage/"installer"/"install_devkit.py"
    subprocess.run([sys.executable,str(script),"--workspace",str(root)]+(["--force"] if a.force else []),check=True)
if __name__=="__main__": main()
