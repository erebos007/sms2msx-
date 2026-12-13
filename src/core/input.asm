; A on return: held U/D/L/R/1/2 in bits 0..5. B: new presses.
; Both joystick ports and the keyboard are combined.
SECTION code_compiler
PUBLIC sms2msx_input_init, sms2msx_input_sample
EXTERN sms2msx_input_button2
defc SNSMAT = 0141h
defc GTSTCK = 00d5h
defc GTTRIG = 00d8h

sms2msx_input_init:
    xor a
    ld (input_previous),a
    ret

INCLUDE "keyboard.inc"

input_sticks:
    ld a,1
    call input_stick
    ld a,2
    call input_stick
    ld a,1
    call input_trigger
    ld a,2
    call input_trigger
INCLUDE "input_edges.inc"

input_stick:
    push de
    call GTSTCK
    ld hl,stick_masks
    ld e,a
    ld d,0
    add hl,de
    ld a,(hl)
    pop de
    or e
    ld e,a
    ret

input_trigger:
    push de
    call GTTRIG
    pop de
    or a
    ret z
    set 4,e
    ret

stick_masks:
    defb 0,1,9,8,10,2,6,4,5

SECTION bss_compiler
input_previous: defb 0
