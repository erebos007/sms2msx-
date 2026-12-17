; Execute real GNG dirty-page plans. Test harness only, no game code/assets.
org $4000
start:
    defb 'A','B'
    defw entry
    defs 12
entry:
    di
    ld sp,$dfef
    ld hl,registers
    ld b,registers_end-registers
    ld c,$99
    otir
    call vdpt_init
    ld hl,0
    ld (ticks),hl
    ld a,2
    ld (front),a
    ld a,$a5
    ld ($c100),a
ready_job:
    ; Harness stages immutable CPU payload/commands into RAM (not VRAM).
    xor a
    ld (done),a
    ld hl,$c400
    ld (cursor),hl
    ld a,(target)
    rrca
    rrca
    rrca
    or $1f
    ld b,a
    ld c,$3f
    ld a,(fine)
    ld d,a
    xor a
    call vdpt_begin
    or a
    jp nz,fail
loop:
    in a,($99)
    rlca
    call c,tick
    ld a,(done)
    or a
    jp nz,job_done
    ld a,(vdpt_sealed)
    or a
    jr nz,sealed
    call vdpq_poll
    ld d,a
    ld hl,(cursor)
    ld a,(hl)
    or a
    jr z,seal_job
    cp 1
    jr z,upload
    cp 3
    jr z,refill
    cp 2
    jp nz,fail
    inc hl
    call vdpq_enqueue
    cp 1
    jr z,loop
    or a
    jp nz,fail
    ld hl,(cursor)
    ld de,16
    add hl,de
    ld (cursor),hl
    jr loop
refill:
    ; Refill a complete packet from the private harness; no VRAM writes.
    ld hl,$c400
    ld (cursor),hl
    jr loop
upload:
    ; A CPU upload may not pass a queued/in-flight command.
    ld a,d
    or a
    jr nz,loop
    inc hl
    ld a,(hl)
    out ($99),a
    ld a,$8e
    out ($99),a
    inc hl
    ld a,(hl)
    out ($99),a
    inc hl
    ld a,(hl)
    out ($99),a
    inc hl
    ld b,(hl)
    inc hl
    ld c,$98
    otir
    ld (cursor),hl
    jr loop
seal_job:
    call vdpt_seal
    or a
    jp nz,fail
sealed:
    call vdpt_poll
    jr loop
tick:
    ld hl,(ticks)
    inc hl
    ld (ticks),hl
    xor a
    call vdpt_publish
    cp 1
    ret nz
    ld a,(target)
    ld (front),a
    ld a,1
    ld (done),a
    ret
job_done:
    jp ready_job
fail:
    jr fail
registers:
    defb 6,$80,$62,$81,$5f,$82,$ff,$83,3,$84,$3f,$85,8,$86,0,$87
    defb $28,$88,0,$89,0,$8a,0,$8b,0,$8e,0,$8f,0,$92,0,$97
registers_end:
defc front=$c110
defc target=$c111
defc fine=$c112
defc done=$c113
defc cursor=$c114
defc ticks=$c116
defc VDPQ_BASE=$c200
defc VDPT_BASE=$c250
include "src/backend/msx2/vdp_command_queue.inc"
include "src/backend/msx2/vdp_transaction.inc"
    defs $4000-($-start),$ff
