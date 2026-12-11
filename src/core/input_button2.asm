SECTION code_compiler
PUBLIC sms2msx_input_button2

; A = zero when released. N and the second trigger of either joystick.
sms2msx_input_button2:
    ld a,4
    call 0141h                    ; SNSMAT: row 4, bit 3
    and 8
    jr z,input_n_down
    ld a,3
    call 00d8h                    ; GTTRIG: port 1, trigger 2
    or a
    ret nz
    ld a,4
    call 00d8h                    ; GTTRIG: port 2, trigger 2
    or a
    ret
input_n_down:
    inc a
    ret
