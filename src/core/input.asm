; A on return: held U/D/L/R/1/2 in bits 0..5. B: new presses.
; Both joystick ports and the keyboard are combined.
SECTION code_compiler
PUBLIC sms2msx_input_init, sms2msx_input_sample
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
    ld a,4
    call SNSMAT
    pop de
    bit 3,a
    jr nz,input_sticks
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
    push af
    call input_test_trigger
    jr z,input_trigger_two
    set 4,e
input_trigger_two:
    pop af
    add a,2
    call input_test_trigger
    ret z
    set 5,e
    ret
input_test_trigger:
    push de
    call GTTRIG
    pop de
    or a
    ret

stick_masks:
    defb 0,1,9,8,10,2,6,4,5

SECTION bss_compiler
input_previous: defb 0
