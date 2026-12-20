; Native V9938 asynchronous command engine microbenchmark.
; No game assets or logic. Independent CPU work does not touch the VDP.
defc result=$c000
defc loops=$c001
defc command=$c010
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
    ld (result),a
    ; Initialize first 16KiB to zero.
    out ($99),a
    ld a,$8e
    out ($99),a
    xor a
    out ($99),a
    ld a,$40
    out ($99),a
    ld de,$4000
    xor a
clear:
    out ($98),a
    dec de
    ld a,d
    or e
    jr z,clear_done
    xor a
    jr clear
clear_done:
    ld ix,fixtures
run:
    ld a,(ix+0)
    cp 255
    jp z,done
    ld l,(ix+2)
    ld h,(ix+3)
    ld (loops),hl
    ld hl,template
    ld de,command
    ; Set all command registers from template; override fixture fields after copy.
    ld bc,11
    ldir
    ld a,(ix+0)
    ld (command+6),a
    ld a,(ix+1)
    ld (command+8),a
    inc ix
    inc ix
    inc ix
    inc ix
before_op:
    call launch
IFDEF ASYNC
    call independent_work
IFNDEF BROKEN_NOWAIT
    call wait_ce
ENDIF
ELSE
    call wait_ce
    call independent_work
ENDIF
after_op:
    nop
    jp run
done:
    jr done
launch:
    ld a,36
    out ($99),a
    ld a,$91
    out ($99),a
    ld hl,command
    ld bc,$0b9b
    otir
    ret
wait_ce:
    ld a,2
    out ($99),a
    ld a,$8f
    out ($99),a
poll:
    in a,($99)
    rra
    jr c,poll
    xor a
    out ($99),a
    ld a,$8f
    out ($99),a
    ret
independent_work:
    ld bc,(loops)
    ld a,b
    or c
    ret z
work:
    ld a,(result)
    inc a
    ld (result),a
    dec bc
    ld a,b
    or c
    jr nz,work
    ret
template:
    defw 0,0,256,0 ; DX,DY,NX,NY
    defb 0,0,$c0   ; CLR,ARG,CMD
include "fixture.inc"
defs $8000-$,0
