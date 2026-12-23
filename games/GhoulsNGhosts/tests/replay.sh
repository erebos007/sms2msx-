#!/usr/bin/env bash
# Dépendances facultatives : bash, git, make, gcc, Python 3 et outils GNU.
set -euo pipefail
project=$(cd "$(dirname "$0")/.." && pwd)
rom=$(realpath "${1:?Indiquer la ROM v1.2}")
test "$(wc -c < "$rom")" = 262144
echo "19b2d692a9a57aac3ab465a352c5e7d7f4b0f08a7ffaa27cc716c644876c58fb  $rom" | sha256sum --check
work=$(mktemp -d)
echo "Journaux dans $work"
cd "$work"
mkdir stages
git clone https://github.com/libretro/smsplus-gx emu
cd emu
git checkout ebb3fe198834b655162aed6a58cba270ff3de508
git apply "$project/tests/trace.patch"
make -f Makefile.libretro -j4
gcc -Isource/ports/libretro/libretro-common/include "$project/tests/replay.c" ./smsplus_libretro.so -o replay
unset SMS_TEST_ZONE
./replay pad < "$rom" 2>../pad.full
./replay < "$rom" 2>../idle.full
./replay pad release < "$rom" 2>../release.full
for i in {0..21}; do
  SMS_TEST_ZONE=$i ./replay pad zone test < "$rom" 2>"../stages/$i.log"
done
cd ..
python3 "$project/tests/traces.py" pad.full idle.full release.full
python3 "$project/tests/profile.py" . "$rom" mesures
cmp trace.txt "$project/trace.txt"
for f in dispatch.csv forced.txt ram_counts.csv; do cmp "mesures/$f" "$project/mesures/$f"; done
