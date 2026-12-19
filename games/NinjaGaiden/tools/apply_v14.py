#!/usr/bin/env python3
"""v14 : envois de motifs differes, applique a une ROM v12 (ou v10).
Usage : apply_v14.py <rom> <z88dk-z80asm> <stage2.map>
- msx/v14/v14_ram.asm (org $EE40) est assemble avec les adresses de l'etage 2 lues dans stage2.map et ecrit dans la banque 51 ($AB00) ;
- un petit code d'initialisation (org $E016, dans le corps mort de l'ancien sh_try) le recopie en RAM $EE40 au demarrage et vide la file ;
- cinq appels de l'etage 2 sont rediriges : sh_try ($E013), `call mark_tdirty` de msx_outi32 et de conv_row, `call L_EA0C` de msx_wfc, et la fin de shim_init.
"""
import re, subprocess, sys, tempfile
from pathlib import Path

STAGE2 = 0x40
STAGE2_LEN = 0xBE0
BANK = 51
PAY_ADDR = 0xAB00
PAY_OFF = BANK * 0x2000 + (PAY_ADDR - 0xA000)
RAM_ORG = 0xEE40
QBUF = 0xEF60
NEED = ['mark_tdirty', 'calc_off', 'msx_bank_a', 'L_E114', 'L_E003', 'L_EBDD', 'L_EBC9', 'L_EBCA', 'L_EA0C', 'L_E2AE']

def read_map(path):
    m = {}
    for line in Path(path).read_text().splitlines():
        t = line.split()
        if len(t) >= 3 and t[1] in ('=', 'equ') and t[2].startswith('$'):
            try: m[t[0]] = int(t[2][1:], 16)
            except ValueError: pass
    return m

def assemble(z80asm, name, text):
    with tempfile.TemporaryDirectory() as t:
        (Path(t) / name).write_text(text)
        r = subprocess.run([z80asm, '-b', '-m', name], cwd=t, capture_output=True, text=True)
        out = Path(t) / (Path(name).stem + '.bin')
        if not out.exists(): sys.exit(r.stdout + r.stderr)
        mp = Path(t) / (Path(name).stem + '.map')
        return out.read_bytes(), (read_map(mp) if mp.exists() else {})

def le(a): return bytes([a & 255, a >> 8])

def find_one(img, pat, what):
    n = bytes(img).count(pat)
    if n != 1: sys.exit('%s : motif trouve %d fois (1 attendu)' % (what, n))
    return bytes(img).index(pat)

def main(rom_path, z80asm, map_path):
    rom = bytearray(Path(rom_path).read_bytes())
    s = read_map(map_path)
    for k in NEED:
        if k not in s: sys.exit('etiquette absente de stage2.map : ' + k)
    hdr = ''.join('%-12s equ $%04X\n' % (k, s[k]) for k in NEED)
    body = (Path(__file__).resolve().parent.parent / 'msx' / 'v14' / 'v14_ram.asm').read_text()
    ram, rm = assemble(z80asm, 'v14_ram.asm', hdr + body)
    for k in ('tile_sh', 'mt_defer', 'mt_flush', 'wfc_step'):
        if k not in rm: sys.exit('etiquette absente de v14_ram.map : ' + k)
    if RAM_ORG + len(ram) > QBUF: sys.exit('code RAM trop grand : %d octets (max %d)' % (len(ram), QBUF - RAM_ORG))
    if QBUF + 32 * 5 > 0xF000: sys.exit('file d attente hors de $EF00-$EFFF')
    init_src = (hdr + 'QCNT equ $ED10\nQHEAD equ $ED11\nDEFER equ $ED12\n    org $E016\n'
        'v14_init:\n    ld a,$33\n    ld ($7800),a\n    ld hl,$%04X\n    ld de,$%04X\n    ld bc,%d\n    ldir\n'
        '    ld a,(L_E114)\n    add a,a\n    add a,2\n    ld ($7800),a\n    xor a\n    ld (QCNT),a\n    ld (QHEAD),a\n    ld (DEFER),a\n    jp L_E2AE\n' % (PAY_ADDR, RAM_ORG, len(ram)))
    init, im = assemble(z80asm, 'v14_init.asm', init_src)
    if len(init) > 0x8C - 0x16: sys.exit('code d initialisation trop grand : %d octets' % len(init))
    if 'v14_init' not in im: sys.exit('etiquette v14_init absente')
    img = rom[STAGE2:STAGE2 + STAGE2_LEN]
    # ancien corps de sh_try : mort depuis v9
    if bytes(img[0x16:0x1D]) != bytes.fromhex('7de603c07cfe80'): sys.exit('corps de l ancien sh_try different de la reference')
    if bytes(img[0x13:0x16]) != bytes.fromhex('c34a03'): sys.exit('E013 : jp $034A attendu (v9 non appliquee ?)')
    if len(set(rom[PAY_OFF:PAY_OFF + len(ram)])) != 1: sys.exit('zone $AB00 de la banque 51 non libre')
    mt, cr, lo = s['mark_tdirty'], s['calc_off'], s['L_EA0C']
    p_init = bytes.fromhex('32c0ff') + bytes.fromhex('c3') + le(s['L_E2AE'])
    p_outi = bytes.fromhex('2a03f0cd') + le(mt) + bytes.fromhex('2a03f0232323cd') + le(cr)
    p_wfc = bytes.fromhex('7eb7c8cd') + le(lo) + bytes.fromhex('18f8')
    p_conv = bytes.fromhex('22a2f0cd') + le(mt) + bytes.fromhex('2aa2f0')
    o_init = find_one(img, p_init, 'fin de shim_init') + 3
    o_outi = find_one(img, p_outi, 'appel mark_tdirty de msx_outi32') + 3
    o_wfc = find_one(img, p_wfc, 'appel de msx_wfc') + 3
    o_conv = find_one(img, p_conv, 'appel mark_tdirty de conv_row') + 3
    base = STAGE2
    rom[PAY_OFF:PAY_OFF + len(ram)] = ram
    rom[base + 0x16:base + 0x16 + len(init)] = init
    rom[base + 0x13:base + 0x16] = bytes([0xC3]) + le(rm['tile_sh'])
    rom[base + o_init:base + o_init + 3] = bytes([0xC3]) + le(im['v14_init'])
    rom[base + o_outi:base + o_outi + 3] = bytes([0xCD]) + le(rm['mt_defer'])
    rom[base + o_wfc:base + o_wfc + 3] = bytes([0xCD]) + le(rm['wfc_step'])
    rom[base + o_conv:base + o_conv + 3] = bytes([0xCD]) + le(rm['mt_flush'])
    Path(rom_path).write_bytes(bytes(rom))
    print('v14 : envois de motifs differes (RAM %d octets en $EE40 depuis la banque 51 $AB00, init %d octets en $E016, file en $EF60)' % (len(ram), len(init)))
    syms = [('tf1', rm.get('tf1')), ('tf_all', rm.get('tf_all')), ('wfc_step', rm.get('wfc_step')), ('tile_sh', rm.get('tile_sh')), ('L_EBC9', s.get('L_EBC9'))]
    print('v14 symboles : ' + ' '.join('%s=%04X' % (k, v) for k, v in syms if v is not None))

if __name__ == '__main__':
    if len(sys.argv) < 4: sys.exit(__doc__)
    main(sys.argv[1], sys.argv[2], sys.argv[3])
