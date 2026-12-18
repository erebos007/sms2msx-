; Executed from the free tail of the zone colour map bank in RAM.
org $fa60
pace_start:
defc frame_clock=$c141
defc frame_stamp=$e770
defc frame_streak=$e771
defc frame_skips=$e772
defc frame_renders=$e773
    jp begin_tick
    jp finish_tick
    jp resume_mode
defc GNG_DUO=1
include "src/backend/msx2/adaptive.inc"
begin_tick:
    push af
    ld a,(frame_clock)
    push hl
    ld hl,frame_stamp
    sub (hl)
IFDEF GNG_FRAME_DEBT
    cp GNG_FRAME_DEBT
ELSE
    cp 6
ENDIF
    call nc,frame_begin
    pop hl
    pop af
    jp $766f
finish_tick:
    call frame_late
    jr z,normal_wait
    ; A VBlank already sampled the pad and advanced audio during the tick.
    ; Avoid publishing an incomplete SAT while C200 is being repopulated.
    xor a
    ld ($c143),a
    ld hl,frame_stamp
    inc (hl)
    ; Drain a queued tile update before its busy flag delays game logic.
    di
    call $06a0
    ei
    call $00c2
    jp $0c8c
normal_wait:
    rst $10
    rst $28
    ; 0684 services the pose first. A pending C800 would otherwise stall
    ; enemy animation at 5583 even on a tick that did not skip presentation.
    di
    call $06a0
    ei
    ld hl,frame_stamp
    inc (hl)
    jp $0c8c

resume_mode:
    ld a,($e76f)
    or a
IFDEF WIDE
    call nz,$e7f6
ELSE
    call nz,$fc09
ENDIF
    jp $0608

; A skipped presentation may leave a player upload pending. Replace it
; with the newest pose, but never displace a different sprite transfer.
    ; Index the four-phase colour ramp by presentations so a 2:1 skip
    ; cannot sample the same two middle shades indefinitely.
    defs 122-($-pace_start)
spell_phase4:
    ld a,(frame_renders)
    and 3
    ret
    defs 128-($-pace_start)
queue_player:
    ld a,($c135)
    or a
    jp z,$29a6
    ld hl,($c136)
    ld a,h
    cp $40
    ret nz
    ld a,l
    or a
    ret nz
    jp $29a6
    ; Keep the display cursor running even when there is no new SAT.
    jp $fc03
    defs 151-($-pace_start)
spell_phase2:
    ld a,(frame_renders)
    and 1
    ret
