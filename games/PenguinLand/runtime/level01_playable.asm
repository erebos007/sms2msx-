; Fixed-bank cartridge entry. Prepare WORLD, actor and PNT state before
; VBlank, publish while the VDP is idle, then acknowledge the transfer.
SECTION code_compiler
PUBLIC _main, _penguin, _player_facing_right, _input_last, _input_trig
PUBLIC _previous_trigger, _penguin_frame, _idle_clock, _pl_player_scroll_px
PUBLIC _read_direction, _read_jump, _level_classes, _level_world, _world
PUBLIC _row_buffer, _banked_gfx_offset, _banked_gfx_kind
PUBLIC _sat_shadow, _color_shadow, _packed, _dropped_d8, _color_updates
PUBLIC _frame_count, _row_count, _dirty_count, _recovery_count, _line_overrun
PUBLIC _pl_level01_results, _pl_round_lives, _pl_miss_ticks, _pl_level01_dig_enabled
PUBLIC wait_vblank, publish_sprite_page, present_address, present_bytes, present_size
PUBLIC wanted, scroll_changed, bg_anim_upload_sections, bg_anim_patterns, bg_anim_colors
PUBLIC good_frames, first_vblank_miss
EXTERN banked_call, pl_video_present, pl_video_init, pl_video_before_sprites
EXTERN pl_bitmap_begin_frame, pl_fast_game, pl_fast_period, pl_adaptive_game
EXTERN sms2msx_vdp_wait_command, pl_bitmap_transfer
EXTERN pl_psg_reset, pl_psg_install_irq, pl_psg_button2, pl_psg_request
EXTERN pl_title_start, pl_transition_intro, pl_demo_sample, pl_frontend_trigger, pl_finale_start
PUBLIC pl_demo_elapsed, demo_held, pl_demo_active, pl_read_jump_live, pl_editor_active
EXTERN pl_editor_prepare
EXTERN pl_music_start_round, pl_music_start_clear
EXTERN _sms_banked_copy_world, _sms_banked_copy_classes, _sms_banked_load_round02
EXTERN _sms_banked_copy_c0_graphics, _sms_banked_copy_b2_graphics
EXTERN _sms_banked_stage_gfx, _sms_banked_copy_bg_anim, _pl_postmap_upload_gfx
EXTERN pl_give_up_ticks, pl_give_up_frozen, pl_music_fade_start
EXTERN _pl_b2_live_init, _pl_b2_live_step, _pl_b2_live_step_bios, _pl_b2_live_report
EXTERN _pl_c0_live_reset, _pl_c0_live_service, _pl_blocks_service
EXTERN _pl_actor_init, _pl_gameplay_step
EXTERN _pl_player_vx_fp, _pl_player_vy_fp, _pl_player_stride
EXTERN _pl_player_ground_frame, _pl_player_idle_phase, _pl_player_air_phase
EXTERN _pl_player_air_clock, _pl_player_run_counter, _pl_player_run_flag
EXTERN _pl_player_horizontal_previous, _pl_player_reset_dig, _pl_player_start_dig, _pl_reset_egg_contact
EXTERN _pl_player_dig_frame
EXTERN _pl_player_on_egg, _pl_onegg_stun, _pl_onegg_jump_modifier
EXTERN _pl_onegg_contact, _pl_onegg_contact_id
EXTERN _pl_preview_egg_init, _pl_preview_egg_tick
EXTERN _pl_preview_egg_state, _pl_preview_egg_y, _pl_preview_egg_world_y
EXTERN _pl_preview_egg_outcome, _pl_preview_egg_falls, _pl_preview_round_won
EXTERN _pl_preview_round_lost
EXTERN _pl_round_time_reset, _pl_round_time_tick, _pl_round_number, _pl_round_score_bcd
EXTERN _pl_level_cameel_reset, _pl_level_cameel_service
EXTERN pl_bonus_frozen, pl_bonus_reverse, _pl_round_bonus_service
EXTERN _pl_level_gangow_reset, _pl_level_gangow_service, _pl_level_apply_hazard_terrain
EXTERN _pl_bg_anim_init, _pl_bg_anim_tick, _pl_bg_anim_frame, _pl_bg_anim_upload_vram
EXTERN _pl_ending_begin_bitmap, pl_video_option
EXTERN _pl_ending_begin, _pl_ending_step, _pl_ending_done, _pl_ending_address
EXTERN _pl_ending_bytes, _pl_ending_size
EXTERN pl_sprite_cache_reset, _pl_prepare_actors, _pl_upload_staged_sprites
EXTERN _pl_sprite_active_page, _pl_sprite_stage_page, _pl_color_run_count
EXTERN _pl_color_run_first, _pl_color_run_size
EXTERN _pl_pnt_dirty_reset, _pl_pnt_frame_scheduler_init, _pl_pnt_frame_prepare
EXTERN _pl_pnt_frame_commit, _sms2msx_pnt_chunk_reset, _sms2msx_pnt_chunk_begin_limited
EXTERN _sms2msx_pnt_chunk_peek, _sms2msx_pnt_chunk_ack
EXTERN _sms2msx_vdp_set_palette, _sms2msx_vdp_upload_ram_atomic
EXTERN _sms2msx_vdp_blank, _sms2msx_vdp_unblank
EXTERN sms2msx_vdp_write_address_regs, sms2msx_vdp_upload_page_regs
EXTERN level01_v9938_play_palette, level02_v9938_play_palette
EXTERN pl_campaign_load, pl_campaign_palette, pl_round_limit

