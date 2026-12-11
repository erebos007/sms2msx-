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

sms2msx_input_sample:
    ld a,8
    call SNSMAT
    cpl
    ld d,a
    and 1
    rlca
    rlca
    rlca
    rlca
    ld e,a
    bit 5,d
    jr z,input_down
    set 0,e
input_down:
    bit 6,d
    jr z,input_left
    set 1,e
input_left:
    bit 4,d
    jr z,input_right
    set 2,e
input_right:
    bit 7,d
    jr z,input_key_n
    set 3,e
input_key_n:
    push de
    call sms2msx_input_button2
    pop de
    jr z,input_sticks
    set 5,e
input_sticks:
    ld a,1
    call input_stick
    ld a,2
    call input_stick
    ld a,1
    call input_trigger
    ld a,2
    call input_trigger
    ld a,(input_previous)
    cpl
    and e
    ld b,a
    ld a,e
    ld (input_previous),a
    ret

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
