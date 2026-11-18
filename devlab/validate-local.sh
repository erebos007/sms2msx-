#!/bin/sh
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd); cd "$ROOT"
echo "[1/5] Python syntax"
python3 - <<'PY'
import pathlib,py_compile
f=[p for p in pathlib.Path('.').rglob('*.py') if not any(x in {'.git','.tools','build','.pytest_cache'} for x in p.parts)]
for p in f: py_compile.compile(str(p),doraise=True,cfile='/tmp/sms2msx-pycheck.pyc')
print(f'PASS: {len(f)} Python files')
PY
echo "[2/5] JSON syntax"
python3 - <<'PY'
import json,pathlib
f=[p for p in pathlib.Path('.').rglob('*.json') if not any(x in {'.git','.tools','build','.pytest_cache'} for x in p.parts)]
for p in f: json.loads(p.read_text(encoding='utf-8'))
print(f'PASS: {len(f)} JSON files')
PY
echo "[3/5] Active Gearsystem frame bounds"
python3 - <<'PY'
import json,pathlib
f=[p for p in pathlib.Path('.github/poc').glob('*.json') if p.name!='penguinland-enemy-timer-long-idle-probe-v1.json']
for p in f:
 d=json.loads(p.read_text())
 for i,s in enumerate(d.get('steps',[]),1):
  if s.get('type')=='wait_frames' and int(s.get('frames',0))>900: raise SystemExit(f'{p} step {i}: >900 frames')
  for n,a in s.get('arguments',{}).items():
   if n=='debug_step_frame' and int(a.get('frames',0))>900: raise SystemExit(f'{p} step {i}: >900 frames')
print(f'PASS: {len(f)} active scenarios <=900 frames; obsolete historical v1 excluded')
PY
echo "[4/5] Emulator-independent unittest"
python3 -m unittest discover -s tests -p 'test_*.py' -v
echo "[5/5] Ignore policy"
python3 - <<'PY'
from pathlib import Path
s=Path('.gitignore').read_text()
for x in ['/.tools/','/build/','/environment/cache/']:
 if x not in s: raise SystemExit('Missing ignore: '+x)
print('PASS: local binaries/build/cache ignored')
PY
echo "PASS: local validation; no emulator/ROM required."
