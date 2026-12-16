#!/usr/bin/env python3
"""Copie les sources SMS vers build/src et applique les adaptations MSX2.
Toutes les modifications conservent la taille des instructions : les adresses des symboles restent identiques.
Les E/S SMS sont remplacees par RST $00 + octet d'identifiant (voir msx/shim.asm)."""
import re, shutil, sys, subprocess, tempfile, os
from pathlib import Path
src, dst = map(Path, sys.argv[1:3])
if dst.exists(): shutil.rmtree(dst)
shutil.copytree(src, dst)

HANDLERS = ['ctrl_a','data_a','outc_a','outc_b','outc_d','outc_e','outc_h','outc_l','outi','outd','otir',
            'in_stat','in_data','in_pad1','in_pad2','inc_a','inc_l','inc_c','irq','nop']
ID = {h: i*4 for i, h in enumerate(HANDLERS)}
# table de sauts du shim
Path('msx/shim_jt.inc').write_text(''.join(f'    jp h_{h}\n    nop\n' for h in HANDLERS))

def rst(h, comment):
    return f'    rst $00                        ; MSX2 shim : {comment}\n    db {ID[h]}'

RULES = [
    (r'out \(PORT_VDP_CTRL\),a', 'ctrl_a'), (r'out \(PORT_VDP_DATA\),a', 'data_a'),
    (r'out \(c\),a', 'outc_a'), (r'out \(c\),b', 'outc_b'), (r'out \(c\),d', 'outc_d'),
    (r'out \(c\),e', 'outc_e'), (r'out \(c\),h', 'outc_h'), (r'out \(c\),l', 'outc_l'),
    (r'outi', 'outi'), (r'outd', 'outd'), (r'otir', 'otir'),
    (r'in a,\(PORT_VDP_CTRL\)', 'in_stat'), (r'in a,\(PORT_VDP_DATA\)', 'in_data'),
    (r'in a,\(PORT_IO_A\)', 'in_pad1'), (r'in a,\(PORT_IO_B\)', 'in_pad2'),
    (r'in a,\(c\)', 'inc_a'), (r'in l,\(c\)', 'inc_l'), (r'in c,\(c\)', 'inc_c'),
    (r'out \(PORT_IO_CTRL\),a', 'nop'), (r'out \(PORT_MEM_CTRL\),a', 'nop'), (r'out \(PORT_FM_CTRL\),a', 'nop'),
]

# tailles d'origine (pour SAT_Upload) : assemble les sources d'origine avec z88dk-z80asm
Z80ASM = os.environ.get('NG_Z80ASM', 'z88dk-z80asm')
with tempfile.TemporaryDirectory() as td:
    o = Path(td) / 's'
    shutil.copytree(src, o)
    subprocess.run([Z80ASM, '-b', '-m', 'fixe.asm'], cwd=o, check=True)
    sym = {}
    for l in (o / 'fixe.map').read_text().splitlines():
        m = re.match(r'^(\w+)\s*=\s*\$([0-9A-Fa-f]+)', l)
        if m:
            sym[m.group(1)] = int(m.group(2), 16)
SAT_LEN = sym['VRAM_NameTable_Update'] - sym['SAT_Upload']
# taille de la boucle de lecture des noms (loc_38BB .. fin de boucle)
with tempfile.TemporaryDirectory() as td2:
    o2 = Path(td2) / 's'
    shutil.copytree(src, o2)
    tt = (o2 / 'banque00.asm').read_text(encoding='utf8')
    mk = '    ld hl,ram_C900\n    ld d,$C7\n    ld b,$14\nloc_3921:'
    assert tt.count(mk) == 1
    (o2 / 'banque00.asm').write_text(tt.replace(mk, 'ng_names_done:\n' + mk), encoding='utf8')
    subprocess.run([Z80ASM, '-b', '-m', 'fixe.asm'], cwd=o2, check=True, capture_output=True)
    sym2 = {}
    for l in (o2 / 'fixe.map').read_text().splitlines():
        m = re.match(r'^(\w+)\s*=\s*\$([0-9A-Fa-f]+)', l)
        if m: sym2[m.group(1)] = int(m.group(2), 16)
NAMES_LEN = sym2['ng_names_done'] - sym2['loc_38BB']

