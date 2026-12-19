; Keep the SMS transfer flags stable throughout one general-mode
; simulation tick. Physical IRQ still runs input, audio and presentation.
org $7fab

stamp_tick:
    push af
    ld a,($e74b)
    cp 2
    sbc a,a
    cpl
    ld ($e774),a
    pop af
    jp $766f

irq_service:
    ld a,($e74b)
    cp 2
    jp c,$0684
    ld a,($e774)
    or a
    ret nz
    jp $0684

service_skip:
    ld a,($e774)
    or a
    jp z,$06a0
    ; Keep the gate asserted between ticks as well. A physical IRQ
    ; immediately after this service must not consume the next row.
    push bc
    push de
    push hl
    push ix
    push iy
    ld a,1
    ld ($c143),a
    call $0684
    xor a
    ld ($c143),a
    pop iy
    pop ix
    pop hl
    pop de
    pop bc
IFDEF EXTRA_C800
    jp $06a0
ELSE
    ret
ENDIF
