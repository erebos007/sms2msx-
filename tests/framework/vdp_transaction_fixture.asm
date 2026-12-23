; Independent SCREEN5 transaction fixture: CPU simulation paced by S0 VBlank.
; VRAM page1 = clean terrain; page2/page3 = display and staging.
; Page0: two SAT/SCT tables (1800/1A00, 1C00/1E00), patterns 4000,
; transparent actor atlas at Y=192 (6000). No foreign VDP writer.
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
    ld hl,$c100
    ld de,$c101
    ld bc,31
    ld (hl),0
    ldir
    ld a,2
    ld (front),a
    ld a,32
    ld (old_page2_x),a
    ld (old_page3_x),a
    call vdpt_init
    ld a,$a5
    ld ($c100),a
ready:
    ld a,($c101)
    or a
    jr z,ready
    in a,($99)
loop:
    ; Poll S0 once, simulation is independent of CE.
    in a,($99)
    rlca
    call c,tick
    ld a,(ticks)
    cp 120
    jp nc,done
    call vdpt_poll
    ld a,(vdpt_state)
    or a
    jr nz,loop
    ld a,(ticks)
    cp 116
    jr nc,loop
    or a
    jr z,loop
    ld hl,last_requested
    cp (hl)
    jr z,loop
    call build_job
    jr loop
tick:
    ld hl,ticks
    inc (hl)
    ld a,(hl)
    ; Epoch changes several times during active compositions.
    and 7
    jr nz,no_mutation
    ld hl,revision
    inc (hl)
no_mutation:
    ld a,(revision)
    call vdpt_publish
    cp 1
    jr nz,tick_done
    ld a,(front)
    xor 1
    ld (front),a
    ld a,(snapshot)
    ld (shown),a
tick_done:
    ret
build_job:
    ld a,(ticks)
    ld (last_requested),a
    ld (snapshot),a
    ; Snapshot X moves 1px/tick, all positions inside dirty strip.
    and 127
    add a,32
    ld (actor_x),a
    ld a,(front)
    xor 1
    ld (back),a
    ; R2 selects bitmap page; R5 switches complete hidden SAT/SCT.
    rrca
    rrca
    rrca
    or $1f
    ld b,a
    ld a,(back)
    and 1
    rlca
    rlca
    rlca
    xor $37
    ld c,a
    ld a,(snapshot)
    and 15
    ld d,a
    ld a,(revision)
    call vdpt_begin
    or a
    jp nz,fail
    ; Stage sprite in the table NOT referenced by R5. CE is idle.
    ld a,(back)
    and 1
    rlca
    rlca
    add a,$5a
    ld b,a
    xor a
    out ($99),a
    ld a,b
    out ($99),a
    ld a,79
    out ($98),a
    ld a,(actor_x)
    out ($98),a
    xor a
    out ($98),a
    out ($98),a
    ld a,$d8
    out ($98),a
    ; Four immutable queued commands. Source stays clean and atlas immutable.
    ld hl,descs
    ld de,command
    ld bc,60
    ldir
    ld a,(back)
    ld (command+7),a
    ld (command+22),a
    ld (command+37),a
    ld (command+52),a
IFDEF DIRTY
    ; Hidden page retains the last completed composition even if discarded.
    ; Restore only its old actor rectangle, aligned for HMMM.
    and 1
    ld e,a
    ld d,0
    ld hl,old_page2_x
    add hl,de
    ld a,(hl)
    and $fe
    ld (command),a
    ld (command+4),a
    ld a,(actor_x)
    ld (hl),a
ENDIF
    ld a,(revision)
    and 1
    add a,9
    ld (command+27),a
    ld (command+57),a
    ld a,(actor_x)
    ld (command+34),a
    ld hl,command
    ld b,4
queue_loop:
    push bc
    push hl
    call vdpq_enqueue
    or a
    jp nz,fail
    pop hl
    ld de,15
    add hl,de
    pop bc
    djnz queue_loop
    call vdpt_seal
    or a
    jp nz,fail
job_staged:
    ret
done:
    ld a,$5a
    ld ($c102),a
hold:
    jr hold
fail:
    ld a,$ff
    ld ($c102),a
    jr hold
registers:
    defb 6,$80,$62,$81,$5f,$82,$ff,$83,3,$84,$37,$85,8,$86,0,$87
    defb $28,$88,0,$89,0,$8a,0,$8b,0,$8e,0,$8f,0,$92,0,$97
registers_end:
; Erase all old overlays in this dirty strip, restore mutation, compose actor,
; and apply a second mutation outside the strip. Only hidden page written.
descs:
IFDEF DIRTY
    defw 32,328,32,72,34,32
ELSE
    defw 0,320,0,64,256,64
ENDIF
    defb 0,0,$d0
    defw 0,0,96,80,32,16
    defb 9,0,$80
    defw 0,192,32,72,32,32
    defb 0,0,$98
    defw 0,0,16,144,16,16
    defb 9,0,$80
defc ticks=$c103
defc revision=$c104
defc front=$c105
defc back=$c106
defc snapshot=$c107
defc actor_x=$c108
defc shown=$c109
defc last_requested=$c10a
defc old_page2_x=$c10b
defc old_page3_x=$c10c
defc VDPQ_BASE=$c200
defc VDPT_BASE=$c250
defc command=$c260
include "src/backend/msx2/vdp_command_queue.inc"
include "src/backend/msx2/vdp_transaction.inc"
    defs $4000-($-start),$ff
