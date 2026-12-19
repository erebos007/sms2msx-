; Defer IRQ consumption of source transfer flags until a general-mode
; simulation tick finishes. Physical IRQ still runs input, audio and display.
; E774: 0=legacy, 1=logical tick active/already serviced, 2=ready for IRQ.
org $7fab

stamp_tick:
    push af
    ld a,($e74b)
    cp 2
    sbc a,a
    inc a
    ld ($e774),a
    pop af
    jp $766f

irq_service:
    ld a,($e774)
    or a
    jr z,physical_service
    dec a
    ret z
    ; The normal tick is complete. Service before the SAT and terrain
    ; presentation, then disallow another physical service this tick.
    ld ($e774),a
    ld ($c143),a
physical_service:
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
    ld ($e774),a
    ld ($c143),a
    call $0684
    xor a
    ld ($c143),a
    pop iy
    pop ix
    pop hl
    pop de
    pop bc
    ret