defc WORLD_BYTES = 3520
defc SAT_BYTES = 128
defc RESULT_BYTES = 48
defc SCROLL_LIMIT = 784
defc CTX_TERRAIN = 28
defc TX_KIND = 9
defc TX_ADDRESS = 11
defc TX_SIZE = 13
defc TX_BYTES = 14
defc TX_REV = 46
defc Q_REV = 34

_main:
    call pl_psg_install_irq
title_new_game:
    call pl_psg_reset
    xor a
    ld (pl_demo_active),a
    ld (pl_editor_active),a
    ld hl,_pl_round_score_bcd
    ld (hl),a
    inc hl
    ld (hl),a
    inc hl
    ld (hl),a
    ld a,3
    ld (_pl_round_lives),a
    ld a,1
    ld (_pl_round_number),a
    call pl_title_start
    ld (pl_demo_active),a
reset_round:
    call pl_psg_reset
    xor a
    ld (fast_fraction),a
    ld hl,reset_start
    ld de,reset_start+1
    ld bc,reset_end-reset_start-1
    ld (hl),0
    ldir
    call banked_call
    defw _pl_bg_anim_init,6
    ld hl,_pl_level01_results
    ld de,_pl_level01_results+1
    ld bc,RESULT_BYTES-1
    ld (hl),0
    ldir
    ld a,(pl_editor_active)
    or a
    jr z,load_builtin_round
    call banked_call
    defw pl_editor_prepare,14
    jr terrain_assets
load_builtin_round:
    ld a,pl_video_option
    cp 6
    jr z,load_campaign_round
    ld a,(_pl_round_number)
    cp 2
    jr z,load_round_two
    jr nc,load_campaign_round
load_round_one:
    ld hl,_level_world
    push hl
    call banked_call
    defw _sms_banked_copy_world,3
    pop hl
    ld hl,_level_classes
    push hl
    call banked_call
    defw _sms_banked_copy_classes,3
    pop hl
    jr terrain_assets
load_round_two:
    ld hl,_level_world
    push hl
    ld hl,_level_classes
    push hl
    call banked_call
    defw _sms_banked_load_round02,3
    pop hl
    pop hl
    jr terrain_assets
load_campaign_round:
    call pl_campaign_load
terrain_assets:
    ld hl,_level_world
    ld (_world),hl
    ld hl,0
    ld (_world+2),hl
    ld hl,c0_phase_graphics
    push hl
    call banked_call
    defw _sms_banked_copy_c0_graphics,3
    pop hl
    ld hl,b2_phase_graphics
    push hl
    call banked_call
    defw _sms_banked_copy_b2_graphics,3
    pop hl
    ld hl,b2_live
    push hl
    ld hl,_level_classes
    push hl
    ld hl,_world
    push hl
    ld hl,dirty
    push hl
    ld hl,scheduler
    push hl
    ld hl,b2_phase_graphics
    push hl
    call banked_call
    defw _pl_b2_live_init,7
    pop hl
    pop hl
    pop hl
    pop hl
    pop hl
    pop hl
    call gameplay_init
    ld hl,c0_phase_graphics
    push hl
    call banked_call
    defw _pl_c0_live_reset,1
    pop hl
    call banked_call
    defw _pl_preview_egg_init,4
    call banked_call
    defw _pl_round_time_reset,6
    call banked_call
    defw _pl_level_cameel_reset,6
    ld hl,_level_classes
    push hl
    call banked_call
    defw _pl_level_gangow_reset,7
    pop hl
    call banked_call
    defw configure_display,4
    call pl_video_init

    ld hl,dirty
    push hl
    call banked_call
    defw _pl_pnt_dirty_reset,4
    pop hl
    ld hl,scheduler
    push hl
    ld hl,0
    push hl
    call banked_call
    defw _pl_pnt_frame_scheduler_init,4
    pop hl
    pop hl
    ld hl,slice
    push hl
    call banked_call
    defw _sms2msx_pnt_chunk_reset,4
    pop hl
    call pl_sprite_cache_reset
    xor a
    ld (_pl_sprite_active_page),a
    ld hl,0
    push hl
    call banked_call
    defw _pl_prepare_actors,2
    pop hl
    call banked_call
    defw _pl_upload_staged_sprites,2
    di
    in a,(99h)
    call publish_sprite_page
    xor a
    out (99h),a
    ld a,97h
    out (99h),a
    call _sms2msx_vdp_unblank
    ld a,0e2h
    out (99h),a
    ld a,81h
    out (99h),a
    ei
    ld a,(0fc9eh)
    ld (adaptive_deadline),a
    xor a
    ld (adaptive_skipped),a
    call pl_music_start_round
    ld a,(0fc9eh)
    ld (demo_jiffy),a
    ld hl,0
    ld (pl_demo_elapsed),hl
    ld a,l
    ld (demo_held),a

