org $ac80
; Mode transition owns the VDP. Drain a deferred general viewport before
; it can overwrite the next mode's VRAM, then reproduce wide_leave.
    ld a,($e74b)
    or a
    ret z
    ld a,($e76a)
    cp 2
    jr nz,leave_now
    call $a406
leave_now:
    xor a
    ld ($e76a),a
    ld ($e74b),a
IFDEF GNG_LOGICAL_QUEUE
    ld ($e774),a
ENDIF
    ld a,4
    out ($99),a
    ld a,$80
    out ($99),a
    ld a,6
    out ($99),a
    ld a,$82
    out ($99),a
    ret
