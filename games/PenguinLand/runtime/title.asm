; Export title and round selection from SMS State_Title / State_RoundSelect.
SECTION code_compiler
PUBLIC pl_title_start, pl_transition_intro
EXTERN banked_call, pl_title_menu, pl_intro_run, pl_intro_mode, pl_editor_run
EXTERN pl_editor_active

pl_title_start:
    call banked_call
    defw pl_title_menu,8
    ld a,l
    cp 2
    jr z,title_launch_editor
    or a
    ret nz
    ld a,2
pl_transition_intro:
    ld (pl_intro_mode),a
    call banked_call
    defw pl_intro_run,11
    xor a
    ret
title_launch_editor:
    call banked_call
    defw pl_editor_run,14
    ld a,l
    or a
    jr z,pl_title_start
    ld (pl_editor_active),a
    xor a
    ret

SECTION CODE_8
PUBLIC pl_title_menu, pl_title_poll, pl_demo_sample, pl_frontend_buttons
EXTERN pl_title_palette, pl_title_upper, pl_title_lower, pl_music_start_title
EXTERN pl_title_blank_0, pl_title_blank_1, pl_title_blank_2
EXTERN pl_title_cursor_0, pl_title_cursor_1, pl_title_cursor_2
EXTERN pl_title_digits, _pl_round_number, pl_progress_rounds
EXTERN pl_progress_load
EXTERN pl_title_demo_inputs, pl_demo_elapsed
EXTERN pl_title_secret_sequence, pl_sound_test, pl_dev_egg_code, pl_dev_egg_invincible, pl_psg_request
EXTERN _sms2msx_vdp_set_palette, _sms2msx_vdp_blank, _sms2msx_vdp_unblank
EXTERN sms2msx_vdp_write_address_regs, wait_vblank, _read_direction, pl_read_jump_live

pl_title_menu:
    call banked_call
    defw pl_progress_load,15
    ld a,5
    call 005fh
    di
    call _sms2msx_vdp_blank
    call pl_frontend_192
    ; SMS VDP R7 is zero. Keep palette index zero opaque on the V9938.
    xor a
    out (99h),a
    ld a,87h
    out (99h),a
    ld a,2ah
    out (99h),a
    ld a,88h
    out (99h),a
    ld hl,pl_title_palette
    push hl
    ld hl,16
    push hl
    call _sms2msx_vdp_set_palette
    pop hl
    pop hl
    ld hl,pl_title_upper
    ld de,0
    call pl_frontend_unpack
    ld hl,pl_title_lower
    ld de,96*128
    call pl_frontend_unpack
    xor a
    ld (title_choice),a
    ld (title_direction),a
    ld (title_secret_index),a
    ld (title_dev_index),a
    call pl_frontend_buttons
    ld a,l
    ld (title_trigger),a
    call title_draw_cursor
    call _sms2msx_vdp_unblank
    call pl_music_start_title
    ld hl,0440h
    ld (title_idle),hl

pl_title_poll:
    call wait_vblank
    call title_read_direction
    ld a,(title_direction)
    ld b,a
    ld a,l
    ld (title_direction),a
    cp b
    call nz,title_move
    call pl_frontend_buttons
    ld a,(title_trigger)
    cpl
    and l
    ld b,a
    ld a,l
    ld (title_trigger),a
    ld a,b
    or a
    jr nz,title_pressed
title_idle_tick:
    ld a,(title_choice)
    cp 2
    jr z,pl_title_poll
    ld hl,(title_idle)
    dec hl
    ld (title_idle),hl
    ld a,h
    or l
    jr nz,pl_title_poll
    ld l,1
    ret
title_pressed:
    call title_dev_button
    jp c,pl_title_poll
    ld a,(title_choice)
    cp 2
    jr nz,title_open_selection
    ld l,0
    ret
title_open_selection:
    push af
    ld a,(title_secret_index)
    cp 8
    jr z,title_sound_test
    pop af
    or a
    jr z,title_enter_rounds
    ld l,2
    ret
title_sound_test:
    pop af
    call banked_call
    defw pl_sound_test,15
    jp pl_title_menu
title_enter_rounds:
    ld a,2
    call title_set_cursor
    jr pl_title_poll