main_loop:
    ld a,pl_adaptive_game
    or a
    jr nz,main_tick
    ld a,pl_video_option
    cp 6
    call z,pl_bitmap_begin_frame
    call load_fast_budget
main_tick:
    ld a,pl_adaptive_game
    or a
    call nz,adaptive_wait_tick
    ld a,(pl_editor_active)
    or a
    jr z,main_demo_tick
    ld a,7
    call 0141h
    bit 2,a
    jp z,title_new_game
main_demo_tick:
    ld a,(pl_demo_active)
    or a
    jr z,main_play_frame
    call demo_tick
    jp c,title_new_game
main_play_frame:
    call run_one_frame
    jp c,frame_failed
    call write_telemetry
    ld a,(pl_give_up_ticks+1)
    or a
    jp nz,round_miss
    ld a,(_pl_preview_round_won)
    or a
    jp nz,round_complete
    ld a,(_pl_preview_round_lost)
    or a
    jp nz,round_miss
    ld a,pl_adaptive_game
    or a
    jr nz,main_tick
    ld a,(fast_extra_ticks)
    or a
    jr z,main_loop
    dec a
    ld (fast_extra_ticks),a
    jr main_tick
; The fractional profile adds a second extra tick at its configured interval.
load_fast_budget:
    ld a,pl_fast_game
    ld b,a
    ld a,pl_fast_period
    or a
    ld a,b
    jr z,save_fast_budget
    ld hl,fast_fraction
    inc (hl)
    ld a,(hl)
    cp pl_fast_period
    ld a,b
    jr c,save_fast_budget
    ld (hl),0
    inc a
save_fast_budget:
    ld (fast_extra_ticks),a
    ret

; Tempo follows the BIOS VBlank count. Limit catch-up to four ticks.
adaptive_wait_tick:
    ld hl,adaptive_deadline
adaptive_wait_next:
    di
    ld a,(0fc9eh)
    sub (hl)
    jp p,adaptive_tick_ready
    ei
    halt
    jr adaptive_wait_next
adaptive_tick_ready:
    cp 4
    jr c,adaptive_consume
    ld a,(0fc9eh)
    sub 3
    ld (hl),a
adaptive_consume:
    inc (hl)
    ei
    ret

; Read the recorded input once per two hardware VBlanks, as Joypad_Read does.
demo_tick:
    call pl_frontend_trigger
    scf
    ret nz
    ld a,(demo_jiffy)
    ld b,a
    ld a,(0fc9eh)
    ld (demo_jiffy),a
    sub b
    ret z
    ld e,a
    ld d,0
    ld hl,(pl_demo_elapsed)
    add hl,de
    ld (pl_demo_elapsed),hl
    ld a,h
    cp 4
    ccf
    ret c
    call banked_call
    defw pl_demo_sample,8
    ld a,l
    ld (demo_held),a
    or a
    ret

frame_failed:
    ld a,0e1h
    ld (_pl_level01_results),a
    ld a,(pending_failures)
    ld (_pl_level01_results+1),a
    ld hl,(_frame_count)
    ld (_pl_level01_results+2),hl
failed_halt:
    halt
    jr failed_halt

round_complete:
    ld a,(pl_demo_active)
    or a
    jp nz,title_new_game
    call pl_psg_reset
    call pl_music_start_clear
    ld a,2
    ld (_pl_level01_results+39),a
    xor a
    ld (bg_anim_upload_sections),a
    ld (scroll_changed),a
    ld hl,(pixel)
    push hl
    ld a,pl_video_option
    cp 5
    jr nc,ending_bitmap
    call banked_call
    defw _pl_ending_begin,1
    jr ending_ready
ending_bitmap:
    call banked_call
    defw _pl_ending_begin_bitmap,1
ending_ready:
    pop hl
ending_loop:
    ld a,pl_video_option
    cp 6
    call z,pl_bitmap_begin_frame
    call load_fast_budget
ending_tick:
    ld hl,(_frame_count)
    inc hl
    ld (_frame_count),hl
    call banked_call
    defw _pl_ending_step,1
    ld a,(fast_extra_ticks)
    or a
    jr z,ending_present
    dec a
    ld (fast_extra_ticks),a
    ld a,(_pl_ending_size)
    ld hl,_pl_ending_done
    or (hl)
    jr z,ending_tick
