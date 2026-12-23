; Experimental GNG13F. Actual painter scan-stage FIFO, exclusive under DI.
; Reuse FB00..FB42 only after admission and before sprites16.
; No queue survives painter return. Previous external CE may still be busy.
org $aa00
defc VDPQ_BASE=$fb00
q_begin:
    ld ($e7a7),a
    ; Empty private software queue; do not touch an in-flight foreign command.
    xor a
    ld ($fb00),a
    ld ($fb01),a
    ld ($fb02),a
IFDEF TAIL
    ld ($e7a3),a
ENDIF
    jp $a549
q_filter:
    ld a,2
    jr q_begin
q_send:
    ld ($e7a0),a
IFDEF DIRECT
    ld a,(vdpq_count)
    or a
    jr nz,q_pending
    call $ff45
    jp z,$a421
    push de
    jr q_retry
q_pending:
    push de
    call vdpq_poll
ELSE
    push de
ENDIF
q_retry:
    ld hl,$e792
    call vdpq_enqueue
    or a
    jr z,q_accept
    ; Only D0 and 98 are produced by the scan. Full -> backpressure.
    call $a406
    call vdpq_poll
    jr q_retry
q_accept:
IFNDEF DIRECT
    call vdpq_poll
ENDIF
    pop de
    ret
IFDEF ADVANCE
q_advance:
    ld a,(vdpq_count)
    or a
    jr z,q_advance_test
    push hl
    push de
    call vdpq_poll
    pop de
    pop hl
q_advance_test:
    ld a,l
    cp $c0
    jp c,$a555
    jp q_done
ENDIF
q_done:
    ld a,$d0
    ld (de),a
    ld a,(vdpq_count)
    or a
    ret z
    push bc
    push de
    push hl
q_drain:
IFDEF TAIL
    ld a,(vdpq_count)
    cp 1
    jr z,q_defer
ENDIF
    call $a406
    call vdpq_poll
    ld a,(vdpq_count)
    or a
    jr nz,q_drain
    jr q_finish
IFDEF TAIL
q_defer:
    ; Snapshot the final descriptor out of FB00 scratch before SAT writes.
    ld a,(vdpq_read)
    ld e,a
    ld d,0
    ld hl,vdpq_data
    add hl,de
    ld de,$e792
    ld bc,15
    ldir
    xor a
    ld (vdpq_count),a
    inc a
    ld ($e7a3),a
ENDIF
q_finish:
    pop hl
    pop de
    pop bc
    ret
; Scan HUD only; synchronous commit_hud retains original draw_cell.
q_draw_cell:
    ld ($e798),a
    ld a,($e7a4)
    ld ($e799),a
    ld a,c
    ld ($e796),a
    ld hl,992
    ld ($e794),hl
    ld a,b
    sub $2c
    add a,a
    add a,a
    add a,32
    ld ($e792),a
    ld a,8
    ld ($e79a),a
    ld a,$98
    jp q_send
IFDEF TAIL
q_tail:
    xor a
    ld ($e7a3),a
    ld a,($e7a0)
    jp $a41b
ENDIF
include "vdp_command_queue.inc"
