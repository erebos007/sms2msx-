org $eeec
reset_leave:
    ld ($e769),a
    jr reset
reset_enter:
    ld ($e790),a
reset:
    ld ($e7a3),a
    ld ($e7a1),a
    ret
