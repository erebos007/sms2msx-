; Rejoue le defilement d'un stage SMS : une position de camera et au plus une colonne par image.
; Cartouche ASCII16 : ce code, l'ecran de depart, puis le parcours (convert.py --parcours). Espace : recommencer.
; -DCHARGE=n : occupe le Z80 environ n ms par pas avant l'affichage, a la place de la logique du jeu.

defc GTTRIG  = $00D8
defc H_KEYI  = $FD9A
defc H_TIMI  = $FD9F

defc M4BG_RAM = $C000
defc DUS      = $C100           ; pas de jeu dus
defc LECTURE  = $C102           ; position dans le parcours
defc PAS      = $C104           ; 16 bits : pas de jeu termines
defc VU       = $C106           ; 16 bits : pas de jeu affiche
defc TAMPON   = $C108           ; drapeaux, X, palette, colonne, noms

        org $4000
        defb "AB"
        defw debut
        defs 12
nombre: defb 0                  ; ecrit par pack.py

debut:
        di
        ld   sp,$F000
        xor  a
        ld   ($6000),a
        call page2
        call m4bg_init

charge:
        di
        ld   a,$C9
        ld   (H_KEYI),a
        ld   (H_TIMI),a
        ld   a,2
        ld   ($7000),a
        ld   hl,($8002)
        ld   (LECTURE),hl
        ld   a,1
        ld   ($7000),a
        call m4bg_load
        xor  a
        ld   (DUS),a
        ld   h,a
        ld   l,a
        ld   (PAS),hl
        ld   (VU),hl
        ld   hl,m4bg_line
        ld   (H_KEYI+1),hl
        ld   hl,vblank
        ld   (H_TIMI+1),hl
        ld   a,$C3
        ld   (H_KEYI),a
        ld   (H_TIMI),a
        call m4bg_show
        ei

; ---------------------------------------------------------------- attente d'image : le temps libre dessine les colonnes
attente:
        call m4bg_work
        ld   hl,DUS
        ld   a,(hl)
        or   a
        jr   z,attente
        dec  (hl)
IFDEF CHARGE
        ld   c,CHARGE*4
ch_1:   ld   b,63               ; 0,25 ms
ch_2:   djnz ch_2
        dec  c
        jr   nz,ch_1
ENDIF
; ---------------------------------------------------------------- un pas : lire, dessiner, deplacer
pas:
        ld   a,2
        ld   ($7000),a
        ld   hl,(LECTURE)
        ld   de,TAMPON
        ldi
        ldi
        ld   a,(TAMPON)
        add  a,a
        jr   c,fin
        and  4                  ; bit 1 du drapeau : palette
        jr   z,p_1
        ld   a,(hl)
        inc  hl
        push hl
        ld   h,0
        ld   l,a
        add  hl,hl
        add  hl,hl
        add  hl,hl
        add  hl,hl
        add  hl,hl
        add  hl,hl
        ld   de,$8040
        add  hl,de
        call m4bg_palette
        pop  hl
p_1:    ld   a,(TAMPON)
        rra
        jr   nc,p_2
        ld   de,TAMPON+2
        ld   bc,1+M4BG_COLN*2
        ldir
p_2:    ld   (LECTURE),hl
        ld   a,1
        ld   ($7000),a
        ld   a,(TAMPON)
        rra
        jr   nc,p_3
        ld   a,(TAMPON+2)
        ld   hl,TAMPON+3
colonne:
        call m4bg_column
p_3:    ld   a,(TAMPON+1)
        ld   b,a
        ld   a,(M4BG_Y)
        ld   c,a
        di
        call m4bg_scroll
        ld   hl,(PAS)
        inc  hl
        ld   (PAS),hl
        ei
        jr   attente

fin:    xor  a
        call GTTRIG
        or   a
        jr   z,fin
        jp   charge

vblank: push af
        ld   hl,DUS
        inc  (hl)
        call m4bg_vblank
        ld   a,(m4bg_dirty)
        or   a
        jr   nz,vb_fin
        ld   hl,(PAS)
        ld   (VU),hl
vb_fin: pop  af
        ret

        include "page2.inc"
        include "mode4_bg.inc"
