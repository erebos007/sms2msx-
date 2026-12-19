org $ac80
defc VDPQ_BUFFER=$fb00
defc VDPQ_END=$fb7f
IFNDEF VDPQ_CAPACITY
defc VDPQ_CAPACITY=120
ENDIF
defc VDPQ_SEND=$a41b
defc VDPQ_WAIT=$a406
defc VDPQ_DESCRIPTOR=$e792
include "src/backend/msx2/vdp_descriptor_queue.inc"

; The SAT shadow is scratch after actor admission, before SAT generation.
queue_scan:
    call vdpq_reset
    ld a,($e761)
    ld ($e7a4),a
    ret
queue_done:
    push de
    call vdpq_flush
    pop de
    ld a,$d0
    ld (de),a
    ret
queue_hud:
    push af
    push bc
    push de
    push hl
    call vdpq_flush
    pop hl
    pop de
    pop bc
    pop af
    jp $a7b3
