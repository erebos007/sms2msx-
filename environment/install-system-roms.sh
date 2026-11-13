#!/bin/sh
set -eu
HERE=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
. "$HERE/tools/env.sh"
ARCHIVE="${MSX_ROM_ARCHIVE:-$HERE/environment/cache/MSX_System_Roms_and_Bios.zip}"
EXPECTED_ARCHIVE_SHA256="7460bcce12a97de4edb1ae239eaec07ad871ac61c0c59293e7650061ef00637b"
if [ ! -f "$ARCHIVE" ]; then
  echo "Missing user-supplied MSX ROM archive: $ARCHIVE" >&2
  echo "Set MSX_ROM_ARCHIVE to the existing archive. The installer does not download BIOS ROMs." >&2
  exit 2
fi
ACTUAL=$(sha256sum "$ARCHIVE" | awk '{print $1}')
[ "$ACTUAL" = "$EXPECTED_ARCHIVE_SHA256" ] || { echo "MSX ROM archive checksum mismatch: $ACTUAL" >&2; exit 3; }
DEST="$OPENMSX_USER_DATA/systemroms"
mkdir -p "$DEST"
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT HUP INT TERM
python3 - "$ARCHIVE" "$TMP" <<'PY'
import pathlib, sys, zipfile
archive, dest = sys.argv[1:]
wanted = {
    "Philips/nms8250_basic-bios2.rom": "nms8250_basic-bios2.rom",
    "Philips/nms8250_msx2sub.rom": "nms8250_msx2sub.rom",
    "Philips/nms8250_disk.rom": "nms8250_disk.rom",
    "Sony/hb-f1_basic-bios2.rom": "hb-f1_basic-bios2.rom",
    "Sony/hb-f1_firmware1.rom": "hb-f1_firmware1.rom",
    "Sony/hb-f1_firmware2.rom": "hb-f1_firmware2.rom",
    "Sony/hb-f1_firmware3.rom": "hb-f1_firmware3.rom",
    "Sony/hb-f1_msx2sub.rom": "hb-f1_msx2sub.rom",
}
with zipfile.ZipFile(archive) as z:
    bad = z.testzip()
    if bad:
        raise SystemExit(f"ZIP CRC failure: {bad}")
    names = set(z.namelist())
    missing = sorted(set(wanted) - names)
    if missing:
        raise SystemExit("Required ROM entries missing: " + ", ".join(missing))
    for source, target in wanted.items():
        pathlib.Path(dest, target).write_bytes(z.read(source))
PY
cat > "$DEST/SMS2MSX-ROM-SHA256.txt" <<'EOF'
4bc4ae85ca5f28246cd3e7b7e017d298ddd375603657f84ef2c7954bc2d9b919  nms8250_basic-bios2.rom
6c6f421a10c428d960b7ecc990f99af1c638147f747bddca7b0bf0e2ab738300  nms8250_msx2sub.rom
26cf5bbdde918cafb4605267dc415528424ed5b5dcd028076bf72157ed5c37cb  nms8250_disk.rom
0c672d86ead61a97f49a583b88b7c1905da120645cd44f0c9f2baf4f4631e0b1  hb-f1_basic-bios2.rom
0f3bd4060cb49f5090ecffbbeceb3578098d786a99e3a269a3201c06e672e4b6  hb-f1_firmware1.rom
0fe81475371760201f9c01ad5e492885e9c47a85cfb6341b498b0d18dc61446e  hb-f1_firmware2.rom
11118c2ede9093d0e7d0e5f7431f095d16ad8076bc4c0cedc738b70bed37b119  hb-f1_firmware3.rom
e0fa9dc73ea196028b6137dd4a0faf0aea994ee650dd71a7c61c9618ba760b38  hb-f1_msx2sub.rom
EOF
(cd "$DEST" && sha256sum -c SMS2MSX-ROM-SHA256.txt)
echo "Philips NMS 8250 and Sony HB-F1 ROMs installed and SHA-256 verified in $DEST"
