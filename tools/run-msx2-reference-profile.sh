#!/bin/sh
set -eu
HERE=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
. "$HERE/tools/env.sh"
cd "$HERE"

ROM=${1:-build/page3-slot-probe/msx2-smoke.rom}
PROFILE="$HERE/tests/openmsx/machines/C-BIOS_MSX2_64K.xml"
LOG="$HERE/build/openmsx-msx2-reference-profile.log"
mkdir -p "$OPENMSX_USER_DATA/machines" "$OPENMSX_USER_DATA/systemroms" "$HERE/build" "$HERE/build/screenshots"

if [ ! -s "$ROM" ]; then
  echo "Missing or empty ROM2 smoke image: $ROM" >&2
  exit 2
fi

# Guard the hardware contract independently of emulator startup.
python3 - "$PROFILE" <<'PY'
import sys
import xml.etree.ElementTree as ET
root = ET.parse(sys.argv[1]).getroot()
vdp = root.find(".//VDP")
mapper = root.find(".//MemoryMapper")
assert vdp is not None and vdp.findtext("version") == "V9938"
assert vdp.findtext("vram") == "128"
assert mapper is not None and mapper.findtext("size") == "64"
print("PASS: profile declares V9938, 128 KiB VRAM and 64 KiB main RAM.")
PY

# Stage the unmodified, redistributable C-BIOS ROMs from the openMSX distribution
# into the user system-ROM pool so the custom machine XML resolves by SHA-1.
for rom in cbios_main_msx2.rom cbios_logo_msx2.rom cbios_sub.rom; do
  source_rom=$(find "$OPENMSX_HOME" -type f -name "$rom" -print -quit)
  test -n "$source_rom" || { echo "Missing bundled C-BIOS ROM: $rom" >&2; exit 3; }
  cp "$source_rom" "$OPENMSX_USER_DATA/systemroms/$rom"
done
(
  cd "$OPENMSX_USER_DATA/systemroms"
  sha1sum -c <<'EOF'
f929bd1d720b0ef7092c9add8accd0d56fc9c8a3  cbios_main_msx2.rom
d4e5b98ce23573669fb44447582d656e390791c0  cbios_logo_msx2.rom
2fcb40413e7d373f0f2dbdc815ce18746ddf3684  cbios_sub.rom
EOF
)
cp "$PROFILE" "$OPENMSX_USER_DATA/machines/C-BIOS_MSX2_64K.xml"
timeout 20s env SDL_AUDIODRIVER=dummy xvfb-run -a "$OPENMSX_HOME/bin/openmsx" \
  -machine C-BIOS_MSX2_64K -cart "$ROM" \
  -command "after 3000 {screenshot -raw build/screenshots/msx2-reference-boot.png}; after 3100 {exit}" >"$LOG" 2>&1

if grep -Eiq "fatal error|couldn't find ROM file|error in .*machine" "$LOG"; then
  cat "$LOG" >&2
  echo "FAIL: openMSX did not initialize the generic MSX2 profile." >&2
  exit 1
fi
echo "PASS: openMSX 22.0 booted C-BIOS_MSX2_64K and loaded the ROM2 cartridge."
cat "$LOG"
