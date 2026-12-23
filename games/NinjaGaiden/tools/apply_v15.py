#!/usr/bin/env python3
"""v15 : blocs d'animation de tuiles non alignes (ou sans miroir) preconvertis dans une zone miroir dediee, appliques a une ROM v14.
Usage : apply_v15.py <rom> <z88dk-z80asm> <stage2.map> <anim_overlay.bin> <anim_tab.inc>
- la zone miroir (anim_extract.py) est ecrite dans les banques 52 et 53 ; la banque pseudo 1 de L_E003 (entree $E004) la designe ;
- msx/v15/v15_ram.asm (org $ED20) + la table d'alias sont ecrits en banque 51 ($AD00) et recopies en RAM au demarrage par v15_init,
  place dans le corps mort de l'ancien sh_try, a la suite de v14_init (dont le dernier saut est redirige) ;
- `call mt_defer` de msx_outi32 et le saut de $E013 (tile_sh) sont rediriges vers mt_defer2 et tile_sh2 ;
- md_room (v14_ram.asm) est exporte vers v15_ram.asm : file pleine = conversion de la plus ancienne tuile seulement."""
import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
import apply_v14 as v14

OVL_BANK = 52
PAY2_ADDR = 0xAD00
PAY2_OFF = v14.BANK * 0x2000 + (PAY2_ADDR - 0xA000)
AL_ORG, AL_LIMIT = 0xED20, 0xEE00
DEAD_END = 0x8C


def main(rom_path, z80asm, map_path, ovl_path, tab_path):
    rom = bytearray(Path(rom_path).read_bytes())
    s = v14.read_map(map_path)
    for k in ('L_E114', 'L_E2AE'):
        if k not in s:
            sys.exit('etiquette absente de stage2.map : ' + k)
    hdr14 = ''.join('%-12s equ $%04X\n' % (k, s[k]) for k in v14.NEED)
    body14 = (Path(v14.__file__).resolve().parent.parent / 'msx' / 'v14' / 'v14_ram.asm').read_text()
    _, rm = v14.assemble(z80asm, 'v14_ram.asm', hdr14 + body14)
    for k in ('tile_sh', 'mt_defer', 'md_room'):
        if k not in rm:
            sys.exit('etiquette absente de v14_ram.map : ' + k)
    hdr15 = ('L_E114      equ $%04X\ntile_sh     equ $%04X\nmt_defer    equ $%04X\nmd_room     equ $%04X\n'
             % (s['L_E114'], rm['tile_sh'], rm['mt_defer'], rm['md_room']))
    body15 = (Path(__file__).resolve().parent.parent / 'msx' / 'v15' / 'v15_ram.asm').read_text()
    ram2, m2 = v14.assemble(z80asm, 'v15_ram.asm', hdr15 + body15 + Path(tab_path).read_text())
    for k in ('mt_defer2', 'tile_sh2', 'al_find', 'AL_TAB'):
        if k not in m2:
            sys.exit('etiquette absente de v15_ram.map : ' + k)
    if AL_ORG + len(ram2) > AL_LIMIT:
        sys.exit('code RAM v15 trop grand : %d octets (max %d)' % (len(ram2), AL_LIMIT - AL_ORG))
    ovl = Path(ovl_path).read_bytes()
    o_off = OVL_BANK * 0x2000
    if len(ovl) > 0x4000:
        sys.exit('zone miroir trop grande : %d octets' % len(ovl))
    if len(rom) < o_off + 0x4000 or len(set(rom[o_off:o_off + 0x4000])) != 1:
        sys.exit('banques 52 et 53 non libres')
    if len(set(rom[PAY2_OFF:PAY2_OFF + len(ram2)])) != 1:
        sys.exit('zone $AD00 de la banque 51 non libre')
    base = v14.STAGE2
    img = bytes(rom[base:base + v14.STAGE2_LEN])
    o_call = v14.find_one(img, bytes([0xCD]) + v14.le(rm['mt_defer']), 'call mt_defer de msx_outi32')
    if img[0x13:0x16] != bytes([0xC3]) + v14.le(rm['tile_sh']):
        sys.exit('entree $E013 : jp tile_sh attendu (v14 appliquee ?)')
    if img[4] != 0:
        sys.exit('entree 1 de L_E003 non nulle')
    o_init = v14.find_one(img, bytes.fromhex('3212ed') + bytes([0xC3]) + v14.le(s['L_E2AE']), 'fin de v14_init')
    init_end = o_init + 6
    init_src = ('L_E114 equ $%04X\nL_E2AE equ $%04X\n    org $%04X\nv15_init:\n    ld a,$33\n    ld ($7800),a\n    ld hl,$%04X\n    ld de,$%04X\n'
                '    ld bc,%d\n    ldir\n    ld a,(L_E114)\n    add a,a\n    add a,2\n    ld ($7800),a\n    jp L_E2AE\n'
                % (s['L_E114'], s['L_E2AE'], 0xE000 + init_end, PAY2_ADDR, AL_ORG, len(ram2)))
    init, im = v14.assemble(z80asm, 'v15_init.asm', init_src)
    if 'v15_init' not in im:
        sys.exit('etiquette v15_init absente')
    if init_end + len(init) > DEAD_END:
        sys.exit('v15_init trop grand : %d octets pour le corps mort de sh_try' % len(init))
    rom[o_off:o_off + len(ovl)] = ovl
    rom[PAY2_OFF:PAY2_OFF + len(ram2)] = ram2
    rom[base + init_end:base + init_end + len(init)] = init
    rom[base + o_init + 4:base + o_init + 6] = v14.le(im['v15_init'])
    rom[base + o_call + 1:base + o_call + 3] = v14.le(m2['mt_defer2'])
    rom[base + 0x14:base + 0x16] = v14.le(m2['tile_sh2'])
    rom[base + 4] = OVL_BANK
    Path(rom_path).write_bytes(bytes(rom))
    print('v15 : zone miroir %d octets (banques %d-%d), code RAM %d octets en $%04X (banque 51 $%04X), init %d octets en $%04X' %
          (len(ovl), OVL_BANK, OVL_BANK + 1, len(ram2), AL_ORG, PAY2_ADDR, len(init), 0xE000 + init_end))


if __name__ == '__main__':
    if len(sys.argv) < 6:
        sys.exit(__doc__)
    main(*sys.argv[1:6])
