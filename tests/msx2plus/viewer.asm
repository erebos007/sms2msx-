; Visionneuse de decors SMS : l'exemple le plus court qui utilise src/backend/msx2plus/mode4_bg.inc.
; Cartouche ASCII16. Banque 0 = ce code ; banques suivantes = un ecran chacune. Espace : ecran suivant.
; Fleches gauche et droite : defilement horizontal du decor, 1 pixel par image.

defc RSLREG  = $0138
defc ENASLT  = $0024
defc GTSTCK  = $00D5
defc GTTRIG  = $00D8
defc EXPTBL  = $FCC1
defc H_KEYI  = $FD9A
defc H_TIMI  = $FD9F

defc M4BG_RAM = $C000
defc ECRAN    = $C040
defc DECAL_X  = $C041

        org $4000
        defb "AB"
        defw debut
        defs 12
nombre: defb 1                  ; nombre d'ecrans, ecrit par tools/mode4/pack.py

debut:
        di
        ld   sp,$F000
        xor  a
        ld   ($6000),a
        ld   (ECRAN),a
        call RSLREG             ; page 2 = slot de la cartouche
        rrca
        rrca
        and  3
        ld   c,a
        ld   b,0
        ld   hl,EXPTBL
        add  hl,bc
        or   (hl)
        ld   c,a
        inc  hl
        inc  hl
        inc  hl
        inc  hl
        ld   a,(hl)
        and  $0C
        or   c
        ld   h,$80
        call ENASLT
        di
        call m4bg_init

charge:
        di
        ld   a,$C9
        ld   (H_KEYI),a
        ld   (H_TIMI),a
        ld   a,(ECRAN)
        inc  a
        ld   ($7000),a          ; banque de l'ecran en $8000
        call m4bg_load
        ld   a,(M4BG_X)
        ld   (DECAL_X),a
        ld   hl,m4bg_line
        ld   (H_KEYI+1),hl
        ld   hl,vblank
        ld   (H_TIMI+1),hl
        ld   a,$C3
        ld   (H_KEYI),a
        ld   (H_TIMI),a
        call m4bg_show
        ei

relache:
        halt
        xor  a
        call GTTRIG
        or   a
        jr   nz,relache
image:  halt
        xor  a
        call GTSTCK
        ld   hl,DECAL_X
        cp   3
        jr   nz,pas_d
        dec  (hl)
pas_d:  cp   7
        jr   nz,pas_g
        inc  (hl)
pas_g:  ld   b,(hl)
        ld   a,(M4BG_Y)
        ld   c,a
        di
        call m4bg_scroll
        ei
        xor  a
        call GTTRIG
        or   a
        jr   z,image
        ld   hl,ECRAN
        inc  (hl)
        ld   a,(nombre)
        cp   (hl)
        jr   nz,charge
        ld   (hl),0
        jr   charge

vblank: push af                 ; le BIOS attend S#0 dans A
        call m4bg_vblank
        pop  af
        ret

        include "mode4_bg.inc"
