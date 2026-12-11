; Cold-start RoundIntro_Run and RoundWait_Run, based on SMS bank 0.
EXTERN pl_frontend_192, pl_progress_advance
SECTION CODE_11
PUBLIC pl_intro_run, pl_intro_wait_frame, pl_intro_mode
EXTERN banked_call, wait_vblank, pl_frontend_buttons, title_rect, title_rect_high, sms2msx_vdp_unpack_rle, sms2msx_vdp_unpack_rle_high
EXTERN _sms2msx_vdp_set_palette, _sms2msx_vdp_blank, _sms2msx_vdp_unblank
EXTERN sms2msx_vdp_write_address_regs, sms2msx_vdp_wait_command
EXTERN pl_psg_reset, pl_psg_request, _pl_round_number, _pl_round_lives, _pl_round_score_bcd
EXTERN pl_intro_palette, pl_intro_fill, pl_intro_labels, pl_intro_digits
EXTERN pl_intro_pose_0, pl_intro_pose_1, pl_intro_pose_2, pl_intro_pose_3, pl_intro_message
EXTERN pl_wait_upper, pl_wait_lower, pl_wait_actors, pl_wait_palette
EXTERN pl_intro_clear_message, pl_intro_clear_pose, pl_intro_over_message, pl_intro_over_pose

defc JIFFY_LOW = 0fc9eh

pl_intro_run:
    ld a,(pl_intro_mode)
    cp 1
    jr nz,intro_start
    call banked_call
    defw pl_progress_advance,15
intro_start:
    call pl_psg_reset
    ld a,5
    call 005fh
    di
    call _sms2msx_vdp_blank
    call banked_call
    defw pl_frontend_192,8
    xor a
    out (99h),a
    ld a,87h
    out (99h),a
    xor a
    out (99h),a
    ld a,97h
    out (99h),a
    ld a,1fh
    out (99h),a
    ld a,82h
    out (99h),a
    ld a,2ah
    out (99h),a
    ld a,88h
    out (99h),a
    ld hl,pl_intro_palette
    call intro_palette
    xor a
    ld de,0
    call sms2msx_vdp_write_address_regs
    ld a,(pl_intro_fill)
    ld c,96
intro_fill_chunk:
    ld b,0
intro_fill_byte:
    out (98h),a
    djnz intro_fill_byte
    dec c
    jr nz,intro_fill_chunk
    ld hl,pl_intro_labels
    ld de,72*128
    ld bc,3880h
    call title_rect
    call intro_update_record
    ld iy,intro_record+2
    ld de,72*128+68
    call intro_score
    ld iy,_pl_round_score_bcd+2
    ld de,88*128+68
    call intro_score
    ld a,(_pl_round_lives)
    ld de,104*128+72
    call intro_number
    ld a,(_pl_round_number)
    ld de,120*128+72
    call intro_number
    xor a
    ld (intro_frame),a
    call intro_draw_pose
    call _sms2msx_vdp_unblank
    ld a,84h
    call pl_psg_request
    ei
    call banked_call
    defw pl_frontend_buttons,8
    ld a,l
    ld (intro_trigger),a
    ld a,12
    ld (intro_anim),a
    ld hl,256
    ld (intro_ticks),hl
intro_active:
    call wait_vblank
    call intro_button_edge
    jr z,intro_tick
    call pl_psg_reset
    jr intro_message
intro_tick:
    call intro_animate
    ld hl,(intro_ticks)
    dec hl
    ld (intro_ticks),hl
    ld a,h
    or l
    jr nz,intro_active
intro_message:
    di
    ld a,(pl_intro_mode)
    cp 4
    jr c,intro_select_message
    call banked_call
    defw intro_final_pose,9
    jr intro_message_ready
intro_select_message:
    cp 1
    jr nz,intro_other_message
    call banked_call
    defw intro_show_clear,9
    jr intro_message_ready
intro_other_message:
    cp 3
    jr nz,intro_normal_message
    call banked_call
    defw intro_show_over,9
    jr intro_message_ready
intro_normal_message:
    ld hl,pl_intro_message
    ld de,144*128+24
    ld bc,1050h
    call title_rect
intro_message_ready:
    ei
    ld b,64
    ld a,(pl_intro_mode)
    cp 3
    jr nz,intro_show_message
    ld b,128
intro_show_message:
    call wait_vblank
    push bc
    call intro_button_edge
    ld a,(pl_intro_mode)
    cp 4
    jr nc,intro_message_tick
    and 1
    call z,intro_animate
intro_message_tick:
    pop bc
    djnz intro_show_message
    ld a,(pl_intro_mode)
    or a
    ret z
    cp 3
    ret nc

    di
    call _sms2msx_vdp_blank
    call banked_call
    defw wait_load_background,8
    call banked_call
    defw wait_load_actors,10
    jp intro_wait_init

