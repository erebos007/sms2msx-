; v13 : le moteur ne convertit plus les tuiles sales en cellules sales qu'une presentation sur 3.
; Appelee a la place de `call $EA48` (pat_to_cells) dans l'instantane du moteur (banque 51, apres `res 2,a / ld (V_FLAGS),a`).
; Presentations sautees : on remet le bit 2 de V_FLAGS ; TDIRTY garde les tuiles sales et s'accumule jusqu'a la presentation suivante traitee.
; Les cellules dont le NOM change sont redessinees normalement (mark_cell) : seules les cellules dont le MOTIF change (animations, HUD) sont differees.
; Compteur : $ED03 (zone privee du moteur, non initialisee : une valeur >= 3 declenche simplement un traitement immediat).
    org $AA00
V_FLAGS equ $F00A
tt_cnt  equ $ED03
tile_throttle:
    ld hl,tt_cnt
    inc (hl)
    ld a,(hl)
    cp 3
    jr c,tt_skip
    ld (hl),0
    jp $EA48
tt_skip:
    ld hl,V_FLAGS
    set 2,(hl)
    ret
