; Native, independent SCREEN5 deadline fixture. BIOS IM1 + H.TIMI.
; No game assets. Logical reference 60 ticks/s at 50/60 nominal VBlank.
IFNDEF REFRESH
defc REFRESH=60
ENDIF
IFNDEF WORK_LOOPS
defc WORK_LOOPS=0
ENDIF
defc FRAME=$c000
defc DUE=$c002
defc AUDIO=$c004
defc LOGIC=$c006
defc CHECKSUM=$c008
defc LAST=$c00a
defc PHASE=$c00c
defc ACTIVE=$c00d
defc FRONT=$c00e
defc BACK=$c00f
defc HEIGHT=$c010
defc COLOUR=$c011
defc SUB=$c012
defc COMPLETE=$c014
defc REQFRAME=$c016
defc SNAPLOGIC=$c018
defc DRAINCOUNT=$c01a
defc FINISHCOUNT=$c01b
defc CMD=$c020
defc TIME_LIMIT=240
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
    ld bc,$003f
    ld (hl),a
    ldir
IFDEF NATIVE_IRQ
    ; 257 identical bytes: any supplied IM2 vector resolves to E2E2.
    ld hl,$e000
    ld de,$e001
    ld bc,256
    ld (hl),$e2
    ldir
    ld a,$c3
    ld ($e2e2),a
    ld hl,native_irq
    ld ($e2e3),hl
    ld a,$e0
    ld i,a
    im 2
ELSE
    ; Hook owned exclusively by this fixture.
    ld a,$c3
    ld ($fd9f),a
    ld hl,irq_hook
    ld ($fda0),hl
ENDIF
    ld hl,template
    ld de,CMD
    ld bc,11
    ldir
    ; R2 page 0, R15 status 0 (BIOS IRQ precondition).
    ld a,$1f
    out ($99),a
    ld a,$82
    out ($99),a
    xor a
    out ($99),a
    ld a,$8f
    out ($99),a
    ; Discard pending VBlank status before starting the count.
    in a,($99)
    ei
main:
    ; Atomic snapshot of IRQ count. EI; HALT avoids lost wakeup.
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
    ei
IFDEF EARLY_FLIP
    ; Check the staged frame before simulation, close to actual VBlank.
    ld a,(ACTIVE)
    or a
    jr z,early_done
    call poll_ce
    jr c,early_done
    call commit
early_done:
ENDIF
IFNDEF COUPLED
    call drain_logic
ENDIF
    ld hl,(LAST)
    ld de,TIME_LIMIT
    or a
    sbc hl,de
    jr nc,finish
IFNDEF COUPLED
    ; Do not launch an optional render when simulation debt remains.
    di
    ld de,(DUE)
    ei
    ld hl,(LOGIC)
    or a
    sbc hl,de
    jr nz,main
ENDIF
    ld a,(ACTIVE)
    or a
    jr z,render
IFDEF IRQ_FLIP
    jr main
ELSE
IFDEF EARLY_FLIP
    jr main
ELSE
    call poll_ce
    jr c,main
    call commit
ENDIF
ENDIF
render:
    call submit
IFDEF BLOCKING
    call fence
ENDIF
    jr main
finish:
IFDEF IRQ_FLIP
finish_wait_irq:
    di
    ld a,(ACTIVE)
    or a
    jr z,finish_irq_ready
    ei
    halt
    jr finish_wait_irq
finish_irq_ready:
    ei
ELSE
IFDEF EARLY_FLIP
finish_wait_vblank:
    ld a,(ACTIVE)
    or a
    jr z,finish_vblank_ready
    di
    ld hl,(FRAME)
    ld de,(LAST)
    or a
    sbc hl,de
    jr nz,finish_new_vblank
    ei
    halt
    jr finish_wait_vblank
finish_new_vblank:
    ld hl,(FRAME)
    ld (LAST),hl
    ei
    call poll_ce
    jr c,finish_wait_vblank
    call commit
finish_vblank_ready:
ELSE
    call fence
ENDIF
ENDIF
IFDEF OVERLOAD
    ; Deliberate negative capacity case: report debt at deadline, no endless drain.
    di
    jp done
ENDIF
IFNDEF COUPLED
    ; Bound final catch-up to 8 groups; any residual debt is reported.
    ld a,8
    ld (FINISHCOUNT),a
finish_drain:
    call drain_logic
    di
    ld hl,(DUE)
    ld de,(LOGIC)
    or a
    sbc hl,de
    jr z,done
    ld hl,FINISHCOUNT
    dec (hl)
    jr z,done
    ei
    jr finish_drain
ELSE
    di
ENDIF
done:
    jr done

IFDEF NATIVE_IRQ
native_irq:
    push af
    in a,($99)
    bit 7,a
    call nz,irq_hook
    pop af
