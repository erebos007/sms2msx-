; FIFO of complete V9938 R32..46 descriptors. Caller owns the VDP and
; supplies a page-aligned RAM buffer, a byte offset, and a CE fence.
; All descriptors retain submission order. A full queue is drained;
; flush before switching ownership or exposing the destination page.
; VDPQ_CAPACITY is a multiple of 15, at most 240 bytes.
; reset/enqueue/flush clobber AF; enqueue preserves DE, flush clobbers
; BC/DE/HL. Flush submits the last command without waiting for it.
vdpq_reset:
    xor a
    ld (VDPQ_END),a
    ret
vdpq_enqueue:
    ld (VDPQ_DESCRIPTOR+14),a
IFDEF VDPQ_EAGER
    ; An idle engine can consume the first descriptor immediately. Leave
    ; subsequent descriptors queued only while CE prevents submission.
    ld a,(VDPQ_END)
    or a
    jr nz,vdpq_collect
    ld a,2
    out ($99),a
    ld a,$8f
    out ($99),a
    in a,($99)
    rra
    ld a,0
    out ($99),a
    ld a,$8f
    out ($99),a
    jr c,vdpq_collect
    ld a,(VDPQ_DESCRIPTOR+14)
    jp VDPQ_SEND
vdpq_collect:
ENDIF
    push de
    ld a,(VDPQ_END)
    ld e,a
    ld d,VDPQ_BUFFER/256
    ld hl,VDPQ_DESCRIPTOR
    ld bc,15
    ldir
    ld a,e
    ld (VDPQ_END),a
    cp VDPQ_CAPACITY
    call z,vdpq_flush
    pop de
    ret
vdpq_flush:
    ld a,(VDPQ_END)
    or a
    ret z
    ld e,a
    ld hl,VDPQ_BUFFER
vdpq_next:
    call VDPQ_WAIT
vdpq_issue:
    ld a,32
    out ($99),a
    ld a,$91
    out ($99),a
    ld bc,$0f9b
    rept 15
    outi
    endr
    ld a,l
    cp e
    jr nz,vdpq_next
    xor a
    ld (VDPQ_END),a
    ret