intro_number:
    ld b,0
intro_decimal:
    sub 10
    jr c,intro_decimal_ready
    inc b
    jr intro_decimal
intro_decimal_ready:
    add a,10
    push af
    push de
    ld a,b
    call intro_digit
    pop de
    inc de
    inc de
    inc de
    inc de
    pop af
    jp intro_digit

intro_update_record:
    ld hl,_pl_round_score_bcd
    ld de,intro_record
    ld b,3
    or a
intro_compare_score:
    ld a,(hl)
    ex de,hl
    sbc a,(hl)
    ex de,hl
    inc hl
    inc de
    djnz intro_compare_score
    ret c
    ld hl,_pl_round_score_bcd
    ld de,intro_record
    ld bc,3
    ldir
    ret

intro_score:
    ld bc,0600h
intro_score_digit:
    ld a,b
    and 1
    ld a,(iy+0)
    jr nz,intro_score_low
    rrca
    rrca
    rrca
    rrca
    jr intro_score_nibble
intro_score_low:
    dec iy
intro_score_nibble:
    and 15
    jr nz,intro_score_draw
    ld a,c
    or a
    jr nz,intro_score_zero
    ld a,b
    cp 1
    jr nz,intro_score_next
intro_score_zero:
    xor a
intro_score_draw:
    ld c,1
    push bc
    push de
    call intro_digit
    pop de
    pop bc
intro_score_next:
    inc de
    inc de
    inc de
    inc de
    djnz intro_score_digit
    ret

intro_wait_init:
    ld hl,wait_snapshot
    call intro_command
    ld hl,2000h
    ld (wait_penguin_x),hl
    ld hl,3a00h
    ld (wait_egg_x),hl
    ld hl,9800h
    ld (wait_egg_y),hl
    xor a
    ld (intro_frame),a
    ld (intro_anim),a
    ld (wait_draw_page),a
    ld (wait_ready),a
    call wait_select_state
    call wait_draw_actors
    ld hl,wait_page_copy
    call intro_command
    call sms2msx_vdp_wait_command
    ld hl,(wait_page_states)
    ld (wait_page_states+2),hl
    ld a,2
    ld (wait_draw_page),a
    call _sms2msx_vdp_unblank
    ld a,95h
    call pl_psg_request
    ei
    ld a,(JIFFY_LOW)
    ld (wait_jiffy),a

pl_intro_wait_frame:
    ; A command can span a VBlank. Drain outstanding simulation ticks before drawing.
    ld a,(wait_jiffy)
    ld hl,JIFFY_LOW
    cp (hl)
    call z,wait_display_edge
    ld hl,wait_jiffy
    inc (hl)
    call intro_button_edge
    jr nz,wait_finish
    ld hl,(wait_penguin_x)
    ld a,h
    cp 88h
    jr nc,wait_egg
    ld de,004eh
    add hl,de
    ld (wait_penguin_x),hl
wait_egg:
    ld hl,(wait_egg_x)
    ld a,h
    cp 0a8h
    jr nc,wait_fall
    ld de,004eh
    add hl,de
    ld (wait_egg_x),hl
    jr wait_animate
wait_fall:
    ld hl,(wait_egg_y)
    ld de,0080h
    add hl,de
    ld (wait_egg_y),hl
    ld a,h
    cp 09ch
    jr nc,wait_finish
wait_animate:
    ld hl,intro_anim
    inc (hl)
    ld a,(hl)
    and 7
    jr nz,wait_redraw
    ld hl,intro_frame
    inc (hl)
wait_redraw:
    ld a,(wait_jiffy)
    ld hl,JIFFY_LOW
    cp (hl)
    jr nz,pl_intro_wait_frame
    ; Keep the visible page complete while rebuilding the other one.
    ld a,(wait_ready)
    or a
    jr nz,pl_intro_wait_frame
    ld a,(intro_anim)
    rrca
    jr c,pl_intro_wait_frame
    di
    call wait_select_state
    call wait_restore_actors
    call wait_draw_actors
    call sms2msx_vdp_wait_command
    ld a,1
    ld (wait_ready),a
    ei
    jp pl_intro_wait_frame

; RoundWait_Run arms setup for the next frame.
wait_finish:
    jp wait_display_edge

wait_display_edge:
    call wait_vblank
    ld a,(wait_ready)
    or a
    ret z
    di
    xor a
    ld (wait_ready),a
    ld a,(wait_draw_page)
    rrca
    rrca
    rrca
    or 1fh
    out (99h),a
    ld a,82h
    out (99h),a
    ld a,(wait_draw_page)
    xor 2
    ld (wait_draw_page),a
    ei
    ret

wait_select_state:
    ld a,(wait_draw_page)
    ld (wait_restore+7),a
    ld (wait_actor_command+7),a
    ld e,a
    ld d,0
    ld ix,wait_page_states
    add ix,de
    ret

