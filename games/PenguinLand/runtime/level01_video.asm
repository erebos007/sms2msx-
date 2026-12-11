; Fixed-bank video output. Coordinates and pending terrain bytes are
; shared with the level loop, which acknowledges the transfer after return.
SECTION code_compiler
PUBLIC pl_video_present, pl_video_init, pl_video_before_sprites
PUBLIC _pl_video_full_frames, _pl_video_intermediate_frames, pl_bitmap_flip
EXTERN banked_call, wait_vblank, publish_sprite_page
EXTERN present_address, present_bytes, present_size, wanted, scroll_changed
EXTERN bg_anim_upload_sections, bg_anim_patterns, bg_anim_colors
EXTERN good_frames, first_vblank_miss, _line_overrun, _frame_count
EXTERN _pl_sprite_active_page, _pl_sprite_stage_page, _pl_upload_staged_sprites
EXTERN _pl_color_run_count, _pl_color_run_first, _pl_color_run_size, _pl_bg_anim_upload_vram
EXTERN _packed, _sat_shadow, _color_shadow, sms2msx_vdp_upload_page_regs
EXTERN _penguin, _pl_player_sat_count, pl_video_option
EXTERN pl_bitmap_init, pl_bitmap_transfer
EXTERN pl_video_sound_reserve, pl_adaptive_game, pl_bitmap_before_frame, pl_bitmap_draw_player, pl_bitmap_draw_clock, pl_bitmap_next_page, pl_bitmap_commit_page, sms2msx_vdp_wait_command

pl_video_init:
    xor a
    ld (previous_valid),a
    ld hl,0
    ld (_pl_video_full_frames),hl
    ld (_pl_video_intermediate_frames),hl
    ld a,(0fc9eh)              ; BIOS JIFFY low byte
    ld (bitmap_jiffy),a
    ld a,pl_video_option
    cp 5
    jp nc,pl_bitmap_init
    ret

; The old SAT still owns its patterns and colors at this point.
; The midpoint camera must keep the same resident top tile row.
; A is nonzero when a terrain transfer may precede the player draw.
pl_video_before_sprites:
    ld c,a
    ld a,pl_video_sound_reserve
    or a
    call nz,reserve_sound_cycles
    ld a,pl_video_option
    cp 6
    jr nz,before_sprites_interpolate
    ld a,c
    jp pl_bitmap_before_frame
before_sprites_interpolate:
    cp 1
    ret nz
    ld a,(_pl_player_sat_count)
    or a
    ret z
    ld c,a
    ld a,(previous_valid)
    or a
    ret z
    xor a
    ld (middle_camera_valid),a
    ld a,(scroll_changed)
    or a
    jr z,interpolate_player
    ld hl,(wanted)
    ld de,(previous_scroll)
    or a
    sbc hl,de
    ld a,h
    or a
    ret nz
    ld a,l
    cp 2
    ret nz
    ld a,e
    and 7
    cp 7
    ret z
    ld a,e
    inc a
    ld (middle_camera),a
    ld a,1
    ld (middle_camera_valid),a
interpolate_player:
    ld a,(_penguin+1)
    ld hl,previous_x
    sub (hl)
    call half_delta
    ret c
    ld (delta_x),a
    ld a,(_penguin+5)
    inc hl
    sub (hl)
    call half_delta
    ret c
    ld (delta_y),a
    ld hl,delta_x
    or (hl)
    ld hl,middle_camera_valid
    or (hl)
    ret z
    ld hl,_sat_shadow
    ld de,intermediate_sat
    ld b,c
shift_player_sat:
    ld a,(delta_y)
    add a,(hl)
    cp 0d8h
    ret z
    ld (de),a
    inc hl
    inc de
    ld a,(delta_x)
    add a,(hl)
    ld (de),a
    inc hl
    inc de
    ld a,(hl)
    ld (de),a
    inc hl
    inc de
    ld a,(hl)
    ld (de),a
    inc hl
    inc de
    djnz shift_player_sat
    push bc
    call wait_vblank
    di
    ld a,2
    out (99h),a
    ld a,8eh
    out (99h),a
    ld a,(_pl_sprite_active_page)
    ld de,0aa00h
    or a
    jr z,upload_intermediate
    ld d,0aeh
upload_intermediate:
    ld a,(middle_camera_valid)
    or a
    jr z,intermediate_coords
    ld a,(middle_camera)
    out (99h),a
    ld a,97h
    out (99h),a
