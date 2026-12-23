defc CASE=$c000
defc CASEPTR=$c002
defc PIECES=$c004
defc CMDPTR=$c005
defc RESULT=$c007
defc COMMAND=$c010
defc POLLS=$c020
org $4000
defb "AB"
defw start,0,0,0
defs 6,0
start:
    ld a,5
    call $005f
    di
    ld sp,$f000
    ; Explicitly non-interlaced, 212 line mode inherited from BIOS.
    ld a,$40
    out ($99),a
    ld a,$81
    out ($99),a ; display on, IRQ disabled
    xor a
    ld (CASE),a
    ld (CASE+1),a
    ld a,$a5
    ld (BBASE-1),a
    ld (BBASE+BLIT_SIZE),a
    ld hl,cases
    ld (CASEPTR),hl
case_loop:
case_marker:
    nop
    ld hl,(CASEPTR)
    call blit_plan
    ld (RESULT),a
    ld (PIECES),a
    ld (CMDPTR),hl
plan_marker:
    nop
    ld a,(PIECES)
    or a
    jr z,case_end
command_loop:
    ld hl,(CMDPTR)
    ld de,COMMAND
    ld bc,15
    ldir
    ld (CMDPTR),hl
    ld hl,0
    ld (POLLS),hl
before_marker:
    nop
    ld a,32
    out ($99),a
    ld a,$91
    out ($99),a
    ld hl,COMMAND
    ld bc,$0f9b
    otir
submit_marker:
    nop
poll:
    ld hl,(POLLS)
    inc hl
    ld (POLLS),hl
    ld a,2
    out ($99),a
    ld a,$8f
    out ($99),a
    in a,($99)
    rra
    jr c,poll
    xor a
    out ($99),a
    ld a,$8f
    out ($99),a
complete_marker:
    nop
    ld hl,PIECES
    dec (hl)
    jr nz,command_loop
case_end:
final_marker:
    nop
    ld hl,(CASEPTR)
    ld de,13
    add hl,de
    ld (CASEPTR),hl
    ld hl,(CASE)
    inc hl
    ld (CASE),hl
    ld de,CASECOUNT
    or a
    sbc hl,de
    jr nz,case_loop
done_marker:
    jr done_marker
include "blit.asm"
include "cases.inc"
defs $8000-$,0
