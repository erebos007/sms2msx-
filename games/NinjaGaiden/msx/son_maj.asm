; Entree du pilote de musique, une fois par image, a la place de celle d'origine (105 octets). Suite dans son.asm.
; Memes etapes dans le meme ordre ; celles qui n'ont rien a faire ne sont plus appelees.
        ld hl,$C108             ; pause
        ld a,(hl)
        or a
        jr z,sm_1
        ret p
        dec (hl)
        jp $8491
sm_1:   ld iy,$C103             ; garde : une voie peut encore s'en servir
        ld hl,($C104)           ; sons demandes
        ld a,($C106)
        or h
        or l
        call nz,$8082
        call $8069              ; tempo
        ld a,($C109)            ; fondu
        or a
        call nz,$80B3
        ld a,($C103)
        cp $80
        call nz,$811C
        call $826C
        ld a,($C140)            ; musique
        rlca
        call c,son_v1
        ld a,($C170)
        rlca
        call c,son_v2
        ld a,($C1A0)
        rlca
        call c,son_v3
        ld a,($C1D0)
        rlca
        call c,son_v4
        ld ix,$C200             ; bruitages : code d'origine
        call sm_2
        ld ix,$C230
        call sm_2
        ld ix,$C260
sm_2:   bit 7,(ix+0)
        ret z
        jp $8558
