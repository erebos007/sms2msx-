org $bf80
; Scope the opportunity to paint_sat. Only the first actual CE wait in
; this presentation can prepare player patterns, preserving painter regs.
    ld a,($e7a3)
IFDEF GNG_PLAYER_DOUBLE_CACHE
    and $f0
ELSE
    and $c0
ENDIF
    or 4
    ld ($e7a3),a
    jp $a4b6
wait_hook:
    ld a,2
    out ($99),a
    ld a,$8f
    out ($99),a
    in a,($99)
    rra
    jp nc,$a413
    ld a,($e7a3)
    and $0e
    cp 4
    jp nz,$a40e
    ld a,($e7a3)
    or 8
    ld ($e7a3),a
    ld a,($c031)
    dec a
    jp z,$a40e
    push hl
    ld a,($c317)
    ld hl,$e78d
    cp (hl)
    jr nz,prepare
    ld a,($c048)
    cp 63
    jr c,skip
prepare:
    xor a
    out ($99),a
    ld a,$8f
    out ($99),a
    push bc
    push de
    ld a,65
    ld ($7000),a
    call PREWARM_PLAYER
    ld a,66
    ld ($7000),a
    pop de
    pop bc
    pop hl
    jr wait_hook
skip:
    pop hl
    jp $a40e