native_exit:
    ei
    reti
ENDIF

irq_hook:
    push af
    push bc
    push de
    push hl
    ld hl,(FRAME)
    inc hl
    ld (FRAME),hl
vblank_marker:
    nop
IFDEF IRQ_FLIP
    ; ISR has exclusive VDP access: no EI in the locked helpers.
    ld a,(ACTIVE)
    or a
    jr z,irq_no_flip
    call poll_locked
    jr c,irq_no_flip
    call commit_locked
    call mark_commit
irq_no_flip:
ENDIF
    ld a,(PHASE)
    add a,60
produce:
    cp REFRESH
    jr c,phase_end
    sub REFRESH
    push af
    ld hl,(DUE)
    inc hl
    ld (DUE),hl
IFNDEF COUPLED
    call audio_tick
ENDIF
    pop af
    jr produce
phase_end:
    ld (PHASE),a
irq_marker:
    nop
    pop hl
    pop de
    pop bc
    pop af
    ret

; Single PSG producer: IRQ in decoupled variants, serialized foreground in coupled.
audio_tick:
    ld hl,(AUDIO)
    inc hl
    ld (AUDIO),hl
    ld a,8
    out ($a0),a
    ld a,l
    and 15
    out ($a1),a
audio_marker:
    nop
    ret

drain_logic:
    ld a,3
    ld (DRAINCOUNT),a
drain_loop:
    di
    ld de,(DUE)
    ei
    ld hl,(LOGIC)
    or a
    sbc hl,de
    ret z
    call logic_tick
    ld hl,DRAINCOUNT
    dec (hl)
    jr nz,drain_loop
    ret
logic_tick:
    ld hl,(LOGIC)
    inc hl
    ld (LOGIC),hl
    ld de,(CHECKSUM)
    add hl,de
    ld (CHECKSUM),hl
IF WORK_LOOPS
    ld bc,WORK_LOOPS
logic_work:
    dec bc
    ld a,b
    or c
    jr nz,logic_work
ENDIF
logic_marker:
    nop
    ret

submit:
IFDEF COUPLED
    call logic_tick
    di
    call audio_tick
    ei
ENDIF
    ; Workload is tied to VBlank count, not to presentation count.
    ld hl,(LAST)
    ld (REQFRAME),hl
    ld a,l
    cp 61
    jr c,light
    cp 121
    jr c,heavy
    cp 181
    jr nc,medium
    and 1
    jr z,heavy
light:
    ld a,8
    jr height_ok
heavy:
    ld a,64
    jr height_ok
medium:
    ld a,32
height_ok:
    ld (HEIGHT),a
    ld (CMD+6),a
    ld a,(FRONT)
    xor 1
    ld (BACK),a
    ld (CMD+3),a ; DY high: y=256 for page 1
    ld hl,(LOGIC)
    ld (SNAPLOGIC),hl
    ld a,l
    and 15
    ld b,a
    rlca
    rlca
    rlca
    rlca
    or b
    ld (COLOUR),a
    ld (CMD+8),a
    ; R17 selector and register transfer are one bounded critical section.
submit_di:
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
    ld hl,(SUB)
    inc hl
    ld (SUB),hl
submit_ei:
    ei
submit_marker:
    nop
    ret

; Safe single CE sample: R15 must be restored before BIOS IRQ is allowed.
poll_ce:
poll_di:
    di
    call poll_locked
poll_ei:
    ei
    ret
poll_locked:
    ld a,2
    out ($99),a
    ld a,$8f
    out ($99),a
IFDEF BROKEN_R15
    ei
    halt
    di
ENDIF
    in a,($99)
    rra
    push af
    xor a
    out ($99),a
    ld a,$8f
    out ($99),a
    pop af
    ret

fence:
    ld a,(ACTIVE)
    or a
    ret z
wait_loop:
    call poll_ce
    jr c,wait_loop
    jp commit

commit:
commit_di:
    di
    call commit_locked
commit_ei:
    ei
    jp mark_commit
commit_locked:
    ld a,(BACK)
    ld b,a
    rlca
    rlca
    rlca
    rlca
    rlca
    or $1f
    out ($99),a
IFDEF BROKEN_LATCH
    ; Intentional fault: actual VBlank can reset half-written control latch.
    ei
    halt
    di
ENDIF
    ld a,$82
    out ($99),a
    ld a,b
    ld (FRONT),a
    xor a
    ld (ACTIVE),a
    ld hl,(COMPLETE)
    inc hl
    ld (COMPLETE),hl
    ret
mark_commit:
commit_marker:
    nop
    ret

template:
    defw 0,0,256,0
    defb 0,0,$c0
defs $8000-$,0
