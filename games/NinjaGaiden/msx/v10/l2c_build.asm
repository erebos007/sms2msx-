; v10 : reconstruction de la table de recoloration $FC00 (256 entrees) a partir de LUTS (16 entrees).
; Remplace l2c_build ($E2BF) : meme resultat, 3,3 fois moins d'instructions (boucles imbriquees hi x lo au lieu de 256 tours a decoupage de nibbles).
; Entree/sortie identiques : copie LUTS dans LUT2_SRC, puis (FC00 + hi*16 + lo) = (LUTS[hi] << 4) | LUTS[lo].
LUTS     equ $F050
LUT2_SRC equ $FF00
    org $E2BF
l2c_build:
    ld hl,LUTS
    ld de,LUT2_SRC
    ld bc,$0010
    ldir
    ld hl,LUTS
    ld de,$FC00
l2c_h:
    ld a,(hl)
    add a,a
    add a,a
    add a,a
    add a,a
    ld b,a
    push hl
    ld hl,LUTS
    ld c,$10
l2c_i:
    ld a,(hl)
    or b
    ld (de),a
    inc hl
    inc de
    dec c
    jr nz,l2c_i
    pop hl
    inc hl
    ld a,l
    cp $60
    jr nz,l2c_h
    ret
