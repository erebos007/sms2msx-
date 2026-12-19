org $7ff0
    ld hl,$e7cf
    ld a,(hl)
    cp 22
    jr nc,original
    ld ($c06b),a
    ld (hl),$ff
original:
    jp $4414
