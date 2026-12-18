org $ec37
    ld a,65
    ld ($7000),a
    jp $8000
    ld a,$3f
    out ($99),a
    ld a,$85
    out ($99),a
    ret
