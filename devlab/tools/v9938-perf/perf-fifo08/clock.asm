; Native line-IRQ timing fixture (original synthetic PSG events).
IFNDEF LINE
defc LINE=0
ENDIF
IFNDEF LIMIT
defc LIMIT=16
ENDIF
IFNDEF WORK_COUNT
defc WORK_COUNT=1000
ENDIF
defc FRAME=$c000
defc TICKS=$c002
defc INDEX=$c004
defc NEXTLINE=$c006
defc WORK=$c007
defc LAST=$c008
defc ACTIVE=$c00a
defc HEIGHT=$c00b
defc COLOUR=$c00c
defc SUB=$c00d
defc COMPLETE=$c00f
defc SCROLLVAL=$c011
defc QUOTAIDX=$c012
defc LASTTICKS=$c014
defc FAULTS=$c016
defc ARMED=$c018
defc EXPECTED=$c019
defc OBSERVED=$c01a
defc INJECTED=$c01b
defc MUTECLOCK=$c01c
defc DROPFLAG=$c01d
defc DEFERRED=$c01e
defc CMD=$c020
defc PRODUCED=$c030
defc TARGET=$c031
defc HEAD=$c032
defc TAIL=$c033
defc COUNT=$c034
defc MAXCOUNT=$c035
defc FULLWAITS=$c036
defc POLLS=$c038
defc IDLESLICES=$c03a
defc QUEUE=$c040
defc TOTAL=84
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
    ld hl,FRAME
    ld de,FRAME+1
    ld bc,95
    ld (hl),a
    ldir
    ; IM2 vector table for all possible vector bytes.
    ld hl,$e000
    ld de,$e001
    ld bc,256
    ld (hl),$e2
    ldir
    ld a,$c3
    ld ($e2e2),a
    ld hl,irq
    ld ($e2e3),hl
    ld a,$e0
    ld i,a
    im 2
    ; Initialization owns display registers, R23=0.
    xor a
    out ($99),a
    ld a,$97
    out ($99),a
    ld a,LINE
    call set_line
    ; Clear any pending S1 and S0 before enabling the line IRQ.
    call read_s1
    in a,($99)
    ld a,$06 ; line IRQ armed at first VBlank
    out ($99),a
    ld a,$80
    out ($99),a
IFDEF STRESS
    ld hl,template
    ld de,CMD
    ld bc,11
    ldir
ENDIF
start_marker:
    nop
    ei
main:
    ; Single CPU producer/consumer. ISR owns only clock/scroll, never queue.
    ld a,(FRAME)
    ld b,a
    ld a,(LAST)
    cp b
    jr z,same_frame
    inc a
    ld (LAST),a
    ld a,(TARGET)
    add a,BURST
    cp TOTAL
    jr c,target_ok
    ld a,TOTAL
target_ok:
    ld (TARGET),a
IFDEF FRAME_PUMP
    call pump
ENDIF
    jp main
same_frame:
IFNDEF FRAME_PUMP
    call pump
ENDIF
    ld a,(PRODUCED)
    cp TOTAL
    jr nz,produce_check
    ld a,(COMPLETE)
    cp TOTAL
    jp z,done
produce_check:
    ld a,(TARGET)
    ld b,a
    ld a,(PRODUCED)
    cp b
    jr z,wait_work
    ld a,(COUNT)
    cp CAPACITY
    jr nz,produce
    ld hl,(FULLWAITS)
    inc hl
    ld (FULLWAITS),hl
full_marker:
    nop
    jr wait_work
produce:
    ld a,(PRODUCED)
    inc a
    ld (PRODUCED),a
    ld b,a
    ld a,(TAIL)
    ld e,a
    ld d,0
    ld hl,QUEUE
    add hl,de
    ld (hl),b
    inc a
    and CAPACITY-1
    ld (TAIL),a
    ld hl,COUNT
    inc (hl)
    ld a,(hl)
    ld hl,MAXCOUNT
    cp (hl)
    jr c,queued
    ld (hl),a
queued:
enqueue_marker:
    nop
    ld bc,WORK_COUNT
work_loop:
    dec bc
    ld a,b
    or c
    jr z,work_done
IFDEF SLICED
    ld a,c
    and 63
    jr nz,work_loop
    push bc
    call pump
    pop bc
