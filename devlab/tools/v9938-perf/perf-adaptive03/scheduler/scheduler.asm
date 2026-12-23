; Independent V9938 command scheduler fixture.
; Queue capacity 4 pending commands + one active, serialized CPU/VDP ownership.
; Descriptor: Y, height, packed colour, pad. 256 px wide SCREEN5 HMMV.
defc RESULT=$c000
defc LOOPS=$c001
defc SUBMITTED=$c003
defc COMPLETED=$c004
defc HEAD=$c005
defc TAIL=$c006
defc COUNT=$c007
defc BUSY=$c008
defc MAXCOUNT=$c009
defc TMPY=$c00a
defc TMPH=$c00b
defc TMPC=$c00c
defc READBACK=$c00d
defc Q=$c020
defc CMD=$c040

org $4000
defb "AB"
defw start,0,0,0
defs 6,0
start:
    ld a,5
    call $005f
    di
    ld sp,$f000
    xor a
    ld hl,RESULT
    ld de,RESULT+1
    ld bc,$004f
    ld (hl),a
    ldir
    ; Initialize first 16 KiB, bank 0.
    out ($99),a
    ld a,$8e
    out ($99),a
    xor a
    out ($99),a
    ld a,$40
    out ($99),a
    ld de,$4000
clear:
    xor a
    out ($98),a
    dec de
    ld a,d
    or e
    jr nz,clear
    ld hl,template
    ld de,CMD
    ld bc,11
    ldir
    ld ix,fixtures
run:
    ld a,(ix+0)
    cp 255
    jp z,done
before_op:
    or a
    jr z,submit
    dec a
    jr z,work_op
    dec a
    jr z,fence_op
    dec a
    jr z,write_op
    ; op 4: CPU dependent read, cannot race queued VDP effects.
    call fence
    call select_bank_zero
    xor a
    out ($99),a
    out ($99),a
    rept 32
    nop
    endr
    in a,($98)
    ld (READBACK),a
    jr after_op
submit:
    ld a,(ix+1)
    ld (TMPY),a
    ld a,(ix+2)
    ld (TMPH),a
    ld a,(ix+3)
    ld (TMPC),a
    call enqueue
    jr after_op
work_op:
    ld l,(ix+1)
    ld h,(ix+2)
    ld (LOOPS),hl
    call independent_work
IFDEF QUEUED
    call pump
ENDIF
    jr after_op
fence_op:
    call fence
    jr after_op
write_op:
IFNDEF BROKEN_FENCE
    call fence
ENDIF
    call select_bank_zero
    xor a
    out ($99),a
    ld a,$40
    out ($99),a
    ld a,(ix+1)
    out ($98),a
    ; Diagnostic settlement margin before direct VRAM snapshot.
    rept 32
    nop
    endr
after_op:
    nop
    inc ix
    inc ix
    inc ix
    inc ix
    jp run
done:
    jr done

select_bank_zero:
    xor a
    out ($99),a
    ld a,$8e
    out ($99),a
    ret

enqueue:
    ld hl,SUBMITTED
    inc (hl)
IFDEF QUEUED
space:
    ld a,(COUNT)
    cp 4
    jr c,space_ok
    call wait_active
    call pump_next
    jr space
space_ok:
    ld a,(TAIL)
    add a,a
    add a,a
    add a,$20
    ld l,a
    ld h,$c0
    ld a,(TMPY)
    ld (hl),a
    inc l
    ld a,(TMPH)
    ld (hl),a
    inc l
    ld a,(TMPC)
    ld (hl),a
    ld a,(TAIL)
    inc a
    and 3
    ld (TAIL),a
    ld hl,COUNT
    inc (hl)
    ld a,(MAXCOUNT)
    cp (hl)
    jr nc,no_max_update
    ld a,(hl)
    ld (MAXCOUNT),a
no_max_update:
    jp pump
ELSE
    call copy_tmp
    call launch
    ld a,1
    ld (BUSY),a
    jp fence
ENDIF

copy_tmp:
    ld a,(TMPY)
    ld (CMD+2),a
    ld a,(TMPH)
    ld (CMD+6),a
    ld a,(TMPC)
    ld (CMD+8),a
    ret

; pump never spins: at most one status read and one command launch.
; Advance completion only when hardware actually reports CE=0.
pump:
    ld a,(BUSY)
    or a
    jr z,pump_next
    call read_ce
    ret c
    xor a
    ld (BUSY),a
    ld hl,COMPLETED
    inc (hl)
pump_next:
IFDEF QUEUED
    ld a,(COUNT)
    or a
    ret z
    ld a,(HEAD)
    add a,a
    add a,a
    add a,$20
    ld l,a
    ld h,$c0
    ld a,(hl)
    ld (CMD+2),a
    inc l
    ld a,(hl)
    ld (CMD+6),a
    inc l
    ld a,(hl)
    ld (CMD+8),a
    ld a,(HEAD)
    inc a
    and 3
    ld (HEAD),a
    ld hl,COUNT
    dec (hl)
    call launch
    ld a,1
    ld (BUSY),a
ENDIF
    ret

; Fence drains both active command and pending FIFO.
fence:
    ld a,(BUSY)
    ld hl,COUNT
    or (hl)
    ret z
    call wait_active
    call pump_next
    jr fence
; Blocking path selects status register once (fair baseline, also queue full/fence).
wait_active:
    ld a,(BUSY)
    or a
    ret z
    ld a,2
    out ($99),a
    ld a,$8f
    out ($99),a
wait_poll:
    in a,($99)
    rra
    jr c,wait_poll
    xor a
    out ($99),a
    ld a,$8f
    out ($99),a
    xor a
    ld (BUSY),a
    ld hl,COMPLETED
    inc (hl)
    ret
read_ce:
    ld a,2
    out ($99),a
    ld a,$8f
    out ($99),a
    in a,($99)
    rra
    push af
    xor a
    out ($99),a
    ld a,$8f
    out ($99),a
    pop af
    ret
launch:
    ld a,36
    out ($99),a
    ld a,$91
    out ($99),a
    ld hl,CMD
    ld bc,$0b9b
    otir
    ret
independent_work:
    ld bc,(LOOPS)
    ld a,b
    or c
    ret z
loop:
    ld a,(RESULT)
    inc a
    ld (RESULT),a
    dec bc
    ld a,b
    or c
    jr nz,loop
    ret
template:
    defw 0,0,256,0
    defb 0,0,$c0
include "fixture.inc"
fixture_end:
defs $8000-$,0
