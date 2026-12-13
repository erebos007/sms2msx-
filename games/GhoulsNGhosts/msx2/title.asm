; Executed in bank 30 with display blanked. Page 2 is independent of the
; SCREEN 4 tables and the interrupt's writes to the sprite attribute table.
org $8000
    ld hl,worker
    ld de,$fc00
    ld bc,worker_end-worker
    ldir
    ld hl,video
    ld bc,$0c99
    otir
    xor a
    out ($99),a
    ld a,$40
    out ($99),a
    ld de,$8200
    ld a,24
row:
    push af
    ld c,0
scan:
    push de
    ld b,32
tile:
    ld a,(de)
    inc de
    ld l,a
    ld a,(de)
    inc de
    ld h,a
    ld a,l
    or c
    ld l,a
    push bc
    ld bc,$0498
    otir
    pop bc
    djnz tile
    pop de
    ld a,c
    add a,4
    ld c,a
    cp 32
    jr c,scan
    ld hl,64
    add hl,de
    ex de,hl
    pop af
    dec a
    jr nz,row
    xor a
    out ($99),a
    ld a,$8e
    out ($99),a
    ld a,1
    ld ($e784),a
    xor a
    ld ($e785),a
    ld hl,backup
    jp $fc06
video:
    defb $2a,$88,6,$80,$5f,$82,0,$92,0,$97,4,$8e
backup:
    defw 0,640,0,712,256,8
    defb 0,0,$d0
worker:
    phase $fc00
    jp cycle
    jp leave
    jp issue
cycle:
    xor a
    out ($99),a
    ld a,$90
    out ($99),a
    ld hl,$c2d0
    ld b,13
next:
    ld a,(hl)
    inc hl
    call emit
    djnz next
    ld a,($c2cf)
    call emit
    ld a,($c2ce)
    call emit
    ld a,($c2df)
    call emit
    ; BAB3 alternates the prompt every 32 ticks of the SMS title.
    ld a,($c049)
    and 32
    ld hl,$e785
    cp (hl)
    ret z
    ld (hl),a
    or a
    ld a,200
    jr z,visible
    ld a,136
visible:
    ld (copy+2),a
    ld hl,copy
issue:
    ld a,32
    out ($99),a
    ld a,$91
    out ($99),a
    ld bc,$0f9b
    otir
    ret
copy:
    defw 0,712,0,640,256,8
    defb 0,0,$d0
emit:
    and 63
    ld d,$f7
    ld e,a
    ld a,(de)
    out ($9a),a
    inc d
    ld a,(de)
    out ($9a),a
    ret
leave:
    xor a
    ld ($e784),a
    dec a
    ld ($e750),a
    ld hl,restore
    ld bc,$0699
    otir
    ret
restore:
    defb 4,$80,6,$82,$20,$88
    dephase
worker_end:
