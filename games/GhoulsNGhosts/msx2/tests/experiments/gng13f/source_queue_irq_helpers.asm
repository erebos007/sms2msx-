; Lower RAM: old Sega VDP writes at 037F..0398 are bypassed by
; the port's unconditional JP 0399 at 037C.
org $037f

normal_ready:
    ld a,($e774)
    or a
    ret z
    ld a,2
    ld ($e774),a
    ret

finish_normal:
    ld a,($e774)
    cp 2
    jp z,SERVICE_SKIP
    or a
    ret nz
    jp $06a0
