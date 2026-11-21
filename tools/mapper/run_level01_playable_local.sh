#!/bin/sh
# Local-only openMSX replay of real player input, jump and scrolling.
# No GitHub Actions. Run build_level01_playable.sh first if needed.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)
cd "$ROOT"
SMS2MSX_ROOT="$ROOT"; export SMS2MSX_ROOT
. "$ROOT/tools/env.sh"
export OPENMSX_SYSTEM_DATA="$OPENMSX_HOME/share"
export OPENMSX_USER_DATA="${OPENMSX_USER_DATA:-$ROOT/.tools/openmsx-user}"
: "${SMS2MSX_PLAYABLE_MAPPERS:=ASCII8 ASCII16}"
command -v xvfb-run >/dev/null
test -x "$OPENMSX_HOME/bin/openmsx"
mkdir -p "$OPENMSX_USER_DATA/machines" "$OPENMSX_USER_DATA/systemroms"
cp tests/openmsx/machines/C-BIOS_MSX2_64K.xml "$OPENMSX_USER_DATA/machines/"
for name in cbios_main_msx2.rom cbios_logo_msx2.rom cbios_sub.rom; do
  source_rom=$(find "$OPENMSX_HOME/share" -type f -name "$name" -print -quit)
  test -n "$source_rom" || { echo "Missing C-BIOS asset: $name" >&2; exit 3; }
  cp "$source_rom" "$OPENMSX_USER_DATA/systemroms/$name"
done
for mapper in $SMS2MSX_PLAYABLE_MAPPERS; do
  case "$mapper" in ASCII8) short=ascii8;; ASCII16) short=ascii16;; *) echo "Invalid mapper $mapper" >&2;exit 2;; esac
  rom="build/penguinland-playable/penguinland_level01_${short}.rom"
  test "$(wc -c < "$rom" | tr -d ' ')" = 131072
  out="build/penguinland-playable/validated_${short}"
  mkdir -p "$out"
  for scenario in capture_penguin_playable capture_penguin_jump; do
    SDL_AUDIODRIVER=dummy timeout 35s xvfb-run -a "$OPENMSX_HOME/bin/openmsx" \
      -machine C-BIOS_MSX2_64K -cart "$rom" -romtype "$mapper" \
      -script "tests/vdp/${scenario}.tcl" > "$out/$scenario.log" 2>&1
    case "$scenario" in
      capture_penguin_playable) from=build/penguin-playable-capture;;
      capture_penguin_jump) from=build/penguin-jump-capture;;
    esac
    cp "$from"/*.bin "$out/"
    cp "$from"/*.png "$out/"
  done
  python3 tools/mapper/verify_level01_playable.py "$out"
done
