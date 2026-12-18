#!/usr/bin/env python3
"""Genere le source ASM de sh_try v9 (boucles deroulees : 8 rangees x 2 passes). Usage : gen_sh_try.py [org]"""
import sys

HEADER = """; v9 : sh_try optimise (chargement rapide des tuiles pre-converties, appele par msx_outi32 en $E013).
; Place dans le remplissage laisse par SAT_Upload dans le ROM SMS ($034A, toujours mappe).
; Meme contrat que l'ancien sh_try : Z (A=0) = tuile traitee ; NZ = refus, le chemin lent prend le relais.
; Difference : une seule selection de R#14 par page (6 puis 7) au lieu de 16, boucles deroulees, plus d'appel a vset_w.
; Contenu VRAM, R#14, OB_SRC, CR_OFF, OB_N et banques identiques a l'ancienne version (test differentiel Z80).
"""

def gen(org=0x034A):
    L = [HEADER]
    a = L.append
    a("OB_SRC equ $F0F0\nCR_OFF equ $F0A0\nOB_N equ $F0F2\nL_E114 equ $E114\nL_E003 equ $E003\nmsx_bank_a equ $E100")
    a("    org $%04X" % org)
    a("sh_try2:\n    ld hl,(OB_SRC)\n    ld a,l\n    and $03\n    ret nz\n    ld a,h\n    cp $80\n    jp c,sh_fail\n    cp $C0\n    jp nc,sh_fail\n    ld a,(L_E114)\n    ld e,a\n    ld d,$00\n    ld hl,L_E003\n    add hl,de\n    ld a,(hl)\n    or a\n    jp z,sh_fail\n    ld ($7000),a\n    inc a\n    ld ($7800),a")
    a("    ld a,$06\n    out ($99),a\n    ld a,$8E\n    out ($99),a\n    ld de,(CR_OFF)\n    ld hl,(OB_SRC)")
    for k in range(8):
        a("    ld a,e\n    out ($99),a\n    ld a,d\n    or $40\n    out ($99),a\n    ld bc,$0498\n    otir")
        if k < 7:
            a("    ld a,e\n    add a,$80\n    ld e,a\n    ld a,d\n    adc a,$00\n    ld d,a")
    a("    ld (OB_SRC),hl\n    ld bc,$FFE0\n    add hl,bc\n    ld a,$07\n    out ($99),a\n    ld a,$8E\n    out ($99),a\n    ld bc,(CR_OFF)\n    ld d,$FC")
    lut = "    ld e,(hl)\n    ld a,(de)\n    out ($98),a\n    inc hl"
    for k in range(8):
        a("    ld a,c\n    out ($99),a\n    ld a,b\n    or $40\n    out ($99),a")
        a("\n".join([lut] * 4))
        a("    ld a,c\n    add a,$80\n    ld c,a\n    ld a,b\n    adc a,$00\n    ld b,a")
    a("    ld (CR_OFF),bc\n    xor a\n    ld (OB_N),a\n    ld a,(L_E114)\n    call msx_bank_a\n    xor a\n    ret\nsh_fail:\n    or $01\n    ret")
    return "\n".join(L) + "\n"

if __name__ == "__main__":
    sys.stdout.write(gen(int(sys.argv[1], 0) if len(sys.argv) > 1 else 0x034A))
