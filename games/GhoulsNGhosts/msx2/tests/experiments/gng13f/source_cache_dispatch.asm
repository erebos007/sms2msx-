org $ec37
    ld a,65
    ld ($7000),a
    jp $8000
reset_enter:
    ld ($e790),a
    ld ($e7a1),a
    ret
