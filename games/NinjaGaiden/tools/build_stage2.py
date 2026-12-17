#!/usr/bin/env python3
"""Assemble l'etage 2 MSX2 (RAM $E000, 4096 octets) et le moteur (copie en $FF10) en plusieurs passes.
Usage : NG_RAM_INC=<ram.inc des sources SMS> build_stage2.py <dossier_msx> <dossier_sortie>
Sortie : stage2_a.bin (4096 octets), stage2_b.bin (moteur), symbols.inc (adresses msx_* pour les banques SMS)."""
import os, re, shutil, subprocess, sys
from pathlib import Path
msx, out = Path(sys.argv[1]).resolve(), Path(sys.argv[2]).resolve()
Z = os.environ.get('NG_Z80ASM', 'z88dk-z80asm')
tools = Path(__file__).resolve().parent
shutil.rmtree(out, ignore_errors=True)
(out / 'src').mkdir(parents=True); w = out / 'msx'; w.mkdir()
shutil.copy(os.environ['NG_RAM_INC'], out / 'src' / 'ram.inc')
def conv(src, dst, inc=True):
    subprocess.run([sys.executable, str(tools / 'pasmo2z80asm.py'), str(src), str(dst)] + (['inc'] if inc else []), check=True)
def asm(name):
    r = subprocess.run([os.environ.get('NG_Z80ASM', 'z88dk-z80asm'), '-b', '-m', name], cwd=w, capture_output=True, text=True)
    errs = [l for l in (r.stdout + r.stderr).splitlines() if 'error' in l]
    if errs: sys.exit('\n'.join(errs[:8]))
def smap(name):
    d = {}
    for l in (w / name).read_text().splitlines():
        m = re.match(r'^(\w+)\s*=\s*\$([0-9A-Fa-f]+)', l)
        if m: d.setdefault(m.group(1), int(m.group(2), 16))
    return d
(w / 'stage2_in.asm').write_text((msx / 'stage2.asm').read_text(encoding='utf8') + '\n    include "engsyms.inc"\n', encoding='utf8')
conv(w / 'stage2_in.asm', w / 'stage2.asm', False)
for n in ('shim', 'shadow', 'engine2'): conv(msx / (n + '.asm'), w / (n + '.asm'))
shutil.copy(msx / 'shim_jt.inc', w)
subprocess.run([sys.executable, str(tools / 'preconv.py'), 'tab', str(w / 'shadow_tab.inc')], check=True)
es = {'SACT': 0xFF10, 'wait_sact': 0xFF11, 'ep_snap': 0xFF40, 'ld_iff': 0xFFB9}
NEED = ['engine_poll', 'ep_end', 'vdp_busy', 'vdp_cmd', 'ESTATE', 'SPRIDX', 'SN_R6', 'CMD', 'SNAPSAT']
for _ in range(6):
    (w / 'engsyms.inc').write_text(''.join(f'{k} equ ${v:04X}\n' for k, v in es.items()))
    asm('stage2.asm'); sm = smap('stage2.map')
    pre = ''.join(f'{k} equ ${sm[k]:04X}\n' for k in NEED if k in sm)
    (w / 'eng_mod.asm').write_text('    org $FF10\n' + pre + (w / 'engine2.asm').read_text(encoding='utf8'), encoding='utf8')
    asm('eng_mod.asm'); em = smap('eng_mod.map')
    new = {k: em[k] for k in es}
    if new == es: break
    es = new
else:
    sys.exit('les adresses du moteur ne convergent pas')
a = (w / 'stage2.bin').read_bytes()
assert len(a) <= 4096, len(a)
(out / 'stage2_a.bin').write_bytes(a.ljust(4096, b'\0'))
(out / 'stage2_b.bin').write_bytes((w / 'eng_mod.bin').read_bytes())
names = ['msx_wfc', 'msx_sat_upload', 'msx_outi32', 'msx_names20', 'msx_vclear']
(out / 'symbols.inc').write_text(''.join(f'{n:<20} equ ${sm[n]:04X}  ; MSX2 : etage 2\n' for n in names))
print('etage 2 :', len(a), 'octets ; moteur :', len((out / 'stage2_b.bin').read_bytes()), 'octets')