intermediate_coords:
    pop bc
    ld a,c
    add a,a
    add a,a
    ld hl,intermediate_sat
    call sms2msx_vdp_upload_page_regs
    ei
    ld hl,(_pl_video_intermediate_frames)
    inc hl
    ld (_pl_video_intermediate_frames),hl
    ret

half_delta:
    cp 9
    jr c,half_in_range
    cp 248
    jr nc,half_negative
    scf
    ret
half_negative:
    inc a
half_in_range:
    sra a
    or a
    ret

pl_video_present:
    ld hl,(wanted)
    ld (previous_scroll),hl
    ld a,(_penguin+1)
    ld (previous_x),a
    ld a,(_penguin+5)
    ld (previous_y),a
    ld a,1
    ld (previous_valid),a
    ld a,pl_video_option
    cp 6
    jr nz,stage_background
    ld a,(present_size)
    or a
    jr z,draw_bitmap_player
    di
    call sms2msx_vdp_wait_command
    call pl_bitmap_transfer
    ei
draw_bitmap_player:
    call pl_bitmap_draw_player
    call pl_bitmap_draw_clock
    jr stage_sprites
stage_background:
    cp 5
    jr nz,stage_sprites
    ld a,(present_size)
    cp 2
    jr c,stage_sprites
    ; Protect the VRAM address latch during the streamed bitmap row.
    di
    call pl_bitmap_transfer
    ei
stage_sprites:
    ld a,(_pl_sprite_active_page)
    ld b,a
    ld a,(_pl_sprite_stage_page)
    xor b
    ld (switch_page),a
    jr z,wait_present
    call banked_call
    defw _pl_upload_staged_sprites,2
wait_present:
    ld a,pl_video_option
    cp 6
    jp z,bitmap_present
    call wait_vblank
    di
    ld a,pl_video_option
    cp 5
    jr nz,screen4_background
    call pl_bitmap_transfer
    jr upload_pnt
screen4_background:
    ld a,(bg_anim_upload_sections)
    or a
    jr z,upload_pnt
    ld a,(present_size)
    or a
    jr nz,upload_pnt
    ld a,(switch_page)
    or a
    jr nz,upload_background
    ld a,(_pl_color_run_count)
    or a
    jr nz,upload_pnt
upload_background:
    ld hl,bg_anim_patterns
    push hl
    ld hl,bg_anim_colors
    push hl
    call banked_call
    defw _pl_bg_anim_upload_vram,6
    pop hl
    pop hl
    ld hl,bg_anim_upload_sections
    dec (hl)
upload_pnt:
    ld a,2
    out (99h),a
    ld a,8eh
    out (99h),a
    ld a,(present_size)
    or a
    jr z,upload_scroll
    ld de,(present_address)
    ld hl,(present_bytes)
    call sms2msx_vdp_upload_page_regs
upload_scroll:
    ld a,(scroll_changed)
    or a
    jr z,upload_sprites
    ld a,(wanted)
    out (99h),a
    ld a,97h
    out (99h),a
upload_sprites:
    ld a,(switch_page)
    or a
    jr z,upload_active_sat
    call publish_sprite_page
    jr status_vblank
upload_active_sat:
    ld a,(_pl_sprite_active_page)
    ld de,0aa00h
    or a
    jr z,sat_size
    ld d,0aeh
sat_size:
    ld a,(_packed)
    cp 32
    jr nc,sat_length
    inc a
sat_length:
    add a,a
    add a,a
    ld hl,_sat_shadow
    call sms2msx_vdp_upload_page_regs
    xor a
color_run:
    ld hl,_pl_color_run_count
    cp (hl)
    jr z,status_vblank
    push af
    ld e,a
    ld d,0
    ld hl,_pl_color_run_size
    add hl,de
    ld a,(hl)
    add a,a
    add a,a
    add a,a
    add a,a
    push af
    ld hl,_pl_color_run_first
    add hl,de
    ld l,(hl)
    ld h,0
    add hl,hl
    add hl,hl
    add hl,hl
    add hl,hl
    push hl
    ld de,0a800h
    ld a,(_pl_sprite_active_page)
    or a
    jr z,color_address
    ld d,0ach
color_address:
    add hl,de
    ex de,hl
    pop hl
    ld bc,_color_shadow
    add hl,bc
    pop af
    call sms2msx_vdp_upload_page_regs
    pop af
    inc a
    jr color_run
