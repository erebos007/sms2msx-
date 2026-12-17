#!/usr/bin/env python3
"""v6 : derive stage2.asm v6 (couleurs fixes de Ryu, variante a) depuis stage2.asm v5.
Usage : mk_stage2_v6.py <stage2_v5.asm> <stage2_v6.asm>
Les 4 zones d'octets nuls de la v5 (E1E3, E2EE, E3E7, fin EBE3) accueillent le code et la table :
aucune adresse existante ne bouge. La table ryu_tab (couleur SMS de sprite, case MSX, octet R/B, octet G)
n'est appliquee que si CRAM[12] = $2F (valeur propre a la palette de la foret a pleine intensite parmi les 9 palettes
du jeu releves ; CRAM[7] = $1B existe aussi au stage d'indice 3, d'ou ce choix)."""
import sys
P1 = """ryu_fix:
    ld a,(CRAM+12)
    cp $2F
    jp nz,L_E2AE
    ld ix,ryu_tab
ryu_nx:
    ld a,(ix+0)
    or a
    jp z,L_E2AE
    ld hl,CRAM+17
    ld bc,$0F01
    jp ryu_s
    ds 1"""
P2 = """ryu_s:
    cp (hl)
    jp z,ryu_f
    inc hl
    inc c
    djnz ryu_s
    jp ryu_k
ryu_f:
    ld hl,LUTS
    ld b,$00
    add hl,bc
    ld a,(ix+1)
    ld (hl),a
    jp ryu_p3
    ds 1"""
TAB = """ryu_tab:
    db $2B,$07,$72,$05
    db $16,$0C,$52,$02
    db $3A,$0E,$57,$05
    db $35,$0A,$27,$02
    db $00
    ds 1"""
P3 = """ryu_p3:
    add a,a
    ld e,a
    ld d,b
    ld hl,PALBUF
    add hl,de
    ld a,(ix+2)
    ld (hl),a
    inc hl
    ld a,(ix+3)
    ld (hl),a
ryu_k:
    ld de,$0004
    add ix,de
    jp ryu_nx"""
OLD = "    dec (hl)\n    jr nz,pl_j\n    jp L_E2AE\n"
def z(l): return l.count('$00')
def main(src, dst):
    L = open(src).read().split('\n')
    assert L[275].strip().endswith('$00,$00,$00,$00,$00,$00') and z(L[276]) == 16 and z(L[277]) == 7
    assert z(L[418]) == 16 and L[419].strip().startswith('db $00,$00,$C3,$2A')
    assert L[526].strip() == 'ret' and L[529].strip() == 'do_outc:' and z(L[527]) + z(L[528]) == 25
    L[275] = L[275].replace(',$00,$00,$00,$00,$00,$00', '')
    L[276], L[277] = P1, ''
    L[418], L[419] = TAB, L[419].replace('db $00,$00,$C3', 'db $C3')
    L[527], L[528] = P2, ''
    t = '\n'.join(L)
    assert t.count(OLD) == 1
    t = t.replace(OLD, OLD.replace('jp L_E2AE', 'jp ryu_fix'))
    open(dst, 'w').write(t.rstrip('\n') + '\n' + P3 + '\n')
if __name__ == '__main__':
    main(sys.argv[1], sys.argv[2])