ending_present:
    ld hl,(pixel)
    ld (wanted),hl
    ld a,(_pl_ending_size)
    call pl_video_before_sprites
    ld hl,(wanted)
    push hl
    call banked_call
    defw _pl_prepare_actors,2
    pop hl
    ld hl,(_pl_ending_address)
    ld (present_address),hl
    ld hl,_pl_ending_bytes
    ld (present_bytes),hl
    ld a,(_pl_ending_size)
    ld (present_size),a
    call pl_video_present
    ld a,(_pl_ending_done)
    or a
    jr z,ending_loop
    ld hl,(_line_overrun)
    ld (_pl_level01_results+10),hl
    ld a,3
    ld (_pl_level01_results+39),a
    ld a,(pl_editor_active)
    or a
    jp nz,title_new_game
    ld a,(_pl_round_number)
    cp pl_round_limit
    jr nc,wait_after_ending
    ld b,8
    ld a,pl_fast_game
    or a
    jr z,ending_pause
    ld b,4
ending_pause:
    call wait_vblank
    djnz ending_pause
    ld hl,_pl_round_number
    inc (hl)
    ld a,1
    call pl_transition_intro
    jp reset_round
wait_after_ending:
    ld a,4
    call pl_transition_intro
    call pl_finale_start
    jp title_new_game

round_miss:
    ld a,(pl_demo_active)
    or a
    jp nz,title_new_game
    call banked_call
    defw pl_music_fade_start,7
    ld a,90h
    call pl_psg_request
    ld a,1
    ld (_pl_level01_results+39),a
    ld a,240
    ld (_pl_miss_ticks),a
miss_pause:
    call wait_vblank
    ld hl,_pl_miss_ticks
    dec (hl)
    jr nz,miss_pause
    ld hl,_pl_round_lives
    dec (hl)
    jr z,last_life_lost
    xor a
    call pl_transition_intro
    jp reset_round
last_life_lost:
    ld a,pl_video_option
    cp 6
    jr nz,legacy_game_over
    ld a,3
    call pl_transition_intro
    jp title_new_game
legacy_game_over:
    call show_game_over
release_current_press:
    call _read_jump
    ld a,l
    or a
    jr z,wait_new_press
    call wait_vblank
    jr release_current_press
wait_new_press:
    call _read_jump
    ld a,l
    or a
    jr nz,release_new_press
    call wait_vblank
    jr wait_new_press
release_new_press:
    call _read_jump
    ld a,l
    or a
    jp z,new_game
    call wait_vblank
    jr release_new_press
; The last life leaves the game waiting for a fresh trigger. Give that
; state its own screen and let reset_round restore the gameplay display.
show_game_over:
    xor a
    call 005fh               ; CHGMOD, 40-column text
    ; Reuse the text mode with a legible palette after the gameplay colors.
    di
    xor a
    out (99h),a
    ld a,90h
    out (99h),a
    xor a
    out (9ah),a
    out (9ah),a
    ld a,15
    out (99h),a
    ld a,90h
    out (99h),a
    ld a,77h
    out (9ah),a
    ld a,7
    out (9ah),a
    ld a,0f0h
    out (99h),a
    ld a,87h
    out (99h),a
    ei
    ld hl,game_over_text
game_over_character:
    ld a,(hl)
    or a
    ret z
    inc hl
    push hl
    call 00a2h               ; CHPUT
    pop hl
    jr game_over_character

game_over_text:
    defb 12,13,10,13,10,13,10,13,10,13,10,13,10,13,10
    defm "               GAME OVER"
    defb 13,10,13,10
    defm "         PRESS FIRE TO PLAY AGAIN"
    defb 0

new_game:
    xor a
    ld hl,_pl_round_score_bcd
    ld (hl),a
    inc hl
    ld (hl),a
    inc hl
    ld (hl),a
    jp title_new_game

gameplay_init:
    ld hl,_penguin
    push hl
    ld hl,128
    push hl
    ld hl,64
    push hl
    call banked_call
    defw _pl_actor_init,6
    pop hl
    pop hl
    pop hl
    xor a
    ld (_pl_player_on_egg),a
    ld (_pl_onegg_stun),a
    ld (_pl_onegg_jump_modifier),a
    ld (_pl_onegg_contact),a
    ld (_pl_onegg_contact_id),a
    ld hl,0
    ld (_pl_player_vy_fp),hl
    ld (_pl_player_vx_fp),hl
    ld (_pl_player_stride),a
    ld (_pl_player_idle_phase),a
    ld (_pl_player_air_phase),a
    ld (_pl_player_run_counter),a
    ld (_pl_player_run_flag),a
    ld (_pl_player_horizontal_previous),a
    inc a
    ld (_pl_player_ground_frame),a
    ld a,4
    ld (_pl_player_air_clock),a
    call banked_call
    defw _pl_player_reset_dig,6
    call banked_call
    defw _pl_reset_egg_contact,6
    ret

_read_direction:
    ld a,(pl_demo_active)
    or a
    jr z,direction_live
    ld a,(demo_held)
    and 15
    ld e,a
    ld d,0
    ld hl,demo_directions
    add hl,de
    ld a,(hl)
    jr read_direction_done
