; Native line-IRQ timing fixture (original synthetic PSG events).
IFNDEF LINE
defc LINE=0
ENDIF
IFNDEF LIMIT
defc LIMIT=16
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
defc CMD=$c020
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
    ld bc,63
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
    ld a,$16 ; SCREEN5 R0 mode bits + IE1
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
IFDEF STRESS
    di
    ld hl,(FRAME)
    ld de,(LAST)
    or a
    sbc hl,de
    jr nz,new_frame
    ei
    halt
    jr main
new_frame:
    ld hl,(FRAME)
    ld (LAST),hl
    ld de,LIMIT
    or a
    sbc hl,de
    jr nc,finish
    ei
IFDEF BROKEN_LONG_DI
    ld a,(LAST)
    cp 10
    jr nz,stress_regular
    di
    ld bc,5500
long_mask:
    dec bc
    ld a,b
    or c
    jr nz,long_mask
    ei
stress_regular:
ENDIF
    ld a,(ACTIVE)
    or a
    jr z,stress_submit
    call poll_ce
    jr c,stress_work
    call complete_cmd
stress_submit:
    call submit_cmd
stress_work:
    ld bc,1000
work_loop:
    dec bc
    ld a,b
    or c
    jr nz,work_loop
    jr main
finish:
    ei
    ld a,(ACTIVE)
    or a
    jr z,finish_done
finish_poll:
    call poll_ce
    jr c,finish_poll
    call complete_cmd
finish_done:
    di
    jp done
ELSE
    halt
    di
    ld hl,(FRAME)
    ld de,LIMIT
    or a
    sbc hl,de
    jr nc,done
    ei
    jr main
ENDIF
done:
    jr done

IFDEF STRESS
submit_cmd:
    ld hl,(SUB)
    inc hl
    ld (SUB),hl
    ld a,l
    and 3
    ld a,8
    jr z,stress_height
    ld a,64
stress_height:
    ld (HEIGHT),a
    ld (CMD+6),a
    ld a,l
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
    ret
poll_ce:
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
ENDIF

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
    jr z,no_frame
    ld hl,(FRAME)
    inc hl
    ld (FRAME),hl
frame_marker:
    nop
IFDEF SCROLL
    ; Keep physical line deadline invariant under R23 scroll changes.
    ld a,(SCROLLVAL)
    add a,7
    ld (SCROLLVAL),a
    out ($99),a
    ld a,$97
    out ($99),a
IFNDEF BROKEN_SCROLL
    ld a,(NEXTLINE)
    call set_line
ENDIF
ENDIF
no_frame:
    bit 0,c
    jr z,no_line
    ld hl,(TICKS)
    inc hl
    ld (TICKS),hl
    ld a,8
    out ($a0),a
    ld a,l
    and 15
    out ($a1),a
line_marker:
    nop
IFDEF SCHEDULE
    ld hl,(INDEX)
    inc hl
    ld de,SCHEDLEN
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
ENDIF
no_line:
    pop hl
    pop de
    pop bc
    pop af
    ei
    reti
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
