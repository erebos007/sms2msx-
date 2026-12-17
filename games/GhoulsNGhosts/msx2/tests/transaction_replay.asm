; Private-capture replay of real painter command prefixes, no game assets in ROM.
; Harness supplies 12 or 13 relocated descriptors at C400 and VRAM seed via debugger.
; Not a game executable. Stream >4 commands, explicitly seal, publish in VBlank.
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
    xor a
    ld ($c101),a
    ld ($c102),a
    ld ($c103),a
    ld ($c104),a
    ld ($c105),a
    ld ($c106),a
    ld ($c107),a
    ld a,$a5
    ld ($c100),a
ready:
    ld a,($c101)
    or a
    jr z,ready
measure_start:
    ; Front R2, R5, R18 set at initialisation by harness, choose hidden page.
    ld a,($c110)
    xor 1
    rrca
    rrca
    rrca
    or $1f
    ld b,a
    ; Bitmap-only replay: keep the original GNG SAT and patterns live.
    ld c,$3f
    ld a,($c111)
    ld d,a
    xor a
    call vdpt_begin
    or a
    jp nz,fail
    ld hl,$c400
    ld (cursor),hl
    ; First batch of four. Drain intentionally before seal to test open state.
    ld b,4
first_batch:
    push bc
    call produce
    or a
    jp nz,fail
    pop bc
    djnz first_batch
loop:
    ; Consume VBlank edges without blocking on CE; poll one command per turn.
    in a,($99)
    rlca
    call c,tick
    ld a,(vdpt_state)
    cp 2
    jr z,loop
    call vdpt_poll
    ld a,($c103)
    cp 4
    jr nz,stream_more
    ld a,(vdpq_count)
    or a
    jr nz,work
    ; A drained but unsealed job must NOT become ready.
    call vdpq_poll
    or a
    jr nz,work
    call vdpt_poll
    cp 1
    jp nz,fail
    ld a,1
    ld ($c105),a
unsealed_drained:
    call produce
    jr work
stream_more:
    ld hl,$c112
    cp (hl)
    jr z,work
    call produce
    cp 1
    jr z,work
    or a
    jp nz,fail
    ld a,($c103)
    ld hl,$c112
    cp (hl)
    jr nz,work
    call vdpt_seal
    or a
    jp nz,fail
work:
    ; A bounded synthetic CPU workload between command services.
    ld hl,($c106)
    ld b,64
inner:
    inc hl
    djnz inner
    ld ($c106),hl
    jr loop
tick:
    ld hl,$c104
    inc (hl)
    xor a
    call vdpt_publish
    cp 1
    ret nz
    ld a,$5a
    ld ($c102),a
hold:
    jr hold
fail:
    ld a,$ff
    ld ($c102),a
    jr hold
produce:
    ld hl,(cursor)
    call vdpq_enqueue
    or a
    ret nz
    ld hl,(cursor)
    ld de,15
    add hl,de
    ld (cursor),hl
    ld hl,$c103
    inc (hl)
    xor a
    ret
registers:
    defb 6,$80,$62,$81,$5f,$82,$ff,$83,3,$84,$37,$85,8,$86,0,$87
    defb $28,$88,0,$89,0,$8a,0,$8b,0,$8e,0,$8f,0,$92,0,$97
registers_end:
defc cursor=$c108
defc VDPQ_BASE=$c200
defc VDPT_BASE=$c250
include "src/backend/msx2/vdp_command_queue.inc"
include "src/backend/msx2/vdp_transaction.inc"
    defs $4000-($-start),$ff
