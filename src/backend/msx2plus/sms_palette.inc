; Palette SMS -> palette MSX, seulement si elle a change.
; A definir : PALETTE (32 couleurs, RAM du jeu), CRAM (derniere envoyee), PAL_NEUVE, CIDX (32 octets : couleur SMS de chaque
; entree MSX, 255 = aucune ; copie de M4BG_CIDX), TMP_PAL (32 octets, sans passer un multiple de 256), couleurs (table des
; 64 couleurs SMS, multiple de 256).
; palette : a chaque image. palette_1 : force l'envoi.

; ---------------------------------------------------------------- palette : celle du jeu, traduite
palette:
        ld   hl,PALETTE
        ld   de,CRAM
        ld   b,8
pa_1:   ld   a,(de)             ; presque toujours la meme : quatre comparaisons par tour
        cp   (hl)
        jr   nz,pa_4
        inc  hl
        inc  e
        ld   a,(de)
        cp   (hl)
        jr   nz,pa_4
        inc  hl
        inc  e
        ld   a,(de)
        cp   (hl)
        jr   nz,pa_4
        inc  hl
        inc  e
        ld   a,(de)
        cp   (hl)
        jr   nz,pa_4
        inc  hl
        inc  e
        djnz pa_1
        ld   a,(PAL_NEUVE)
        or   a
        ret  z
pa_4:   ld   hl,PALETTE
        ld   de,CRAM
        ld   bc,32
        ldir
palette_1:
        xor  a
        ld   (PAL_NEUVE),a
        ld   hl,CIDX
        ld   de,TMP_PAL
        ld   b,32
pa_2:   ld   a,(hl)
        inc  hl
        push hl
        inc  a
        jr   z,pa_3
        dec  a
        ld   l,a
        ld   h,CRAM/256
        ld   a,(hl)
        and  63
        add  a,a
pa_3:   ld   l,a
        ld   h,couleurs/256
        ld   a,(hl)
        ld   (de),a
        inc  hl
        inc  e
        ld   a,(hl)
        ld   (de),a
        inc  e
        pop  hl
        djnz pa_2
        ld   hl,TMP_PAL
        jp   m4bg_palette
