#!/usr/bin/env bash
# Use a clean export of the local SMS Plus GX checkout, leaving it untouched.
set -euo pipefail
emu=$(realpath "${1:?SMS Plus GX checkout}")
rom=$(realpath "${2:?v1.2 ROM}")
test "$(sha256sum "$rom" | cut -d' ' -f1)" = 19b2d692a9a57aac3ab465a352c5e7d7f4b0f08a7ffaa27cc716c644876c58fb
tests=$(realpath "$(dirname "$0")/../tests")
out=$(realpath "$tests/../../../build/gng")
work=$(mktemp -d "$out/source-XXXXXX")
git -C "$emu" archive ebb3fe198834b655162aed6a58cba270ff3de508 | tar -xf - -C "$work"
cd "$work"
patch -p1 <"$tests/trace.patch"
make -f Makefile.libretro -j4
unset SMS_TEST_ZONE SMS_PAD_STREAM
for start in 0 130; do
    gcc -DSMS_WALK -DWALK_FROM=$start -Isource/ports/libretro/libretro-common/include "$tests/replay.c" ./smsplus_libretro.so -o walk
    SMS_ACTORS="$out/ref-$start.bin" ./walk a b c <"$rom" 2>"$out/ref-$start.log"
    test -s "$out/ref-$start.bin"
done
python3 "$tests/../msx2/actions.py"
SMS_PAD_STREAM="$out/actions.pad" SMS_ACTORS="$out/ref-actions.bin" ./walk a b c <"$rom" 2>"$out/ref-actions.log"
SMS_PAD_STREAM="$out/route.pad" SMS_ACTORS="$out/ref-route.bin" ./walk a b <"$rom" 2>"$out/ref-route.log"
SMS_PAD_STREAM="$out/second.pad" SMS_ACTORS="$out/ref-second.bin" ./walk a b <"$rom" 2>"$out/ref-second.log"
