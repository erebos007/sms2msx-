#!/bin/bash
set -euo pipefail
# Pass DevEnv, Ghidra, JDK and REA wrapper paths plus a fresh output directory.
ROOT=$(cd "$(dirname "$0")" && pwd)
DEV=$(realpath "$1"); GH=$(realpath "$2"); JAVA=$(realpath "$3"); REA=$(realpath "$4"); OUT=$(realpath -m "$5")
mkdir "$OUT"
cp "$ROOT/fixture.asm" "$OUT/fixture.asm"
"$DEV/bin/z88dk-z80asm" -b "$OUT/fixture.asm"
python3 - "$OUT" <<'PY'
from pathlib import Path
import sys
out=Path(sys.argv[1]);b=bytearray((out/'fixture.bin').read_bytes());assert len(b)==65536
b[0x7ffa:0x7ffc]=((sum(b[:0x7ff0])+sum(b[0x8000:]))&65535).to_bytes(2,'little');(out/'fixture.sms').write_bytes(b)
PY
python3 "$ROOT/analyze.py" "$OUT/fixture.sms" --banks 0 1 2 --entries 0100 8000 0000 --ghidra "$GH" --java "$JAVA" --out "$OUT/view2" & a=$!
python3 "$ROOT/analyze.py" "$OUT/fixture.sms" --banks 0 1 3 --entries 0100 8000 --ghidra "$GH" --java "$JAVA" --out "$OUT/view3" & b=$!
wait "$a";wait "$b"
python3 "$ROOT/dynamic.py" "$DEV/bin/gearsystem" "$OUT/fixture.sms" "$OUT/dynamic.json"
python3 "$ROOT/compare.py" "$OUT/trace.json" "$OUT/fixture.sms" "$OUT/view2/evidence.json" "$OUT/view3/evidence.json" --out "$OUT/comparison.json"
python3 - "$OUT" <<'PY'
import json,sys
from pathlib import Path
p=Path(sys.argv[1]); x=json.loads((p/'trace.json').read_text()); x['lines']=[r.replace('3E 44 ','3E 45 ') if '003:8000' in r else r for r in x['lines']];(p/'trace-mutated.json').write_text(json.dumps(x))
PY
if python3 "$ROOT/compare.py" "$OUT/trace-mutated.json" "$OUT/fixture.sms" "$OUT/view2/evidence.json" "$OUT/view3/evidence.json" --out "$OUT/comparison-mutated.json"; then echo 'FAIL mutation accepted';exit 1;fi
python3 - "$OUT" <<'PY'
from pathlib import Path
import json,sys
p=Path(sys.argv[1]);x=json.loads((p/'comparison-mutated.json').read_text());assert len(x['mismatches'])==1 and not x['uncovered'];print('PASS: mutation rejected for correct reason')
PY
mkdir "$OUT/rea-input"
for n in 2 3; do cp "$OUT/view$n/evidence.json" "$OUT/rea-input/bank$n.json";cp "$OUT/view$n/export.tsv.pseudo.txt" "$OUT/rea-input/bank$n.txt";done
cp "$OUT/comparison.json" "$OUT/rea-input/"
"$REA" import-reference-source "$OUT/rea-input" --detail full --json > "$OUT/rea-import.json"
python3 - "$OUT" <<'PY'
import json,sys
from pathlib import Path
out=Path(sys.argv[1]);g=json.loads((out/'rea-import.json').read_text());assert len(g['entries'])==5 and all(x['content_state']=='hashed' for x in g['entries']);print('PASS: REA inventory, relationships:',len(g['relationships']))
PY
