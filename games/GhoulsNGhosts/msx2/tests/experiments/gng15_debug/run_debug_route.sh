#!/usr/bin/env bash
# Local, read-only ROM qualification; defaults to the unmodified control.
set -euo pipefail
if (( $# < 4 || $# > 7 )); then
  echo "Usage: $0 OPENMSX ROM OUTDIR ZONE [GOD=0] [PERIOD=8] [MODE=0]" >&2
  exit 2
fi
root=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
emu=$(realpath "$1"); rom=$(realpath "$2"); out=$(realpath -m "$3")
export ZONE="$4" GOD="${5:-0}" PERIOD="${6:-8}" MODE="${7:-0}"
[[ "$ZONE" =~ ^([0-9]|1[0-9]|2[01])$ && "$GOD" =~ ^[0-4]$ && "$PERIOD" =~ ^[1-9][0-9]*$ && "$MODE" =~ ^[0-4]$ ]] || exit 2
# The debugger addresses and stack contracts are version-specific.
expected=54c2b16a705b9f1d55b696150c69bd5b5fe1ec520bc4dab1890b0157bd197619
actual=$(sha256sum "$rom" | cut -d' ' -f1)
[[ "$actual" == "$expected" ]] || { echo "Unsupported ROM fingerprint: $actual" >&2; exit 3; }
mkdir -p "$out"
export HOME=$(mktemp -d "$out/home.XXXXXX")
trap 'rm -rf "$HOME"' EXIT
export SDL_VIDEODRIVER=dummy SDL_AUDIODRIVER=dummy
export LOG="$out/route.log" WRITES="$out/writes.log"
timeout 70 "$emu" -machine C-BIOS_MSX2 -cart "$rom" -romtype ASCII8 -script "$root/debug_route.tcl" >"$out/openmsx.log" 2>&1
[[ "$(sha256sum "$rom" | cut -d' ' -f1)" == "$expected" ]] || exit 4
python3 "$root/analyze_debug_route.py" "$LOG" "$WRITES" "$ZONE" >"$out/result.json"
cat "$out/result.json"