direction_live:
    xor a
    call 00d5h
    or a
    jr nz,read_direction_done
    ld a,1
    call 00d5h
read_direction_done:
    ld c,a
    ld a,(pl_bonus_reverse)
    or a
    ld a,c
    jr z,direction_ready
    cp 2
    jr c,direction_ready
    ld a,10
    sub c
direction_ready:
    ld l,a
    ld h,0
    ret
demo_directions:
    defb 0,1,5,0,7,8,6,7,3,2,4,3,0,1,5,0

_read_jump:
    ld a,(pl_demo_active)
    or a
    jr z,pl_read_jump_live
    ld a,(demo_held)
    and 10h
    jr read_jump_done
pl_read_jump_live:
    xor a
    call 00d8h
    or a
    jr nz,read_jump_done
    ld a,1
    call 00d8h
read_jump_done:
    ld l,a
    ld h,0
    ret

wait_vblank:
    push bc
    di
    ld a,(0fc9eh)
    ld c,a
wait_edge:
    ei
    halt
    ld a,(0fc9eh)
    cp c
    jr z,wait_edge
    pop bc
    ret

; Cold display setup. Nested uploads restore the caller's bank.
SECTION CODE_4
configure_display:
    ld a,4
    call 005fh
    di
    in a,(99h)
    call _sms2msx_vdp_blank
    ld hl,level01_v9938_play_palette
    ld a,(_pl_round_number)
    cp 2
    jr c,upload_palette
    ld hl,level02_v9938_play_palette
    jr z,upload_palette
    ld hl,pl_campaign_palette
upload_palette:
    push hl
    ld hl,16
    push hl
    call _sms2msx_vdp_set_palette
    pop hl
    pop hl
    ld hl,display_registers
    ld b,9
display_register_loop:
    ld a,(hl)
    out (99h),a
    inc hl
    ld a,(hl)
    out (99h),a
    inc hl
    djnz display_register_loop
    in a,(99h)
    ei
    ld de,2000h
graphics_section:
    push de
    xor a
    call upload_banked_gfx
    pop de
    push de
    set 6,d
    ld a,1
    call upload_banked_gfx
    pop hl
    ld de,800h
    add hl,de
    ex de,hl
    ld a,d
    cp 40h
    jr c,graphics_section
    call banked_call
    defw _pl_postmap_upload_gfx,6
    ; Copy the initial ring before making the screen visible.
    di
    xor a
    ld de,8000h
    call sms2msx_vdp_write_address_regs
    ld hl,_level_world
    ld bc,0098h
    otir
    otir
    otir
    otir
    ei
    ret
display_registers:
    defb 0,87h,20h,82h,0ffh,83h,7,84h,57h,85h
    defb 14h,86h,1,8ah,1,8bh,0,8fh

; DE VRAM base, A=pattern/color plane. Bank 3 stages sixteen bytes.
upload_banked_gfx:
    ld (_banked_gfx_kind),a
    ld hl,0
    ld (_banked_gfx_offset),hl
gfx_block:
    push de
    call banked_call
    defw _sms_banked_stage_gfx,3
    pop de
    push de
    ld hl,0
    push hl
    push de
    ld hl,_row_buffer
    push hl
    ld hl,16
    push hl
    call _sms2msx_vdp_upload_ram_atomic
    pop hl
    pop hl
    pop hl
    pop hl
    pop hl
    ld de,16
    add hl,de
    push hl
    ld hl,(_banked_gfx_offset)
    add hl,de
    ld (_banked_gfx_offset),hl
    ld de,880
    or a
    sbc hl,de
    pop de
    jr c,gfx_block
    ret

SECTION code_compiler
run_one_frame:
    ld hl,(_frame_count)
    inc hl
    ld (_frame_count),hl
    call banked_call
    defw _pl_round_time_tick,6
    ld hl,(pixel)
    ld (_pl_player_scroll_px),hl
    ld a,(pl_bonus_frozen)
    ld (bonus_pause_frame),a
    or a
    jp nz,service_frozen_bonus
    ld a,(scheduler+1)
    or a
    jr nz,service_player
    ld hl,b2_live+CTX_TERRAIN
    push hl
    ld a,(scheduler)
    ld l,a
    ld h,0
    push hl
    call banked_call
    defw _pl_c0_live_service,1
    pop hl
    pop hl
service_player:
    call banked_call
    defw _pl_gameplay_step,6
    ld a,(b2_live+56)
    push af
    ld hl,b2_live
    push hl
    ld a,(_input_trig)
    ld l,a
    ld h,0
    push hl
    ld a,(_pl_player_dig_frame)
    ld b,a
    ld a,(_penguin+9)
    or b
    ld a,0
    jr nz,button_contact
    ld a,(_penguin+10)
button_contact:
    ld l,a
    push hl
    ld a,(_penguin+1)
    add a,8
    ld l,a
    push hl
    ld hl,(_penguin+5)
    ld de,16
    add hl,de
    push hl
    ld a,(pl_demo_active)
    or a
    jr z,button_facing
    ld a,(demo_held)
    and 20h
    ld l,a
    ld h,0
    push hl