status_vblank:
    ld hl,(_pl_video_full_frames)
    inc hl
    ld (_pl_video_full_frames),hl
    ld a,2
    out (99h),a
    ld a,8fh
    out (99h),a
    in a,(99h)
    ld c,a
    xor a
    out (99h),a
    ld a,8fh
    out (99h),a
record_vblank:
    ei
    bit 6,c
    jr z,vblank_overrun
    ld hl,(good_frames)
    inc hl
    ld (good_frames),hl
    ret
vblank_overrun:
    ld hl,(_line_overrun)
    inc hl
    ld (_line_overrun),hl
    ld hl,(first_vblank_miss)
    ld a,h
    or l
    ret nz
    ld hl,(_frame_count)
    ld (first_vblank_miss),hl
    ret

; Prepare the whole register packet before choosing a publication line.
bitmap_present:
    di
    call sms2msx_vdp_wait_command
    call pl_bitmap_next_page
    ld a,(wanted)
    ld d,a
    ld a,(_pl_sprite_stage_page)
    add a,a
    add a,a
    add a,a
    add a,57h
    ld b,a
    call bitmap_vblank_open
    jr nc,bitmap_wait_edge
    ; Recheck after returning from the scanline synchronizer.
    in a,(99h)
    bit 6,a
    jr nz,pl_bitmap_flip
bitmap_wait_edge:
    ld a,pl_adaptive_game
    or a
    jr z,bitmap_normal_edge
    xor a
    out (99h),a
    ld a,8fh
    out (99h),a
    ld a,(0fc9eh)
    ld c,a
adaptive_video_edge:
    ei
    halt
    di
    ld a,(0fc9eh)
    cp c
    jr z,adaptive_video_edge
    jr bitmap_fresh_edge
bitmap_normal_edge:
    call wait_vblank
bitmap_fresh_edge:
    di
    ; A pending BIOS interrupt can arrive at the end of vertical blank.
    ; Recheck VR at horizontal retrace before committing the new page.
    call bitmap_check_retrace
    jr nc,bitmap_wait_edge
pl_bitmap_flip:
    ld a,e
    out (99h),a
    ld a,82h
    out (99h),a
    ld a,d
    out (99h),a
    ld a,97h
    out (99h),a
    ld a,b
    out (99h),a
    ld a,85h
    out (99h),a
    ; Sample VR directly after the packet, then update the software state.
    in a,(99h)
    ld c,a
    xor a
    out (99h),a
    ld a,8fh
    out (99h),a
    ld a,(0fc9eh)
    ld (bitmap_jiffy),a
    call pl_bitmap_commit_page
    ld a,(_pl_sprite_stage_page)
    ld (_pl_sprite_active_page),a
    ld hl,(_pl_video_full_frames)
    inc hl
    ld (_pl_video_full_frames),hl
    jp record_vblank

; Accept a new vertical blank while the CPU was preparing the pages.
; Lock to the start of horizontal retrace and check VR again
; so the six port writes fit on the same blank line.
bitmap_vblank_open:
    ld a,(0fc9eh)
    ld hl,bitmap_jiffy
    sub (hl)
    ret z
    cp 1
    jr z,bitmap_check_retrace
    or a
    ret
bitmap_check_retrace:
    ld a,2
    out (99h),a
    ld a,8fh
    out (99h),a
    in a,(99h)
    bit 6,a
    jr z,bitmap_window_closed
bitmap_wait_active_x:
    in a,(99h)
    bit 5,a
    jr nz,bitmap_wait_active_x
bitmap_wait_hr:
    in a,(99h)
    bit 5,a
    jr z,bitmap_wait_hr
    bit 6,a
    jr z,bitmap_window_closed
    scf
    ret
bitmap_window_closed:
    xor a
    out (99h),a
    ld a,8fh
    out (99h),a
    or a
    ret

; Optional timing fixture, about 1 ms at 3.58 MHz.
reserve_sound_cycles:
    ld b,0
sound_reserve_first:
    djnz sound_reserve_first
    ld b,19
sound_reserve_tail:
    djnz sound_reserve_tail
    ret

SECTION bss_compiler
switch_page: defs 1
bitmap_jiffy: defs 1
previous_valid: defs 1
previous_x: defs 1
previous_y: defs 1
previous_scroll: defs 2
middle_camera: defs 1
middle_camera_valid: defs 1
delta_x: defs 1
delta_y: defs 1
intermediate_sat: defs 32
_pl_video_full_frames: defs 2
_pl_video_intermediate_frames: defs 2
