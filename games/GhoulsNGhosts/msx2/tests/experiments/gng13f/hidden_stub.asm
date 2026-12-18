org $eeec
sat_guard:
IFDEF SNAPSHOT
    ld a,($e7af)
    rlca
    ret c
    jp $ec1c
ELSE
IFDEF LAYERED
    jp $ec1c
    defs 5
ELSE
    ld a,($e7a3)
    or a
    ret nz
    jp $ec1c
ENDIF
ENDIF
reset_leave:
    ld ($e769),a
    jr reset
reset_enter:
    ld ($e790),a
reset:
    ld ($e7a3),a
    ret