button_facing:
    ld a,(_player_facing_right)
    ld l,a
    ld h,0
    push hl
    ld a,(scheduler)
    ld l,a
    add hl,hl
    add hl,hl
    add hl,hl
    push hl
    ld a,(pl_demo_active)
    or a
    jr z,button_live
    call banked_call
    defw _pl_b2_live_step,7
    pop hl
    jr button_step_done
button_live:
    call banked_call
    defw _pl_b2_live_step_bios,7
button_step_done:
    pop hl
    pop hl
    pop hl
    pop hl
    pop hl
    pop hl
    pop hl
    pop af
    ld hl,b2_live+56
    cp (hl)
    jr z,service_egg
    ld a,(b2_live+60)
    sub 2
    cp 3
    jr nc,service_egg
    cp 2
    call nz,pl_psg_button2
    call banked_call
    defw _pl_player_start_dig,6
service_egg:
    ld a,(_pl_preview_egg_state)
    push af
    ld hl,_level_classes
    push hl
    ld hl,(pixel)
    push hl
    call banked_call
    defw _pl_preview_egg_tick,4
    pop hl
    pop hl
    pop af
    cp 13h
    jr nz,service_blocks
    ld a,(_pl_preview_egg_state)
    cp 13h
    jr z,service_blocks
    cp 14h
    jr z,egg_landing_sound
    cp 12h
    jr nz,egg_camera_after_fall
    ld a,(_pl_preview_round_won)
    or a
    jr nz,egg_camera_after_fall
egg_landing_sound:
    ld a,8dh
    call pl_psg_request
egg_camera_after_fall:
    ld hl,(_pl_preview_egg_world_y)
    ld de,80
    or a
    sbc hl,de
    jr c,service_blocks
    ld de,(pixel)
    push hl
    sbc hl,de
    pop hl
    jr c,service_blocks
    jr z,service_blocks
    ld (_egg_camera_target),hl
service_blocks:
    ld hl,b2_live
    push hl
    ld a,(_penguin+10)
    ld l,a
    ld h,0
    push hl
    ld a,(_penguin+1)
    add a,8
    ld l,a
    push hl
    ld hl,(_penguin+5)
    ld de,16
    add hl,de
    push hl
    ld hl,(pixel)
    push hl
    call banked_call
    defw _pl_blocks_service,7
    pop hl
    pop hl
    pop hl
    pop hl
    pop hl
    jr tick_background
service_frozen_bonus:
    push hl
    call banked_call
    defw pl_give_up_frozen,7
    ld hl,1
    push hl
    call banked_call
    defw _pl_round_bonus_service,5
    pop hl
    pop hl
tick_background:
    call banked_call
    defw _pl_bg_anim_tick,6
    ld a,l
    or a
    jr z,choose_camera
    ; SCREEN 5 still advances the phase used by collision code.
    ld a,pl_video_option
    cp 5
    jr nc,choose_camera
    ld a,(_pl_bg_anim_frame)
    ld l,a
    ld h,0
    push hl
    ld hl,bg_anim_patterns
    push hl
    ld hl,bg_anim_colors
    push hl
    call banked_call
    defw _sms_banked_copy_bg_anim,3
    pop hl
    pop hl
    pop hl
    ld a,6
    ld (bg_anim_upload_sections),a
choose_camera:
    ld de,(pixel)
    ld a,(bonus_pause_frame)
    or a
    jr nz,keep_camera
    ld hl,(_egg_camera_target)
    or a
    sbc hl,de
    jr c,keep_camera
    ld a,h
    or a
    jr nz,max_camera_step
    ld a,l
    cp 3
    jr c,camera_delta
max_camera_step:
    ld a,2
camera_delta:
    ld l,a
    ld h,0
    add hl,de
    jr cap_camera
keep_camera:
    ex de,hl
cap_camera:
    ld de,SCROLL_LIMIT
    or a
    sbc hl,de
    jr nc,camera_limit
    add hl,de
    jr cap_pnt_step
camera_limit:
    ex de,hl
cap_pnt_step:
    ld a,(scheduler)
    inc a
    ld e,a
    ld d,0
    sla e
    rl d
    sla e
    rl d
    sla e
    rl d
    ; The request may enter the next row but may never skip a row.
    ld bc,8
    push de
    ex de,hl
    add hl,bc
    ex de,hl
    or a
    sbc hl,de
    pop bc
    jr nc,camera_row_limit
    add hl,de
    jr camera_ready
camera_row_limit:
    ld h,b
    ld l,c
camera_ready:
    ld (wanted),hl
    ld de,(pixel)
    or a
    sbc hl,de
    ld a,0
    jr z,store_scroll_change
    inc a