n = 0; io = 0
for f in sorted(dst.glob('banque*.asm')):
    t = f.read_text(encoding='utf8')
    t, k = re.subn(r'^(\s*)ld \(MAPPER_SLOT2\),a[^\n]*', r'\1call msx_bank_a             ; MSX2 : banque Konami (était ld (MAPPER_SLOT2),a)', t, flags=re.M)
    n += k
    if f.name == 'banque00.asm':
        old = re.search(r'Init:\n    ld sp,\$C100\n    ld hl,\$FFFC\n(?:.*\n){8}    ld \(ram_GameMode\),hl[^\n]*\n', t)
        assert old, 'Init introuvable'
        t = t.replace(old.group(0), 'Init:\n    ld sp,$C100\n    ld hl,$0000\n' + '    nop\n'*12 + '    ld (ram_GameMode),hl           ; mode 0\n')
        # Demarrage direct dans le stage 1 : le mode 1 (intro) pointe sur Mode_Stage ($1507).
        # Le mode 0 s'execute normalement (init VDP/RAM, registres VDP en ram_DFE0), puis GameMode_Loop passe au mode 1.
        # Verifie sous Gearsystem : CRAM identique a la reference, Ryu en (16, 160). NG_KEEP_INTRO=1 desactive.
        if not os.environ.get('NG_KEEP_INTRO'):
            old_t = '    db $0F,$C0,$BA,$03,$00,$80,'
            assert t.count(old_t) == 1, 'GameMode_Table introuvable'
            t = t.replace(old_t, '    db $0F,$C0,$BA,$02,$07,$15,')
        # Reset : di / im 1 / jp Init (5 octets) -> jp msx_rst0 (3 octets) + nop nop ... (le RST $00 devient le point d'entree du shim)
        t, k2 = re.subn(r'Reset:\n    di\n    im 1\n    jp Init', 'Reset:\n    jp msx_rst0                    ; MSX2 : RST $00 = shim E/S\n    nop\n    nop\n    nop', t)
        assert k2 == 1
        # IRQ : premiere instruction de VBlank_Handler
        t, k3 = re.subn(r'(VBlank_Handler:\n)    in a,\(PORT_VDP_CTRL\)[^\n]*', r'\1' + rst('irq', 'acquittement IRQ + bascule de page').replace('\\', '\\\\'), t)
        assert k3 == 1
        # Wait_FlagClear : moteur de presentation
        t, k4 = re.subn(r'Wait_FlagClear:\n    ld a,\(hl\)\n    or a\n    jr nz,Wait_FlagClear\n    ret',
                        'Wait_FlagClear:\n    call msx_wfc                   ; MSX2 : attente + moteur de presentation\n    ret\n    nop', t)
        assert k4 == 1
        # SAT_Upload -> stub
        a = t.index('SAT_Upload:\n'); b = t.index('; ----------------------------------------------------------------------------\n; VRAM_NameTable_Update')
        t = t[:a] + f'SAT_Upload:\n    jp msx_sat_upload              ; MSX2 : image SAT en RAM\n    ds {SAT_LEN-3}\n\n' + t[b:]
    if f.name == 'banque00.asm':
        # Palette_Upload : boucle d'effacement de 16128 octets de VRAM -> msx_vclear (8 octets : call + 5 nop)
        old_v = 'loc_032D:\n    out (PORT_VDP_DATA),a          ; VDP : données VRAM/CRAM\n    djnz loc_032D\n    dec c\n    jp nz,loc_032D\n'
        assert t.count(old_v) == 1, 'boucle loc_032D introuvable'
        t = t.replace(old_v, 'loc_032D:\n    call msx_vclear                ; MSX2 : effacement VRAM natif\n' + '    nop\n' * 5)
    if f.name == 'banque00.asm':
        # sub_0648 : suite de 32 OUTI (une tuile) -> routine native msx_outi32 (jp = 3 octets + nop : 2 OUTI)
        rg = re.compile(r'loc_38BB:\n.*?    jp nz,loc_38BB\n', re.S)
        assert len(rg.findall(t)) == 1, 'boucle de lecture des noms introuvable'
        mk = '    ld hl,ram_C900\n    ld d,$C7\n    ld b,$14\nloc_3921:'
        t = rg.sub(lambda m: 'loc_38BB:\n    call msx_names20             ; MSX2 : 20 lectures de noms depuis NAMES\n    jp ng_names_done\n    ds %d\nng_names_done:\n' % (NAMES_LEN - 6), t, count=1)
        t, k5 = re.subn(r'(sub_0648:\n)    outi\n    outi\n', r'\1    jp msx_outi32                  ; MSX2 : copie native d\'une tuile\n    nop\n', t)
        assert k5 == 1, 'sub_0648 introuvable'
    for pat, h in RULES:
        t, k = re.subn(r'^[ \t]*' + pat + r'[ \t]*(?:;[^\n]*)?$', lambda m: rst(h, pat.replace('\\', '')), t, flags=re.M)
        io += k
    f.write_text(t, encoding='utf8')
with open(dst / 'materiel.inc', 'a', encoding='utf8') as m:
    m.write('\nmsx_bank_a           equ $E100  ; MSX2 : thunk de banque (stage2)\n')
    m.write('msx_rst0            equ $E200  ; MSX2 : entree du shim E/S\n')
print('écritures de banque remplacées :', n, '; E/S remplacées :', io, '; taille SAT_Upload :', SAT_LEN)