intro_digit:
    ld l,a
    ld h,0
    add hl,hl
    add hl,hl
    add hl,hl
    add hl,hl
    add hl,hl
    ld bc,pl_intro_digits
    add hl,bc
    ld bc,0804h
    jp title_rect

intro_palette:
    push hl
    ld hl,16
    push hl
    call _sms2msx_vdp_set_palette
    pop hl
    pop hl
    ret

intro_button_edge:
    call banked_call
    defw pl_frontend_buttons,8
    ld a,(intro_trigger)
    cpl
    and l
    ld b,a
    ld a,l
    ld (intro_trigger),a
    ld a,b
    or a
    ret

intro_animate:
    ld hl,intro_anim
    dec (hl)
    ret nz
    ld (hl),12
    ld a,(intro_frame)
    inc a
    and 3
    ld (intro_frame),a
    di
    call intro_draw_pose
    ei
    ret
intro_draw_pose:
    ld a,(intro_frame)
    add a,a
    ld e,a
    ld d,0
    ld hl,intro_poses
    add hl,de
    ld a,(hl)
    inc hl
    ld h,(hl)
    ld l,a
    ld de,17*128+54
    ld bc,3014h
    jp title_rect
intro_poses:
    defw pl_intro_pose_0,pl_intro_pose_1,pl_intro_pose_2,pl_intro_pose_3

wait_restore_actors:
    ld a,(ix+0)
    and 0feh
    ld (wait_restore+0),a
    ld (wait_restore+4),a
    ld hl,wait_restore
    call intro_command
    ld a,(ix+1)
    and 0feh
    ld (wait_restore+0),a
    ld (wait_restore+4),a
    ld hl,wait_restore
    jp intro_command

wait_draw_actors:
    ld a,(intro_frame)
    and 7
    rrca
    rrca
    rrca
    ld (wait_actor_command),a
    ld a,(wait_penguin_x+1)
    sub 16
    ld (ix+0),a
    ld (wait_actor_command+4),a
    ld a,113
    ld (wait_actor_command+6),a
    xor a
    ld (wait_actor_command+2),a
    ld a,40
    ld (wait_actor_command+10),a
    ld hl,wait_actor_command
    call intro_command
    ld a,(wait_egg_x+1)
    sub 16
    ld (ix+1),a
    ld (wait_actor_command+4),a
    ld a,(wait_egg_y+1)
    sub 31
    ld (wait_actor_command+6),a
    ld a,40
    ld (wait_actor_command+2),a
    ld a,32
    ld (wait_actor_command+10),a
    ld hl,wait_actor_command
    jp intro_command

intro_command:
    call sms2msx_vdp_wait_command
    ld a,32
    out (99h),a
    ld a,91h
    out (99h),a
    ld bc,0f9bh
    otir
    ret

wait_snapshot:
    defw 16,112,16,848,176,48
    defb 0,0,0d0h
wait_page_copy:
    defw 0,0,0,512,256,192
    defb 0,0,0d0h

SECTION CODE_9
intro_show_clear:
    ld hl,pl_intro_clear_message
    ld de,144*128+24
    ld bc,1050h
    call title_rect
intro_final_pose:
    ld hl,pl_intro_clear_pose
    jr intro_alternate_pose
intro_show_over:
    ld hl,pl_intro_over_message
    ld de,144*128+24
    ld bc,1050h
    call title_rect
    ld hl,pl_intro_over_pose
intro_alternate_pose:
    ld de,17*128+54
    ld bc,3014h
    jp title_rect

SECTION CODE_8
wait_load_background:
    ld hl,pl_wait_palette
    push hl
    ld hl,16
    push hl
    call _sms2msx_vdp_set_palette
    pop hl
    pop hl
    ld hl,pl_wait_upper
    ld de,0
    call sms2msx_vdp_unpack_rle
    ld hl,pl_wait_lower
    ld de,96*128
    jp sms2msx_vdp_unpack_rle

SECTION CODE_10
wait_load_actors:
    ld hl,pl_wait_actors
    ld de,8000h
    ld a,1
    jp sms2msx_vdp_unpack_rle_high

SECTION data_compiler
wait_restore:
    defw 0,848,0,112,34,48
    defb 0,0,0d0h
wait_actor_command:
    defw 0,768,0,0,32,40
    defb 0,0,98h

SECTION bss_compiler
intro_trigger: defb 0
intro_frame: defb 0
intro_anim: defb 0
intro_ticks: defw 0
wait_penguin_x: defw 0
wait_egg_x: defw 0
wait_egg_y: defw 0
wait_page_states: defs 4 ; previous penguin X and egg X for each page
wait_jiffy: defb 0
wait_draw_page: defb 0
wait_ready: defb 0
pl_intro_mode: defb 0
intro_record: defs 3
