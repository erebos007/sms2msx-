; Visionneuse de decors SMS : l'exemple le plus court qui utilise src/backend/msx2plus/mode4_bg.inc.
; Cartouche ASCII16. Banque 0 = ce code ; banques suivantes = un ecran chacune. Espace : ecran suivant.
; Fleches gauche et droite : deplacent la camera d'un pixel par image.

defc GTSTCK  = $00D5
defc GTTRIG  = $00D8
defc H_KEYI  = $FD9A
defc H_TIMI  = $FD9F

defc M4BG_RAM = $C000
defc ECRAN    = $C100
defc DECAL_X  = $C101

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
        call page2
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
        inc  (hl)
pas_d:  cp   7
        jr   nz,pas_g
        dec  (hl)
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

        include "page2.inc"
        include "mode4_bg.inc"
