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
