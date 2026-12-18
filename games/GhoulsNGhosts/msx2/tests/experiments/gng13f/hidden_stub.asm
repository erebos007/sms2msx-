org $eeec
sat_guard:
IFDEF LAYERED
    jp $ec1c
    defs 5
ELSE
    ld a,($e7a3)
    or a
    ret nz
    jp $ec1c
ENDIF
reset_leave:
    ld ($e769),a
    jr reset
reset_enter:
    ld ($e790),a
reset:
    ld ($e7a3),a
    ret