; Joypad_Read keeps a separate held/pressed bit for each action.
pl_frontend_buttons:
    call pl_read_jump_live
    ld a,l
    or a
    ld a,0
    jr z,frontend_save_button_one
    inc a
frontend_save_button_one:
    push af
    ld a,4
    call 0141h
    and 8
    jr z,frontend_button_two_down
    ld a,3
    call 00d8h
    or a
    jr nz,frontend_button_two_down
    ld a,4
    call 00d8h
    or a
    jr nz,frontend_button_two_down
    pop af
    ld l,a
    ret
frontend_button_two_down:
    pop af
    or 2
    ld l,a
    ret

pl_demo_sample:
    ld hl,(pl_demo_elapsed)
    srl h
    rr l
    ld a,h
    or l
    ret z
    ld de,pl_title_demo_inputs
    add hl,de
    ld a,(hl)
    cpl
    ld l,a
    ret

title_read_direction:
    ld a,8
    call 0141h
    ld l,1
    bit 5,a
    ret z
    ld l,5
    bit 6,a
    ret z
    jp _read_direction

title_move:
    push af
    call title_secret_edge
    pop af
    push af
    call title_dev_direction
    pop af
    cp 1
    jr z,title_move_up
    cp 5
    ret nz
    ld b,1
    jr title_move_choice
title_move_up:
    ld b,0
title_move_choice:
    ld a,(title_choice)
    cp 2
    jr z,title_change_round
    cp b
    ret z
    ld a,b
title_set_cursor:
    push af
    di
    ld hl,title_blank
    call title_cursor_address
    pop af
    ld (title_choice),a
    call title_draw_cursor
    ei
    ret
title_change_round:
    call title_round_limit
    ld c,a
    ld a,b
    or a
    ld a,(_pl_round_number)
    jr nz,title_previous_round
    inc a
    ld b,a
    ld a,c
    cp b
    ld a,b
    jr nc,title_draw_round
    ld a,1
    jr title_draw_round
title_previous_round:
    dec a
    jr nz,title_draw_round
    ld a,c
title_draw_round:
    ld (_pl_round_number),a
    ld b,0
title_decimal:
    sub 10
    jr c,title_decimal_ready
    inc b
    jr title_decimal
title_decimal_ready:
    add a,10
    push af
    ld a,b
    ld de,168*128+96
    di
    call title_digit
    pop af
    ld de,168*128+100
    call title_digit
    ei
    ret
title_digit:
    ld l,a
    ld h,0
    add hl,hl
    add hl,hl
    add hl,hl
    add hl,hl
    add hl,hl
    ld bc,pl_title_digits
    add hl,bc
    ld bc,0804h
    jp title_rect

title_draw_cursor:
    ld hl,title_hand
title_cursor_address:
    ld a,(title_choice)
    add a,a
    add a,a
    ld e,a
    ld d,0
    add hl,de
    ld e,(hl)
    inc hl
    ld d,(hl)
    inc hl
    ld a,(hl)
    inc hl
    ld h,(hl)
    ld l,a
    ld bc,1008h
    jp title_rect

; The sequence is compared only on fresh directions, as in Title_SecretCode.
title_secret_edge:
    or a
    ret z
    ld c,a
    ld a,(title_secret_index)
    cp 8
    ret nc
    ld l,a
    ld h,0
    ld de,pl_title_secret_sequence
    add hl,de
    ld a,(hl)
    cp c
    ld a,0
    jr nz,title_secret_store
    ld a,(title_secret_index)
    inc a
title_secret_store:
    ld (title_secret_index),a
    ret

; Development code. Directions use the same fresh edges as the SMS secret.
title_dev_direction:
    ld c,a
    ld a,pl_dev_egg_code
    or a
    ret z
    ld a,c
    or a
    ret z
    ld a,(title_dev_index)
    cp 8
    jr nc,title_dev_direction_reset
    ld l,a
    ld h,0
    ld de,title_dev_sequence
    add hl,de
    ld a,(hl)
    cp c
    jr nz,title_dev_direction_reset
    ld a,(title_dev_index)
    inc a
    jr title_dev_store
title_dev_direction_reset:
    xor a
    dec c
    jr nz,title_dev_store
    inc a
title_dev_store:
    ld (title_dev_index),a
    ret