store_scroll_change:
    ld (scroll_changed),a
    ld a,(scheduler+1)
    or a
    jp nz,check_transfer
    ld hl,b2_live+CTX_TERRAIN
    push hl
    ld a,(scheduler)
    ld l,a
    ld h,0
    push hl
    call banked_call
    defw _pl_level_apply_hazard_terrain,7
    pop hl
    pop hl
    ld hl,(wanted)
    ld a,l
    and 0f8h
    or h
    rrca
    rrca
    rrca
    ld c,a
    ld a,(scheduler)
    cp c
    jr nz,prepare_transfer
    ld de,(dirty+32)
    ld a,d
    or e
    jr nz,prepare_transfer
    ; Same tile row, empty queue and no resync. Nothing to present or ack.
    ld hl,(dirty+Q_REV)
    ld (scheduler+TX_REV),hl
    jp check_transfer
prepare_transfer:
    ld hl,scheduler
    push hl
    ld hl,dirty
    push hl
    ld hl,_world
    push hl
    ld l,c
    ld h,0
    push hl
    call banked_call
    defw _pl_pnt_frame_prepare,4
    pop de
    pop de
    pop de
    pop de
    ld a,(scheduler+1)
    or a
    jp z,fail_transfer
    ld a,l
    or a
    jp z,check_transfer
    ld b,8
    cp 1
    jr nz,transfer_chunk_size
    ld b,32
transfer_chunk_size:
    ld hl,slice
    push hl
    ld hl,(scheduler+TX_ADDRESS)
    push hl
    ld hl,scheduler+TX_BYTES
    push hl
    ld a,(scheduler+TX_SIZE)
    ld l,a
    ld h,0
    push hl
    ld l,b
    push hl
    call banked_call
    defw _sms2msx_pnt_chunk_begin_limited,4
    pop de
    pop de
    pop de
    pop de
    pop de
    ld a,l
    or a
    jp z,fail_transfer
check_transfer:
    ld hl,(dirty+Q_REV)
    ld de,(scheduler+TX_REV)
    or a
    sbc hl,de
    jp nz,fail_transfer
    ld a,(bonus_pause_frame)
    or a
    jr nz,choose_video
    ld a,(scroll_changed)
    xor 1
    ld l,a
    ld h,0
    ld de,(pixel)
    push de
    push hl
    call banked_call
    defw _pl_level_gangow_service,7
    pop hl
    pop de
    ld a,(scroll_changed)
    xor 1
    ld l,a
    ld h,0
    push de
    push hl
    call banked_call
    defw _pl_level_cameel_service,6
    pop hl
    pop hl
choose_video:
    ld a,pl_adaptive_game
    or a
    jr nz,adaptive_choose_video
    ld a,(fast_extra_ticks)
    or a
    jr z,prepare_frame_video
    ld a,(slice+5)
    ld hl,_pl_preview_round_won
    or (hl)
    ld hl,_pl_preview_round_lost
    or (hl)
    ld hl,pl_give_up_ticks+1
    or (hl)
    jp z,commit_frame_state
    xor a
    ld (fast_extra_ticks),a
    jr prepare_frame_video
adaptive_choose_video:
    ld a,(_pl_preview_round_won)
    ld hl,_pl_preview_round_lost
    or (hl)
    ld hl,pl_give_up_ticks+1
    or (hl)
    jr nz,adaptive_render
    ld a,(adaptive_skipped)
    cp 3
    jr nc,adaptive_render
    ld a,(0fc9eh)
    ld hl,adaptive_deadline
    sub (hl)
    jp m,adaptive_render
    ld hl,adaptive_skipped
    inc (hl)
    ld a,1
    ld (adaptive_skip_video),a
    jr collect_frame_terrain
adaptive_render:
    xor a
    ld (adaptive_skipped),a
    ld (adaptive_skip_video),a
    call pl_bitmap_begin_frame
prepare_frame_video:
    ld a,(slice+5)
    call pl_video_before_sprites
    ld hl,(wanted)
    push hl
    call banked_call
    defw _pl_prepare_actors,2
    pop hl
collect_frame_terrain:
    xor a
    ld (present_size),a
    ld a,(slice+5)
    or a
    jr z,present_frame
    ld hl,slice
    push hl
    ld hl,present_address
    push hl
    ld hl,present_bytes
    push hl
    ld hl,present_size
    push hl
    call banked_call
    defw _sms2msx_pnt_chunk_peek,4
    pop de
    pop de
    pop de
    pop de
    ld a,l
    or a
    jp z,fail_transfer
present_frame:
    ld a,pl_adaptive_game
    or a
    jr z,publish_frame_video
    ld a,(adaptive_skip_video)
    or a
    jr z,publish_frame_video
    ld a,(present_size)
    or a
    jp z,commit_frame_state
    di
    call sms2msx_vdp_wait_command
    call pl_bitmap_transfer
    call sms2msx_vdp_wait_command
    ei
    jr commit_frame_state
publish_frame_video:
    call pl_video_present
