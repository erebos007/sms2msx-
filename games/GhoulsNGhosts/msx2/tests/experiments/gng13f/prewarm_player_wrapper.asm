org $bf80
; Entered by paint_sat with logical bank33. The bitmap painter may reuse
; FB00, so the prewarm worker touches only the inactive pattern bank.
    ld a,($e7a3)
    bit 1,a
    jr nz,draw_now
    ld a,($c031)
    dec a
    jr z,draw_now
    ld a,($c317)
    ld hl,$e78d
    cp (hl)
    jr nz,check_ce
    ld a,($c048)
    cp 63
    jr c,draw_now
check_ce:
    call $ff45
    jr z,draw_now
    ld a,65
    ld ($7000),a
    call PREWARM_PLAYER
    ld a,66
    ld ($7000),a
draw_now:
    jp $a4b6
