org $9f00
fire_inks:
    ld a,($c2db)
    cp 15
    ld a,5
    jr z,fire_tint_ready
    ld a,($c2db)
    cp 3
    ld a,8
    jr z,fire_tint_ready
    ld a,6
fire_tint_ready:
    push de
    ld d,a
fire_line:
    ld a,(hl)
    inc hl
    cp 5
    jr z,fire_tint
    cp 6
    jr z,fire_tint
    cp 8
    jr nz,fire_out
fire_tint:
    ld a,d
fire_out:
    out ($98),a
    djnz fire_line
    pop de
    ret