commit_frame_state:
    ld a,(scheduler+1)
    or a
    jr z,store_camera
    ld a,(slice+5)
    or a
    jr z,commit_transfer
    ld hl,slice
    push hl
    call banked_call
    defw _sms2msx_pnt_chunk_ack,4
    pop de
    ld a,l
    or a
    jr z,store_camera
commit_transfer:
    ld a,(scheduler+TX_KIND)
    push af
    ld hl,scheduler
    push hl
    ld hl,dirty
    push hl
    ld hl,_world
    push hl
    call banked_call
    defw _pl_pnt_frame_commit,4
    pop de
    pop de
    pop de
    ld a,l
    or a
    ld hl,_row_count
    pop bc
    jp z,fail_transfer
    ld a,b
    cp 1
    jr z,count_transfer
    ld hl,_dirty_count
    cp 2
    jr z,count_transfer
    ld hl,_recovery_count
    cp 3
    jr nz,store_camera
count_transfer:
    inc (hl)
    jr nz,store_camera
    inc hl
    inc (hl)
store_camera:
    ld hl,(wanted)
    ld (pixel),hl
    or a
    ret
fail_transfer:
    ld hl,pending_failures
    inc (hl)
    jr nz,transfer_failed
    inc hl
    inc (hl)
transfer_failed:
    scf
    ret

publish_sprite_page:
    ld a,(_pl_sprite_stage_page)
    ld (_pl_sprite_active_page),a
    or a
    ld a,57h
    jr z,sat_register
    ld a,5fh
sat_register:
    out (99h),a
    ld a,85h
    out (99h),a
    ret

write_telemetry:
    ld a,0c7h
    ld (_pl_level01_results),a
    ld a,(_penguin+1)
    ld (_pl_level01_results+1),a
    ld a,(_penguin+5)
    ld (_pl_level01_results+2),a
    ld hl,(pixel)
    ld (_pl_level01_results+3),hl
    ld a,(_input_last)
    ld (_pl_level01_results+5),a
    ld a,(_input_trig)
    ld (_pl_level01_results+6),a
    ld hl,(_frame_count)
    ld (_pl_level01_results+7),hl
    ld a,(_penguin+10)
    ld (_pl_level01_results+9),a
    ld hl,(_line_overrun)
    ld (_pl_level01_results+10),hl
    ld a,(scheduler)
    ld (_pl_level01_results+12),a
    ld a,(pending_failures)
    ld (_pl_level01_results+13),a
    ld a,(_row_count)
    ld (_pl_level01_results+14),a
    ld a,(_packed)
    ld (_pl_level01_results+15),a
    ld hl,b2_live
    push hl
    call banked_call
    defw _pl_b2_live_report,7
    pop hl
    ld a,(_pl_preview_egg_state)
    ld (_pl_level01_results+35),a
    ld a,(_pl_preview_egg_y)
    ld (_pl_level01_results+36),a
    ld a,(_pl_preview_egg_outcome)
    ld (_pl_level01_results+37),a
    ld a,(_pl_preview_egg_falls)
    ld (_pl_level01_results+38),a
    ret

_pl_level01_dig_enabled: defb 1

SECTION bss_compiler
fast_extra_ticks: defs 1
fast_fraction: defs 1
adaptive_deadline: defs 1
adaptive_skipped: defs 1
adaptive_skip_video: defs 1
_row_buffer: defs 32
_banked_gfx_kind: defs 1
_banked_gfx_offset: defs 2
_level_world: defs WORLD_BYTES
_level_classes: defs WORLD_BYTES
c0_phase_graphics: defs 32
b2_phase_graphics: defs 24
_pl_level01_results: defs RESULT_BYTES
_sat_shadow: defs SAT_BYTES
_color_shadow: defs 512
_packed: defs 1
_world: defs 4
dirty: defs 36
scheduler: defs 50
slice: defs 39
b2_live: defs 62
_penguin: defs 11
bg_anim_patterns: defs 64
bg_anim_colors: defs 64
_pl_round_lives: defs 1
_pl_miss_ticks: defs 1
present_address: defs 2
present_bytes: defs 2
present_size: defs 1
scroll_changed: defs 1
wanted: defs 2
reset_start:
bonus_pause_frame: defs 1
_player_facing_right: defs 1
_previous_trigger: defs 1
_idle_clock: defs 1
_input_last: defs 1
_input_trig: defs 1
_penguin_frame: defs 1
_pl_player_scroll_px: defs 2
_dropped_d8: defs 2
good_frames: defs 2
_line_overrun: defs 2
_color_updates: defs 2
_row_count: defs 2
_dirty_count: defs 2
_recovery_count: defs 2
_frame_count: defs 2
pending_failures: defs 2
first_vblank_miss: defs 2
bg_anim_upload_sections: defs 1
_egg_camera_target: defs 2
pixel: defs 2
reset_end:

SECTION bss_compiler
pl_demo_active: defb 0
demo_held: defb 0
demo_jiffy: defb 0
pl_demo_elapsed: defw 0
pl_editor_active: defb 0
