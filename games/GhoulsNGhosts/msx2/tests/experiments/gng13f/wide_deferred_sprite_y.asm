org $8520
; A general viewport can lag the logical camera until its immutable copy
; completes. Compute compensation at the SAT entry, not on the previous
; terrain IRQ, so the current actor coordinates use the published origin.
sprite_prepare:
    ld a,($e760)
    or a
    jr nz,normal_delta
    ld a,($e74b)
    or a
    jr z,normal_delta
    ld a,($e74c)
    or a
    jr z,initial_delta
    ld a,($c037)
    ld hl,$e76d
    sub (hl)
    ld ($e777),a
    ld a,($c03b)
    cp 224
    jr c,normalized_y
    sub 224
normalized_y:
    ld hl,$e76e
    sub (hl)
    jr nc,positive_y
    cp 144
    jr nc,set_y
    sub 32
    jr set_y
positive_y:
    cp 113
    jr c,set_y
    add a,32
    jr set_y
initial_delta:
    ld a,($c037)
    and 7
    ld ($e777),a
    ld a,($c03b)
    and 7
set_y:
    ld ($e778),a
    jr stage_delta
normal_delta:
    ld a,($c03b)
    and 7
stage_delta:
    ; Last shadow byte is scratch until the final sprite is emitted.
    ; A full 32-entry SAT writes that byte only after its Y is computed.
    ld ($fb7f),a
active_mode:
    ld a,1
    ld ($e78e),a
    ret