ENDIF
    jr work_loop
work_done:
    jp main
wait_work:
IFNDEF FRAME_PUMP
    ; Poll continuously only with queued work behind an in-flight command.
    ld a,(COUNT)
    or a
    jr z,wait_irq
IFDEF PACED
    ; Independent background work proxy, IRQ enabled.
    ld bc,IDLE_WORK
idle_work:
    dec bc
    ld a,b
    or c
    jr nz,idle_work
    ld hl,(IDLESLICES)
    inc hl
    ld (IDLESLICES),hl
ENDIF
    jp main
wait_irq:
ENDIF
    halt
    jp main
done:
    di
    jr done

pump:
    ld a,(ACTIVE)
    or a
    jr z,pump_next
    call poll_ce
    ret c
    call complete_cmd
pump_next:
    ld a,(COUNT)
    or a
    ret z
    ld a,(HEAD)
    ld e,a
    ld d,0
    ld hl,QUEUE
    add hl,de
    ld b,(hl)
    inc a
    and CAPACITY-1
    ld (HEAD),a
    ld hl,COUNT
    dec (hl)
    ld a,b
    ld (SUB),a
    ; FIFO stores actual descriptor ID; deterministic expansion.
    and 3
    ld a,8
    jr z,stress_height
    ld a,64
stress_height:
    ld (HEIGHT),a
    ld (CMD+6),a
    ld a,b
    ld (COLOUR),a
    ld (CMD+8),a
    di
    ld a,36
    out ($99),a
    ld a,$91
    out ($99),a
    ld hl,CMD
    ld bc,$0b9b
    otir
    ld a,1
    ld (ACTIVE),a
    ei
submit_marker:
    nop
    ret
poll_ce:
    ld hl,(POLLS)
    inc hl
    ld (POLLS),hl
    di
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
    ei
    ret
complete_cmd:
    xor a
    ld (ACTIVE),a
    ld hl,(COMPLETE)
    inc hl
    ld (COMPLETE),hl
cmd_marker:
    nop
    ret
template:
    defw 0,256,256,0
    defb 0,0,$c0

set_line:
    ld (NEXTLINE),a
IFDEF SCROLL
    ld b,a
    ld a,(SCROLLVAL)
    add a,b
ENDIF
    out ($99),a
    ld a,$93
    out ($99),a
    ret

read_s1:
    ld a,1
    out ($99),a
    ld a,$8f
    out ($99),a
    in a,($99)
    push af
    xor a
    out ($99),a
    ld a,$8f
    out ($99),a
    pop af
    ret

irq:
    push af
    push bc
    push de
    push hl
    ; Both sources acknowledged, neither event inferred from the other.
    in a,($99)
    ld b,a
    call read_s1
    ld c,a
    bit 7,b
    jp z,no_frame
    ld hl,(FRAME)
    inc hl
    ld (FRAME),hl
frame_marker:
    nop
    ; Scroll changes only in VBlank. Keep R19 corrected for R23.
    ld a,(SCROLLVAL)
    add a,7
    ld (SCROLLVAL),a
    out ($99),a
    ld a,$97
    out ($99),a
    ld a,(ARMED)
    or a
    jr z,first_anchor
quota_begin:
    nop
IFNDEF NO_MONITOR
    call check_quota
    jr c,frame_rearmed
ENDIF
quota_end:
    nop
    ld a,(NEXTLINE)
    call set_line
    jr frame_rearmed
first_anchor:
    call arm_clock
frame_rearmed:
IFDEF MASK_SOURCE
    ld hl,(FRAME)
    ld de,100
    or a
    sbc hl,de
    jr z,inject_mask
    ld hl,(FRAME)
    ld de,300
    or a
    sbc hl,de
    jr nz,no_mask
inject_mask:
    ld a,1
    ld (MUTECLOCK),a
    ld a,$06
    out ($99),a
    ld a,$80
    out ($99),a
    ld hl,INJECTED
    inc (hl)
inject_marker:
    nop
    res 0,c
no_mask:
ENDIF
no_frame:
    bit 0,c
    jp z,no_line
    ld a,(MUTECLOCK)
    or a
    jp nz,no_line
