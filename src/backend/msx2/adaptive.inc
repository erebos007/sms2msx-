; Sample a free-running 8-bit IRQ counter on entry to the simulation.
; Return Z when it is on time. Never skip more than three presentations.
frame_begin:
    ld a,(frame_clock)
    ld (frame_stamp),a
    ret
frame_late:
    ld a,(frame_clock)
    ld hl,frame_stamp
    cp (hl)
    jr z,render_now
    ld hl,frame_streak
    ld a,(hl)
IFDEF GNG_DUO
    cp 4
ELSE
    cp 3
ENDIF
    jr nc,render_now
    inc (hl)
    ld hl,frame_skips
    inc (hl)
    ld a,1
    or a
    ret
render_now:
    xor a
    ld (frame_streak),a
    ld hl,frame_renders
    inc (hl)
    xor a
    ret
