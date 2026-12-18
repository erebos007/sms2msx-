org $eeec
reset_leave:
    ld ($e769),a
    jr reset
reset_enter:
    ld ($e790),a
reset:
    ld ($e7a1),a
    out ($99),a
    ld a,$8b
    out ($99),a
    jp $ec3f
