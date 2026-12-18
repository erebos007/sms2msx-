; v9 : lecture native des 4x5 noms de la table SMS (remplace la boucle SMS $38BB-$3919 de sub_3896).
; Place dans le remplissage du ROM SMS a $38C1 (toujours mappe, sans bascule de banque).
; Entree : A = nombre de colonnes (4), HL = adresse VRAM SMS du premier nom, DE = tampon de sortie ($C8FC).
; Chemin rapide : lit directement NAMES quand HL est dans la table de noms (HL - NTBASE < $600).
; Sinon : se replie sur msx_names20 ($E3B5, version d'origine), identique octet pour octet.
; Registres preserves : IX. Sortie : V_LATCH = 0.
V_LATCH  equ $F000
V_NTBASE equ $F006
NAMES    equ $F100
    org $38C1
nm20:
    ld b,a
    push ix
    push hl
    push de
    ld de,(V_NTBASE)
    or a
    sbc hl,de
    jr c,nm_slow
    ld a,h
    cp $06
    jr nc,nm_slow
    ld de,NAMES
    add hl,de
    pop ix
    pop de
    ld de,$0040
nm_col:
    ld a,(hl)
    ld (ix+4),a
    add hl,de
    ld a,(hl)
    ld (ix+8),a
    add hl,de
    ld a,(hl)
    ld (ix+12),a
    add hl,de
    ld a,(hl)
    ld (ix+16),a
    add hl,de
    ld a,(hl)
    ld (ix+20),a
    dec h
    ld a,l
    add a,$02
    and $3E
    ld c,a
    ld a,l
    and $C0
    or c
    ld l,a
    inc ix
    djnz nm_col
    xor a
    ld (V_LATCH),a
    pop ix
    ret
nm_slow:
    pop de
    pop hl
    pop ix
    ld a,b
    jp $E3B5
