; Experimental cooperative V9938 FIFO, 4 entries of 15 register bytes.
; Define VDPQ_BASE to 67 exclusively owned RAM bytes; no I/O in enqueue.
; Caller owns VDP (interrupts serialized); only autonomous rectangle commands.
; Init only with CE=0 and no outstanding transaction. Count excludes in-flight.
; Source descriptor must not overlap queue storage; caller validates parameters.
; No conflicting CPU VRAM transfer, command or mode change; R18 only at CE=0.
; This service selects S#0 on return (caller enters with S#0 selected).
; Enqueue HL=descriptor R32..46, A=0 OK / 1 full / 2 unsupported.
; Poll A=0 drained (CE=0), 1 busy, 2 issued; never spins on CE.
; AF, BC, DE, HL scratch. A=0 from init. No blocking flush in this API.
defc vdpq_read = VDPQ_BASE
defc vdpq_write = VDPQ_BASE+1
defc vdpq_count = VDPQ_BASE+2
defc vdpq_data = VDPQ_BASE+3
vdpq_init:
    xor a
    ld (vdpq_read),a
    ld (vdpq_write),a
    ld (vdpq_count),a
    ret
vdpq_enqueue:
    push hl
    ld de,14
    add hl,de
    ld a,(hl)
    and $f0
    pop hl
    cp $80
    jr z,vdpq_supported
    cp $90
    jr z,vdpq_supported
    cp $c0
    jr z,vdpq_supported
    cp $d0
    jr z,vdpq_supported
    ld a,2
    ret
vdpq_supported:
    ld a,(vdpq_count)
    cp 4
    jr c,vdpq_room
    ld a,1
    ret
vdpq_room:
    ld a,(vdpq_write)
    ld e,a
    ld d,0
    push hl
    ld hl,vdpq_data
    add hl,de
    ex de,hl
    pop hl
    ld bc,15
    ldir
    ld a,(vdpq_write)
    add a,16
    and $30
    ld (vdpq_write),a
    ld hl,vdpq_count
    inc (hl)
    xor a
    ret
vdpq_poll:
    ; S#2.CE, restore S#0 before returning or submitting.
    ld a,2
    out ($99),a
    ld a,$8f
    out ($99),a
    in a,($99)
    and 1
    ld b,a
    xor a
    out ($99),a
    ld a,$8f
    out ($99),a
    ld a,b
    or a
    ret nz
    ld a,(vdpq_count)
    or a
    ret z
    ld a,(vdpq_read)
    ld e,a
    ld d,0
    ld hl,vdpq_data
    add hl,de
vdpq_issue:
    ld a,32
    out ($99),a
    ld a,$91
    out ($99),a
    ld bc,$0f9b
    otir
    ld a,(vdpq_read)
    add a,16
    and $30
    ld (vdpq_read),a
    ld hl,vdpq_count
    dec (hl)
    ld a,2
    ret
