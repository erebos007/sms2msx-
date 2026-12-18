org $bf40
; If the current actor list fits in hardware sprites, avoid draining the
; busy terrain copy. HUD changes retain their normal VDP fence.
    ld a,($e791)
    or a
    jr z,wait_ready
    ld a,($e7a5)
    or a
    jr z,wait_ready
    call $b000
    ld ($e7a7),a
    or a
    jr nz,admitted
    call $a406
    jp $a549
admitted:
    jp $a549
wait_ready:
    call $a406
    jp $a4d9
