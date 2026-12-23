org $eeec
sat_guard:
IFDEF FOREGROUND
    ld a,($e7a3)
ELSE
    ld a,($e7a2)
ENDIF
    rlca
    ret c
    jp $ec1c
reset_leave:
    ld ($e769),a
    jr reset
reset_enter:
    ld ($e790),a
reset:
IFDEF FOREGROUND
    ld ($e7a3),a
    ret
ELSE
    jp $ec37
ENDIF
