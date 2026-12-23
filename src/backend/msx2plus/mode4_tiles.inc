; Cellules du decor refaites au chargement depuis les tuiles SMS d'origine : une tuile commune a plusieurs ecrans n'est
; rangee qu'une fois. ASM Z80 (z88dk-z80asm), sans appel BIOS, sans rien de propre a un jeu. S'utilise avec mode4_bg.inc,
; dont m4bg_load appelle alors m4til_cell au lieu de lire des cellules deja converties.
;
; Avant inclusion des fichiers mode4, definir :
;   M4TIL_RAM    40 octets de RAM exclusifs, dans une meme page de 256
;   M4TIL_MAP    64 octets, adresse multiple de 64 : entree MSX des 32 couleurs CRAM pour le terrain, puis pour le HUD
;   M4TIL_LIST   2 octets par cellule : bits 0-10 tuile, 11 miroir horizontal, 12 miroir vertical, 13 palette, 15 HUD
; et fournir m4_bank (voir mode4_spr.inc), et m4til_banks : par groupe de 256 tuiles, banque et adresse (16 bits).
; Donnees : tools/mode4/convert.py --sources.
; Environ 2 ms par cellule. Detruit AF, BC', DE', HL et IX.

defc m4til_flags = M4TIL_RAM+32

; C = cellule -> HL = ses 32 octets, 4 bits par pixel. Preserve BC et DE.
m4til_cell:
        push bc
        push de
        ld   l,c
        ld   h,0
        add  hl,hl
        ld   de,M4TIL_LIST
        add  hl,de
        ld   e,(hl)
        inc  hl
        ld   d,(hl)
        ld   a,d
        and  $80
        rrca
        rrca
        ld   b,a
        ld   a,d
        and  $20
        rrca
        or   b
        or   M4TIL_MAP & 255
        ld   ixl,a              ; couleurs a employer
        ld   a,d
        and  $18
        ld   (m4til_flags),a
        ld   a,d
        and  7
        ld   c,a
        add  a,a
        add  a,c
        ld   c,a
        ld   b,0
        ld   hl,m4til_banks
        add  hl,bc
        ld   a,(hl)
        call m4_bank
        inc  hl
        ld   c,(hl)
        inc  hl
        ld   b,(hl)
        ld   l,e
        ld   h,0
        add  hl,hl
        add  hl,hl
        add  hl,hl
        add  hl,hl
        add  hl,hl
        add  hl,bc              ; la tuile
        ld   a,(m4til_flags)
        and  $10
        exx
        ld   de,M4TIL_RAM
        jr   z,m4til_1
        ld   e,(M4TIL_RAM+28) & 255
m4til_1:
        exx
        ld   b,8
m4til_2:
        push bc
        ld   b,(hl)
        inc  hl
        ld   c,(hl)
        inc  hl
        ld   d,(hl)
        inc  hl
        ld   e,(hl)
        inc  hl
        push hl
        ld   h,M4TIL_MAP/256
        exx
        ld   b,4
        exx
        ld   a,(m4til_flags)
        and  8
        jr   nz,m4til_4
m4til_3:
        call m4til_px
        rlca
        rlca
        rlca
        rlca
        ld   ixh,a
        call m4til_px
        or   ixh
        exx
        ld   (de),a
        inc  e
        dec  b
        exx
        jr   nz,m4til_3
        jr   m4til_5
m4til_4:
        call m4til_pxr
        rlca
        rlca
        rlca
        rlca
        ld   ixh,a
        call m4til_pxr
        or   ixh
        exx
        ld   (de),a
        inc  e
        dec  b
        exx
        jr   nz,m4til_4
m4til_5:
        ld   a,(m4til_flags)
        and  $10
        jr   z,m4til_6
        exx
        ld   a,e
        sub  8
        ld   e,a
        exx
m4til_6:
        pop  hl
        pop  bc
        djnz m4til_2
        ld   hl,M4TIL_RAM
        pop  de
        pop  bc
        ret

m4til_px:                       ; pixel suivant, de gauche a droite
        xor  a
        rl   e
        rla
        rl   d
        rla
        rl   c
        rla
        rl   b
        rla
        or   ixl
        ld   l,a
        ld   a,(hl)
        ret
m4til_pxr:                      ; de droite a gauche
        xor  a
        rr   e
        rla
        rr   d
        rla
        rr   c
        rla
        rr   b
        rla
        or   ixl
        ld   l,a
        ld   a,(hl)
        ret