title_dev_button:
    ld c,a
    ld a,(title_dev_index)
    cp 8
    jr z,title_dev_second
    cp 9
    jr nz,title_dev_button_reset
    ld a,(title_dev_first_button)
    xor 3
    cp c
    jr nz,title_dev_button_reset
    xor a
    ld (title_dev_index),a
    ld (title_secret_index),a
    inc a
    bit 0,c
    jr z,title_dev_unlock
    ld (pl_dev_egg_invincible),a
    jr title_dev_confirm
title_dev_unlock:
    ld (pl_dev_all_rounds),a
title_dev_confirm:
    xor a
    call title_set_cursor
    ld a,86h
    call pl_psg_request
    call title_dev_flash
    scf
    ret
title_dev_second:
    ld a,c
    cp 3
    jr nc,title_dev_button_reset
    ld (title_dev_first_button),a
    ld a,9
    ld (title_dev_index),a
    scf
    ret
title_dev_button_reset:
    xor a
    ld (title_dev_index),a
    ret

title_dev_sequence:
    defb 1,1,5,5,7,3,7,3

title_round_limit:
    ld a,(pl_dev_all_rounds)
    or a
    ld a,50
    ret nz
    ld a,(pl_progress_rounds)
    ret

title_dev_flash:
    di
    ld hl,title_dev_white
    call title_dev_palette
    ei
    ld b,6
title_dev_flash_wait:
    call wait_vblank
    djnz title_dev_flash_wait
    di
    ld hl,pl_title_palette
    call title_dev_palette
    ei
    ret

title_dev_palette:
    push hl
    ld hl,16
    push hl
    call _sms2msx_vdp_set_palette
    pop hl
    pop hl
    ret

title_dev_white:
    REPT 16
    defb 77h,07h
    ENDR

title_blank:
    defw 133*128+32,pl_title_blank_0
    defw 149*128+32,pl_title_blank_1
    defw 165*128+32,pl_title_blank_2
title_hand:
    defw 133*128+32,pl_title_cursor_0
    defw 149*128+32,pl_title_cursor_1
    defw 165*128+32,pl_title_cursor_2

; CHGMOD can set LN to 212. Use the source viewport and preserve VNT.
pl_frontend_192:
    ld a,(0ffe8h)              ; BIOS RG9SAV
    and 7fh
    out (99h),a
    ld a,89h
    out (99h),a
    ret

SECTION code_compiler
PUBLIC pl_frontend_192, pl_frontend_unpack, pl_frontend_unpack_high, title_rect, title_rect_high, pl_frontend_trigger
pl_frontend_trigger:
    ld a,8
    call 0141h
    and 1
    jr z,frontend_key
    ld a,4                    ; SNSMAT: N is row 4, bit 3.
    call 0141h
    and 8
    jr z,frontend_key
    call pl_read_jump_live
    ld a,l
    or a
    ret nz
    ld a,3
    call 00d8h
    or a
    ret nz
    ld a,4
    call 00d8h
    or a
    ret
frontend_key:
    inc a
    ret

title_rect:
    xor a
title_rect_high:
    push af
    push bc
    push de
    call sms2msx_vdp_write_address_regs
    pop de
    pop bc
    push bc
    ld b,c
    ld c,98h
    otir
    ld a,e
    add a,128
    ld e,a
    jr nc,title_rect_next
    inc d
title_rect_next:
    pop bc
    pop af
    djnz title_rect_high
    ret


pl_frontend_unpack:
    xor a
pl_frontend_unpack_high:
    call sms2msx_vdp_write_address_regs
    ld c,98h
frontend_next_run:
    ld a,(hl)
    inc hl
    or a
    ret z
    jp m,frontend_repeat
    ld b,a
    otir
    jr frontend_next_run
frontend_repeat:
    and 7fh
    ld b,a
    ld a,(hl)
    inc hl
frontend_repeat_byte:
    out (98h),a
    djnz frontend_repeat_byte
    jr frontend_next_run

SECTION bss_compiler
title_choice: defb 0
title_trigger: defb 0
title_direction: defb 0

title_idle: defw 0
title_secret_index: defb 0
title_dev_index: defb 0
title_dev_first_button: defb 0
PUBLIC pl_dev_all_rounds
pl_dev_all_rounds: defb 0
