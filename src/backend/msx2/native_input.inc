; Keyboard and joystick backend when the BIOS is no longer mapped.
; Caller supplies one byte of RAM at input_previous, IRQs disabled.
defc SNSMAT=row
include "src/core/keyboard.inc"
    jr input_sticks
; Native keyboard/joysticks. Keyboard bits match sms2msx_input_sample.
row:
    ld c,a
    in a,($aa)
    and $f0
    or c
    out ($aa),a
    in a,($a9)
    ret
sms2msx_input_button2:
    ld a,4
    call row
    and 8
    jr z,n_pressed
    xor a
    ret
n_pressed:
    inc a
    ret
input_sticks:
    ld a,15
    out ($a0),a
    in a,($a2)
    and $80
    or $0f
    ld c,a
    call joystick
    ld a,c
    or $40
    call joystick
input_edges:
    include "src/core/input_edges.inc"
joystick:
    out ($a1),a
    ld a,14
    out ($a0),a
    in a,($a2)
    cpl
    and $3f
    or e
    ld e,a
    ld a,15
    out ($a0),a
    ret