IFDEF DROP_ONCE
    ld hl,(TICKS)
    ld de,100
    or a
    sbc hl,de
    jr nz,not_drop
    ld a,(DROPFLAG)
    or a
    jr nz,not_drop
    inc a
    ld (DROPFLAG),a
    ld hl,INJECTED
    inc (hl)
drop_marker:
    nop
    jp no_line
not_drop:
ENDIF
    ld hl,(TICKS)
    inc hl
    ld (TICKS),hl
    ; Synthetic six-register producer: deterministic data, no existing music.
    ld a,0
    out ($a0),a
    ld a,l
    out ($a1),a
    ld a,2
    out ($a0),a
    ld a,l
    xor $55
    out ($a1),a
    ld a,4
    out ($a0),a
    ld a,l
    add a,37
    out ($a1),a
    ld a,8
    out ($a0),a
    ld a,l
    and 15
    out ($a1),a
    ld a,9
    out ($a0),a
    ld a,l
    add a,4
    and 15
    out ($a1),a
    ld a,10
    out ($a0),a
    ld a,l
    add a,8
    and 15
    out ($a1),a
line_marker:
    nop
    ld hl,(INDEX)
    inc hl
    ld de,313
    or a
    sbc hl,de
    jr z,wrap_index
    add hl,de
    jr index_ok
wrap_index:
    ld hl,0
index_ok:
    ld (INDEX),hl
    ld de,schedule
    add hl,de
    ld a,(hl)
    call set_line
no_line:
    pop hl
    pop de
    pop bc
    pop af
irq_end:
    ei
    reti

; Independent VBlank quota, not derived from progress of the line IRQ.
; Returns carry set after rearm. C holds S1 captured on entry.
check_quota:
    ld hl,(QUOTAIDX)
    ld de,quota
    add hl,de
    ld a,(hl)
    ld (EXPECTED),a
    ld hl,(TICKS)
    ld de,(LASTTICKS)
    or a
    sbc hl,de
    ld a,l
    ld (OBSERVED),a
    ld a,h
    or a
    jr nz,quota_fault
    ld a,(EXPECTED)
    cp l
    jr nz,quota_fault
    ; A line flag at VBlank violates the guard contract.
    bit 0,c
    jr nz,quota_fault
    ld hl,(TICKS)
    ld (LASTTICKS),hl
    ld hl,(QUOTAIDX)
    inc hl
    ld de,262
    or a
    sbc hl,de
    jr z,quota_wrap
    add hl,de
    jr quota_save
quota_wrap:
    ld hl,0
quota_save:
    ld (QUOTAIDX),hl
    or a
    ret
quota_fault:
    ld hl,(FAULTS)
    inc hl
    ld (FAULTS),hl
fault_marker:
    nop
IFDEF DEFER_ALL
    jr defer_clock
ELSE
IFDEF DEFER_PENDING
    bit 0,c
    jr nz,defer_clock
ENDIF
ENDIF
    call arm_clock
    scf
    ret
defer_clock:
    ; The IRQ may be a late/coalesced VBlank. Do not anchor to it.
    ; Wait for next VBlank with line source disabled; no fake ticks.
    ld hl,DEFERRED
    inc (hl)
    xor a
    ld (ARMED),a
    ld a,1
    ld (MUTECLOCK),a
    ld a,$06
    out ($99),a
    ld a,$80
    out ($99),a
    res 0,c
defer_marker:
    nop
    scf
    ret

arm_clock:
    ; Preserve already-produced ticks; never invent or replay missed audio.
    xor a
    ld (MUTECLOCK),a
    ld hl,0
    ld (INDEX),hl
    ld (QUOTAIDX),hl
    ld hl,(TICKS)
    ld (LASTTICKS),hl
    xor a
    call set_line
    ld a,$16
    out ($99),a
    ld a,$80
    out ($99),a
    ld a,1
    ld (ARMED),a
    res 0,c
arm_marker:
    nop
    ret

include "quota.inc"
IFDEF SCHEDULE
IFDEF GUARDED
include "guarded.inc"
ELSE
IFDEF OPTIMIZED
include "optimized.inc"
ELSE
IFDEF NOMINAL
include "nominal.inc"
ELSE
include "nearest.inc"
ENDIF
ENDIF
ENDIF
ENDIF
defs $8000-$,0
