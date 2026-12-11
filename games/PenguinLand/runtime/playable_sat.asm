; SCREEN 4 sprite descriptor assembly. The frame uses the SMS actor
; order, builds the SAT in RAM and stages only changed color runs.
SECTION CODE_2
EXTERN pl_video_option, pl_bitmap_offer_player
PUBLIC _pl_player_sat_count
PUBLIC _pl_prepare_actors, _pl_upload_staged_sprites
PUBLIC _pl_sprite_stage_page, _pl_sprite_active_page
PUBLIC _pl_color_run_count, _pl_color_run_first, _pl_color_run_size
EXTERN banked_call, pl_sprite_cache_resolve_regs, _sms2msx_vdp_upload_ram_atomic
EXTERN _sat_shadow, _color_shadow, _packed, _dropped_d8, _color_updates
EXTERN _penguin, _player_facing_right, _frame_count, _pl_player_scroll_px
EXTERN _pl_player_ground_frame, _pl_player_air_phase, _pl_player_reaction_frame
EXTERN _pl_player_dig_frame
EXTERN _pl_gangow_player_hidden, _pl_level_gangow, _pl_level_rock, _pl_level_bomb
EXTERN _pl_preview_round_lost, pl_give_up_ticks, pl_miss_egg_layer
EXTERN _pl_preview_egg_world_y, _pl_preview_egg_x, _pl_preview_egg_frame
EXTERN _pl_preview_egg_marker_screen_y, _pl_level_cameel, _pl_moving_blocks
EXTERN _pl_ending_active, _pl_ending_egg_visible, _pl_ending_bears_react
EXTERN _pl_ending_bears, _pl_round_bonuses, _pl_round_time_fp
EXTERN _pl_actor_layers, _pl_clock_backdrop, _pl_special_bonus_layers
EXTERN pl_shift_sprite_rows, pl_sprite_edge_flags
EXTERN _pl_player_pose_0, _pl_player_pose_1, _pl_player_pose_2, _pl_player_pose_3, _pl_player_pose_4

EXTERN _pl_sprite_palettes

defc LAYER_SKIP_EMPTY = 16
defc LAYER_VERTICAL = 32
defc LAYER_GRID = 64
defc GROUP_SLOTS = 14
defc BITMAP_GROUP_SLOTS = 24
defc GANGOW_BYTES = 19
defc BLOCK_BYTES = 11
defc BONUS_BYTES = 12

stage_color_runs:
    push ix
    push iy
    ld hl,6
    add hl,sp
    ld e,(hl)
    inc hl
    ld d,(hl)
    push de
    pop ix
    ld iy,_packed_colors
    ld bc,0
pl_colors_stage_next:
    ld a,(_packed)
    cp b
    jp z,pl_colors_stage_done
    ld a,(iy+0)
    cp (ix+0)
    jr nz,pl_colors_stage_diff
    ld a,(iy+1)
    cp (ix+1)
    jr nz,pl_colors_stage_diff
    ld c,0
    jp pl_colors_stage_advance
pl_colors_stage_diff:
    ld l,(iy+0)
    ld h,(iy+1)
    ld (ix+0),l
    ld (ix+1),h
    push bc
    ld a,h
    and 0c0h
    push af
    res 6,h
    res 7,h
    add hl,hl
    add hl,hl
    add hl,hl
    add hl,hl
    ld de,_pl_sprite_palettes
    add hl,de
    push hl
    ld l,b
    ld h,0
    add hl,hl
    add hl,hl
    add hl,hl
    add hl,hl
    ld de,_color_shadow
    add hl,de
    ex de,hl
    pop hl
    pop af
    jr nz,stage_shift_palette
    rept 16
    ldi
    endr
    jr stage_palette_done
stage_shift_palette:
    rlca
    rlca
    dec a
    call pl_shift_sprite_rows
stage_palette_done:
    pop bc
    ld a,c
    or a
    jr z,pl_colors_stage_new_run
    cp 15
    jr z,pl_colors_stage_new_run
    inc c
    ld a,(_pl_color_run_count)
    dec a
    jr pl_colors_stage_size
pl_colors_stage_new_run:
    ld a,(_pl_color_run_count)
    ld e,a
    ld d,0
    ld hl,_pl_color_run_first
    add hl,de
    ld (hl),b
    inc a
    ld (_pl_color_run_count),a
    dec a
    ld c,1
pl_colors_stage_size:
    ld e,a
    ld d,0
    ld hl,_pl_color_run_size
    add hl,de
    ld (hl),c
pl_colors_stage_advance:
    inc ix
    inc ix
    inc iy
    inc iy
    inc b
    jp pl_colors_stage_next
pl_colors_stage_done:
    pop iy
    pop ix
    ret

color_budget_exceeded:
    push ix
    push iy
    ld hl,6
    add hl,sp
    ld e,(hl)
    inc hl
    ld d,(hl)
    push de
    pop ix
    ld iy,_packed_colors
    ld a,(_packed)
    ld b,a
    ld c,0
    ld d,0
    or a
    jr z,pl_colors_budget_fit
pl_colors_budget_next:
    ld a,(iy+0)
    cp (ix+0)
    jr nz,pl_colors_budget_diff
    ld a,(iy+1)
    cp (ix+1)
    jr nz,pl_colors_budget_diff
    ld d,0
    jr pl_colors_budget_step
pl_colors_budget_diff:
    ld a,c
    inc a
    bit 0,d
    jr nz,pl_colors_budget_running
    add a,2
pl_colors_budget_running:
    cp 19
    jr nc,pl_colors_budget_full
    ld c,a
    ld d,1
pl_colors_budget_step:
    inc ix
    inc ix
    inc iy
    inc iy
    djnz pl_colors_budget_next
pl_colors_budget_fit:
    ld hl,0
    jr pl_colors_budget_done
pl_colors_budget_full:
    ld hl,1
pl_colors_budget_done:
    pop iy
    pop ix
    ret

_pl_prepare_actors:
    push ix
    push iy
    ld hl,6
    add hl,sp
    ld e,(hl)
    inc hl
    ld d,(hl)
    ld (_sat_scroll),de
    ld hl,(_frame_count)
    ld a,h
    or l
    call z,reset_color_cache
    xor a
    ld (_packed),a
    ld hl,_sat_shadow
    ld (_sat_cursor),hl
    ld a,(_pl_gangow_player_hidden)
    or a
    call z,pack_player
    ld a,(_packed)
    ld (_pl_player_sat_count),a
    ld a,GROUP_SLOTS
    ld (group_slots),a

    ld a,(pl_give_up_ticks+1)
    ld hl,_pl_preview_round_lost
    or (hl)
    jr nz,miss_egg_sprite
    ld hl,(_pl_preview_egg_world_y)
    ld de,17
    or a
    sbc hl,de
    jr c,egg_marker
    ld a,(_pl_ending_active)
    or a
    jr z,egg_sprite
    ld a,(_pl_ending_egg_visible)
    or a
    jr z,egg_marker
egg_sprite:
    ld a,(_pl_preview_egg_frame)
    add a,a
    add a,240
    ld e,a
    ld a,(_pl_preview_egg_x)
    sub 8
    ld d,a
    ld bc,0202h
    call emit_group
    jr egg_marker

miss_egg_sprite:
    ld hl,(_pl_preview_egg_world_y)
    ld de,16
    or a
    sbc hl,de
    ld a,(_pl_preview_egg_x)
    sub 16
    ld d,a
    ld e,pl_miss_egg_layer
    ld bc,(128+LAYER_GRID+LAYER_SKIP_EMPTY+4)*256+4
    call emit_group

egg_marker:
    ld a,(_pl_ending_active)
    or a
    jp nz,pack_ending
pack_normal_clock:
    ld a,pl_video_option
    cp 6
    call nz,pack_clock
pack_hazards:
    ld a,pl_video_option
    cp 6
    jr nz,hazard_budget_ready
    ; The bitmap profile draws TIME and normally the player in VRAM.
    ; Count from the actual SAT occupancy after the egg and its marker.
    ld a,(_packed)
    neg
    add a,32
    cp BITMAP_GROUP_SLOTS
    jr c,save_hazard_budget
    ld a,BITMAP_GROUP_SLOTS
save_hazard_budget:
    ld (group_slots),a
hazard_budget_ready:
pack_gangows:
    ld ix,_pl_level_gangow
    ld a,5
next_gangow:
    push af
    ld a,(ix+16)
    or a
    jr z,skip_gangow
    ld hl,(_pl_player_scroll_px)
    ld e,(ix+14)
    ld d,0
    add hl,de
    ; Clip each visible band after applying the sprite's anchor offset.
    ld de,-24
    add hl,de
    ld a,(ix+0)
    sub 73h
    add a,a
    add a,a
    add a,66
    ld e,a
    ld a,(ix+5)
    add a,a
    add a,a
    add a,a
    add a,e
    ld e,a
    ld a,(ix+13)
    sub 16
    ld d,a
    ld b,LAYER_SKIP_EMPTY+LAYER_GRID+8
    call emit_gangow
skip_gangow:
    ld de,GANGOW_BYTES
    add ix,de
    pop af
    dec a
    jr nz,next_gangow

    ld a,(_pl_preview_egg_marker_screen_y)
    sub 8
    jr c,pack_rock
    ld l,a
    ld h,0
    ld de,(_sat_scroll)
    add hl,de
    ld a,(_frame_count)
    dec a
    rrca
    rrca
    rrca
    and 1
    add a,18
    ld e,a
    ld a,(_pl_preview_egg_x)
    sub 8
    ld d,a
    ld bc,0101h
    call emit_budgeted

pack_rock:
    ld a,(_pl_level_rock+3)
    or a
    jr z,pack_bomb
    ld a,(_pl_level_rock+2)
    ld hl,-17
    call relative_actor_y
    ld a,(_pl_level_rock+1)
    sub 8
    ld d,a
    ld e,54
    ld b,LAYER_SKIP_EMPTY+2
    call emit_budgeted
pack_bomb:
    ld a,(_pl_level_bomb+3)
    or a
    jr z,pack_bird
    ld a,(_pl_level_bomb+2)
    ld hl,-32
    call relative_actor_y
    ld a,(_pl_level_bomb+8)
    add a,a
    add a,a
    add a,56
    ld e,a
    ld a,(_pl_level_bomb+1)
    sub 8
    ld d,a
    ld b,LAYER_SKIP_EMPTY+LAYER_VERTICAL+4
    call emit_budgeted
pack_bird:
    ld a,(_pl_level_cameel+7)
    or a
    jr z,pack_brick
    ld a,(_pl_level_cameel+6)
    ld hl,-24
    call relative_actor_y
    ld a,(_pl_level_cameel+13)
    add a,a
    add a,a
    add a,a
    add a,20
    ld e,a
    ld a,(_pl_level_cameel+4)
    sub 12
    ld d,a
    ld b,LAYER_GRID+8
    call emit_budgeted
pack_brick:
    ld a,(_pl_level_cameel+12)
    or a
    jr z,pack_blocks
    ld a,(_pl_level_cameel+11)
    ld hl,-8
    call relative_actor_y
    ld a,(_pl_level_cameel+9)
    sub 8
    ld d,a
    ld e,52
    ld b,2
    call emit_budgeted

    jr pack_blocks

pack_blocks:
    ld ix,_pl_moving_blocks
    ld a,3
next_block:
    push af
    ld a,(ix+6)
    cp 22h
    jr z,emit_block
    cp 24h
    jr z,emit_block
    cp 25h
    jr nz,skip_block
emit_block:
    ld l,(ix+0)
    ld h,(ix+1)
    ld de,-17
    add hl,de
    ld a,(ix+4)
    sub 8
    ld d,a
    ld e,64
    ld b,2
    call emit_budgeted
skip_block:
    ld de,BLOCK_BYTES
    add ix,de
    pop af
    dec a
    jr nz,next_block

    ld ix,_pl_round_bonuses
    ld a,4
next_bonus:
    push af
    ld a,(ix+3)
    cp 2
    jr nz,skip_bonus
    ld a,(group_slots)
    or a
    jr z,skip_bonus
    ld c,a
    ld a,(ix+5)
    cp 36h
    jr z,draw_special_bonus
    sub 37h
    add a,a
    ld e,a
    ld a,(ix+5)
    ld hl,-8
    cp 3ah
    jr c,bonus_anchor
    ld l,0fch
bonus_anchor:
    ld a,(ix+2)
    sub 8
    ld d,a
    push de
    ld e,(ix+0)
    ld d,(ix+1)
    add hl,de
    pop de
    ld b,82h
    call emit_flat_group
    jr bonus_slots
draw_special_bonus:
    ld a,(ix+10)
    add a,a
    add a,a
    add a,a
    ld e,a
    ld a,(ix+2)
    sub 16
    ld d,a
    ld l,(ix+0)
    ld h,(ix+1)
    push de
    ld de,-12
    add hl,de
    pop de
    ld b,0d8h
    call emit_group
bonus_slots:
    ld a,l
    ld (group_slots),a
skip_bonus:
    ld de,BONUS_BYTES
    add ix,de
    pop af
    dec a
    jr nz,next_bonus

    jr finish_sat

pack_ending:
    ld ix,_pl_ending_bears
    ld a,3
next_ending:
    push af
    ld a,(ix+5)
    or a
    jr z,skip_ending
    ld a,(_pl_ending_bears_react)
    add a,a
    add a,a
    add a,a
    add a,212
    ld e,a
    ld a,(ix+3)
    add a,a
    add a,e
    ld e,a
    ld a,(ix+1)
    sub 8
    ld d,a
    push de
    ld hl,(_sat_scroll)
    ld de,168
    add hl,de
    pop de
    ld bc,0202h
    call emit_group
skip_ending:
    ld de,6
    add ix,de
    pop af
    dec a
    jr nz,next_ending

finish_sat:
    call avoid_sprite_end_code
    ld a,(_packed)
    cp 32
    jr nc,resolve_masks
    ld hl,(_sat_cursor)
    ld (hl),0d8h
resolve_masks:
    ld hl,_sat_shadow
    call pl_sprite_cache_resolve_regs
    xor a
    ld (_pl_color_run_count),a
    ld a,pl_video_option
    cp 6
    jr z,stage_inactive_sat
    ld a,(_pl_sprite_active_page)
    ld (_pl_sprite_stage_page),a
    call color_cache_address
    ld a,(_packed)
    cp (hl)
    jr nz,check_palette_budget
    or a
    jr z,prepare_done
    add a,a
    ld b,a
    ld hl,_packed_colors
compare_colors:
    ld a,(de)
    cp (hl)
    jr nz,restore_color_address
    inc de
    inc hl
    djnz compare_colors
    jr prepare_done
restore_color_address:
    ld a,(_pl_sprite_active_page)
    call color_cache_address
check_palette_budget:
    push de
    call color_budget_exceeded
    pop de
    ld a,l
    or a
    jr z,stage_palette
    ld a,(_pl_sprite_stage_page)
    xor 1
    ld (_pl_sprite_stage_page),a
    call color_cache_address
    jr record_palette_count
stage_inactive_sat:
    ld a,(_pl_sprite_active_page)
    xor 1
    ld (_pl_sprite_stage_page),a
    jr stage_palette
stage_palette:
    ld a,(_pl_sprite_stage_page)
    call color_cache_address
record_palette_count:
    ld a,(_packed)
    ld (hl),a
    push de
    call stage_color_runs
    pop de
    ld a,(_pl_color_run_count)
    or a
    jr z,prepare_done
    ld hl,(_color_updates)
    inc hl
    ld (_color_updates),hl
prepare_done:
    pop iy
    pop ix
    ret

; D8h is a SAT terminator even when it is a visible world coordinate.
; Shift the mask and per-row colors opposite to the one-line SAT move.
; If neither edge is blank, append the orphaned bottom row as a sprite.
avoid_sprite_end_code:
    ld a,(_packed)
    or a
    ret z
    push ix
    push iy
    ld b,a
    ld ix,_sat_shadow
    ld iy,_packed_colors
avoid_d8_next:
    ld a,(ix+0)
    cp 0d8h
    jr nz,avoid_d8_advance
    ld l,(ix+2)
    ld h,(ix+3)
    ld de,pl_sprite_edge_flags
    add hl,de
    ld a,(hl)
    cp 1
    jr z,avoid_d8_up
    or a
    call nz,append_tail_row
    ld (ix+0),0d7h
    set 6,(iy+1)
    jr avoid_d8_shift
avoid_d8_up:
    ld (ix+0),0d9h
    set 7,(iy+1)
avoid_d8_shift:
    set 1,(ix+3)
avoid_d8_advance:
    ld de,4
    add ix,de
    inc iy
    inc iy
    djnz avoid_d8_next
    pop iy
    pop ix
    ret

append_tail_row:
    ld a,(_packed)
    cp 32
    jr nc,tail_overflow
    ld hl,(_sat_cursor)
    ld (hl),0e7h
    inc hl
    ld a,(ix+1)
    ld (hl),a
    inc hl
    ld a,(ix+2)
    ld (hl),a
    inc hl
    ld a,(ix+3)
    or 4
    ld (hl),a
    inc hl
    ld (_sat_cursor),hl
    ld a,(_packed)
    ld l,a
    ld h,0
    add hl,hl
    ld de,_packed_colors
    add hl,de
    ld a,(iy+0)
    ld (hl),a
    inc hl
    ld a,(iy+1)
    or 0c0h
    ld (hl),a
    ld hl,_packed
    inc (hl)
    ret
tail_overflow:
    ld hl,(_dropped_d8)
    inc hl
    ld (_dropped_d8),hl
    ret

color_cache_address:
    ld l,a
    ld h,0
    ld de,cached_count
    add hl,de
    ld de,cached_colors
    or a
    ret z
    ld de,cached_colors+64
    ret

reset_color_cache:
    ld hl,cached_colors
    ld de,cached_colors+1
    ld bc,129
    ld (hl),255
    ldir
    ret

relative_actor_y:
    ld e,a
    ld d,0
    add hl,de
    ld de,(_pl_player_scroll_px)
    add hl,de
    ret

; TIME shares one unclipped scanline band, with white above black in
; SAT order. Emit the four glyphs and three backing tiles in one pass.
pack_clock:
    ld a,(_packed)
    cp 26
    ret nc
    ld a,(_sat_scroll)
    add a,175
    cp 0d8h
    ret z
    ld c,a
    ld a,(_packed)
    ld l,a
    ld h,0
    add hl,hl
    ld de,_packed_colors
    add hl,de
    ex de,hl
    ld hl,(_sat_cursor)
    ld ix,_pl_actor_layers+456
    ld b,176
    call clock_glyph
    inc ix
    inc ix
    ld b,192
    call clock_glyph

    ld a,(_pl_round_time_fp+1)
    cp 100
    jr c,clock_split
    ld a,99
clock_split:
    ld b,0
clock_tens:
    cp 10
    jr c,clock_digits
    sub 10
    inc b
    jr clock_tens
clock_digits:
    push af
    ld a,b
    call clock_select_digit
    ld b,208
    call clock_glyph
    pop af
    call clock_select_digit
    ld b,216
    call clock_glyph

    ld ix,_pl_clock_backdrop
    ld b,176
clock_backing_tile:
    call clock_glyph_coords
    ld a,(ix+0)
    ld (hl),a
    inc hl
    ld a,(ix+1)
    ld (hl),a
    inc hl
    ld a,(ix+2)
    ld (de),a
    inc de
    ld a,(ix+3)
    ld (de),a
    inc de
    ld a,b
    add a,16
    ld b,a
    cp 224
    jr nz,clock_backing_tile
    ld (_sat_cursor),hl
    ld a,(_packed)
    add a,7
    ld (_packed),a
    ret

clock_select_digit:
    add a,a
    ld b,0
    push bc
    ld c,a
    ld ix,_pl_actor_layers+460
    add ix,bc
    pop bc
    ret

clock_glyph:
    call clock_glyph_coords
    ld a,(ix+0)
    ld (hl),a
    inc hl
    ld (hl),0
    inc hl
    ld a,(ix+1)
    ld (de),a
    inc de
    xor a
    ld (de),a
    inc de
    ret

clock_glyph_coords:
    ld (hl),c
    inc hl
    ld (hl),b
    inc hl
    ret

; Admit a complete bear within both the SAT and Mode 2 scanline budgets.
; Prioritize whole bears over the marker, rocks and moving blocks.
emit_gangow:
    ld a,(group_slots)
    or a
    ret z
    ld c,a
    ld a,(_packed)
    ld (gangow_sat_start),a
    push af
    push hl
    ld hl,(_sat_cursor)
    ex (sp),hl
    call emit_group
    ld a,b
    cp 8
    jr nz,gangow_rollback
    push hl
    call gangow_check_scanlines
    pop hl
    jr nc,gangow_kept
gangow_rollback:
    pop hl
    ld (_sat_cursor),hl
    pop af
    ld (_packed),a
    ret
gangow_kept:
    pop de
    pop af
    ld a,l
    ld (group_slots),a
    ret

gangow_check_scanlines:
    ld a,(_packed)
    cp 9
    jr c,gangow_scan_pass
    ld a,(gangow_sat_start)
    ld c,a
    ld a,(_packed)
    sub c
    ret z
    ld b,a
    ld l,c
    ld h,0
    add hl,hl
    add hl,hl
    ld de,_sat_shadow
    add hl,de
    push ix
    push hl
    pop ix
    jr gangow_new_band
gangow_next_band:
    ld a,(ix+0)
    cp c
    jr z,gangow_next_entry
gangow_new_band:
    ld c,(ix+0)
    push bc
    call gangow_count_overlaps
    pop bc
    jr c,gangow_scan_done
gangow_next_entry:
    ld de,4
    add ix,de
    djnz gangow_next_band
    or a
gangow_scan_done:
    pop ix
    ret
gangow_scan_pass:
    or a
    ret

; The raw Y values are modulo 256. Allow one extra row of overlap
; when D8 will be shifted to avoid the SAT terminator.
gangow_count_overlaps:
    ld hl,_sat_shadow
    ld a,(_packed)
    ld b,a
    ld d,0
gangow_overlap_entry:
    ld a,(hl)
    sub c
    cp 16
    jr c,gangow_overlap_hit
    cp 241
    jr nc,gangow_overlap_hit
    cp 16
    jr z,gangow_overlap_edge
    cp 240
    jr nz,gangow_overlap_next
gangow_overlap_edge:
    ld a,c
    cp 0d8h
    jr z,gangow_overlap_hit
    ld a,(hl)
    cp 0d8h
    jr nz,gangow_overlap_next
gangow_overlap_hit:
    inc d
    ld a,d
    cp 9
    jr z,gangow_overlap_limit
gangow_overlap_next:
    inc hl
    inc hl
    inc hl
    inc hl
    djnz gangow_overlap_entry
    or a
    ret
gangow_overlap_limit:
    scf
    ret

emit_budgeted:
    ld a,(group_slots)
    or a
    ret z
    ld c,a
    call emit_group
    ld a,l
    ld (group_slots),a
    ret

; Register entry for ROM table 0. HL=Y, D=X, E=art, B=layout, C=budget.
emit_group:
    ld a,b
    cp 16
    jp c,emit_flat_group
    push ix
    push bc
    ld a,b
    ld (group_layout),a
    ld a,d
    ld (group_x),a
    push hl
    ld l,e
    ld h,0
    add hl,hl
    ld de,_pl_actor_layers
    bit 7,b
    jr z,group_art
    add hl,hl
    ld de,_pl_special_bonus_layers
group_art:
    add hl,de
    push hl
    pop ix
    pop hl
    push hl
    call group_clip
    ld (group_top_y),a
    ld a,c
    ld (group_top_visible),a
    pop hl
    ld a,(group_layout)
    and LAYER_VERTICAL+LAYER_GRID
    jr z,group_output
    ld de,16
    add hl,de
    call group_clip
    ld (group_bottom_y),a
    ld a,c
    ld (group_bottom_visible),a
group_output:
    ld a,(_packed)
    ld l,a
    ld h,0
    add hl,hl
    ld de,_packed_colors
    add hl,de
    ex de,hl
    ld hl,(_sat_cursor)
    pop bc
    ld a,b
    and 15
    ld (group_count),a
    ld b,0
group_next:
    ld a,c
    or a
    jp z,group_done
    ld a,(group_count)
    cp b
    jp z,group_done
    ld a,(group_layout)
    bit 7,a
    ld a,(ix+0)
    jr z,group_mask_ready
    ld a,(ix+1)
group_mask_ready:
    inc a
    jr nz,group_present
    ld a,(group_layout)
    bit 4,a
    jr nz,group_advance
    jr group_consume
group_present:
    ld a,(group_layout)
    bit 6,a
    jr z,group_is_vertical
    bit 2,b
    jr nz,group_bottom
    jr group_top
group_is_vertical:
    bit 5,a
    jr z,group_top
    bit 1,b
    jr nz,group_bottom
group_top:
    ld a,(group_top_visible)
    or a
    jr z,group_advance
    ld a,(group_top_y)
    jr group_check_y
group_bottom:
    ld a,(group_bottom_visible)
    or a
    jr z,group_advance
    ld a,(group_bottom_y)
group_check_y:
    ld (hl),a
    inc hl
    ld a,(group_x)
    bit 1,b
    jr z,group_store_x
    ld a,(group_layout)
    bit 6,a
    ld a,(group_x)
    jr z,group_store_x
    add a,16
group_store_x:
    ld (hl),a
    inc hl
    ld a,(ix+0)
    ld (hl),a
    inc hl
    ld (hl),0
    inc hl
    ld a,(ix+1)
    ld (de),a
    inc de
    xor a
    ld (de),a
    inc de
    jr group_consume
group_consume:
    dec c
group_advance:
    inc ix
    inc ix
    ld a,(group_layout)
    bit 7,a
    jr z,group_next_layer
    inc ix
    inc ix
group_next_layer:
    inc b
    jp group_next
group_done:
    ld (_sat_cursor),hl
    ex de,hl
    ld de,_packed_colors
    or a
    sbc hl,de
    srl l
    ld a,l
    ld (_packed),a
    ld l,c
    pop ix
    ret

; Flat groups share X and Y across their layers. Empty descriptors still
; consume slots, so a hidden band can return without walking its art.
emit_flat_group:
    push bc
    push de
    call group_clip
    ld (group_top_y),a
    ld a,c
    pop de
    pop bc
    or a
    jr z,flat_hidden
    push ix
    ld a,d
    ld (group_x),a
    ld l,e
    ld h,0
    bit 7,b
    jr z,flat_art
    inc h
    res 7,b
flat_art:
    add hl,hl
    ld de,_pl_actor_layers
    add hl,de
    push hl
    pop ix
    ld a,(_packed)
    ld l,a
    ld h,0
    add hl,hl
    ld de,_packed_colors
    add hl,de
    ex de,hl
    ld hl,(_sat_cursor)
flat_layer:
    ld a,c
    or a
    jp z,group_done
    ld a,(ix+0)
    inc a
    jr z,flat_advance
    ld a,(group_top_y)
    ld (hl),a
    inc hl
    ld a,(group_x)
    ld (hl),a
    inc hl
    ld a,(ix+0)
    ld (hl),a
    inc hl
    ld (hl),0
    inc hl
    ld a,(ix+1)
    ld (de),a
    inc de
    xor a
    ld (de),a
    inc de
flat_advance:
    inc ix
    inc ix
    dec c
    djnz flat_layer
    jp group_done
flat_hidden:
    res 7,b
    ld a,c
    sub b
    jr nc,flat_done
    xor a
flat_done:
    ld l,a
    ret

; HL=world Y. A=raw SAT Y and C=visible flag.
group_clip:
    ld b,l
    ld de,(_sat_scroll)
    or a
    sbc hl,de
    ld c,0
    ld a,h
    or a
    jr z,group_positive
    inc a
    ret nz
    ld a,l
    cp 241
    ret c
    jr group_visible
group_positive:
    ld a,l
    cp 192
    ret nc
group_visible:
    inc c
    ld a,b
    dec a
    ret

pack_player:
    ld a,(_pl_player_reaction_frame)
    or a
    jp nz,player_reaction_pose
    ld a,(_pl_player_dig_frame)
    or a
    jp nz,player_dig_pose
    ld a,(_penguin+10)
    or a
    jr z,player_air
    ld a,(_pl_player_ground_frame)
    cp 1
    jr z,player_idle
    cp 7
    jr z,player_walk_one
    cp 9
    jr z,player_walk_two
    ld e,0
    cp 11
    jr z,player_extended
    ld e,1
    cp 13
    jr z,player_extended
    ld e,2
    cp 15
    jr z,player_extended
    ld e,3
    cp 3
    jr z,player_extended
    ld e,4
    jr player_extended
player_air:
    ld a,(_pl_player_air_phase)
    or a
    jr z,player_first_air
    ld e,5
    cp 2
    jr nz,player_extended
    inc e
player_extended:
    ld a,(_player_facing_right)
    ld l,e
    ld h,0
    add hl,hl
    add a,l
    ld de,_pl_player_pose_4
    jr player_extended_bitmap
player_first_air:
    ld c,4
    ld de,player_walk_two_poses
    ld a,1
    jr player_direction
player_walk_two:
    ld c,4
    ld de,player_walk_two_poses
    xor a
    jr player_direction
player_walk_one:
    ld c,0
    ld de,player_idle_poses
    ld a,1
    jr player_direction
player_idle:
    ld c,0
    ld de,player_idle_poses
    xor a
player_direction:
    ld b,a
    ld a,(_player_facing_right)
    push af
    add a,c
    add a,b
    add a,b
    ld c,a
    pop af
    add a,a
    ld l,a
    ld h,0
    add hl,de
    ld e,(hl)
    inc hl
    ld d,(hl)
    ld a,b
    jr player_bitmap_pose
player_reaction_pose:
    sub 21h
    add a,20
    ld de,_pl_player_pose_4
    jr player_extended_bitmap
player_dig_pose:
    sub 1bh
    add a,14
    ld b,a
    ld a,(_player_facing_right)
    add a,b
    ld de,_pl_player_pose_4
player_extended_bitmap:
    push af
    add a,8
    ld c,a
    pop af
player_bitmap_pose:
    ld b,a
    ld a,pl_video_option
    cp 6
    jr nz,player_hardware_pose
    push de
    ld hl,(_penguin+5)
    ld de,(_sat_scroll)
    or a
    sbc hl,de
    pop de
    ld a,h
    or a
    jr nz,player_hardware_pose  ; clip with the full world Y before using the ring
    push bc
    push de
    ld a,c
    call pl_bitmap_offer_player
    pop de
    pop bc
    ret c
player_hardware_pose:
    ld a,b
    ld l,a
    ld h,0
    add hl,hl
    add hl,hl
    add hl,hl
    add hl,hl
    add hl,hl
    add hl,de
    push hl
    pop ix
    ld a,(_penguin+1)
    sub 4
    ld (player_draw_x),a
    ld hl,(_penguin+5)
    ld de,8
    or a
    sbc hl,de
    jr c,player_lower_band
    call pack_player_band
player_lower_band:
    ld de,16
    add ix,de
    ld hl,(_penguin+5)
    ld de,8
    add hl,de
    ; Fall through with HL=world Y and IX=four layer descriptors.
pack_player_band:
    ld c,l
    ld de,(_sat_scroll)
    or a
    sbc hl,de
    ld a,h
    or a
    jr z,band_positive
    inc a
    ret nz
    ld a,l
    cp 241
    ret c
    jr band_visible
band_positive:
    ld a,l
    cp 192
    ret nc
band_visible:
    dec c
band_pack:
    ld a,(_packed)
    ld l,a
    ld h,0
    add hl,hl
    ld de,_packed_colors
    add hl,de
    ex de,hl
    ld hl,(_sat_cursor)
    ld a,(player_draw_x)
    ld b,a
    ld a,(ix+1)
    inc a
    jr z,band_second
    ld (hl),c
    inc hl
    ld (hl),b
    inc hl
    ld a,(ix+0)
    ld (hl),a
    inc hl
    ld a,(ix+1)
    ld (hl),a
    inc hl
    ld a,(ix+2)
    ld (de),a
    inc de
    ld a,(ix+3)
    ld (de),a
    inc de
band_second:
    ld a,(ix+5)
    inc a
    jr z,band_right
    ld (hl),c
    inc hl
    ld (hl),b
    inc hl
    ld a,(ix+4)
    ld (hl),a
    inc hl
    ld a,(ix+5)
    ld (hl),a
    inc hl
    ld a,(ix+6)
    ld (de),a
    inc de
    ld a,(ix+7)
    ld (de),a
    inc de
band_right:
    ld a,b
    add a,16
    ld b,a
    ld a,(ix+9)
    inc a
    jr z,band_fourth
    ld (hl),c
    inc hl
    ld (hl),b
    inc hl
    ld a,(ix+8)
    ld (hl),a
    inc hl
    ld a,(ix+9)
    ld (hl),a
    inc hl
    ld a,(ix+10)
    ld (de),a
    inc de
    ld a,(ix+11)
    ld (de),a
    inc de
band_fourth:
    ld a,(ix+13)
    inc a
    jr z,band_done
    ld (hl),c
    inc hl
    ld (hl),b
    inc hl
    ld a,(ix+12)
    ld (hl),a
    inc hl
    ld a,(ix+13)
    ld (hl),a
    inc hl
    ld a,(ix+14)
    ld (de),a
    inc de
    ld a,(ix+15)
    ld (de),a
    inc de
band_done:
    ld (_sat_cursor),hl
    ex de,hl
    ld de,_packed_colors
    or a
    sbc hl,de
    srl l
    ld a,l
    ld (_packed),a
    ret

_pl_upload_staged_sprites:
    ld a,(_pl_sprite_stage_page)
    ld d,0aah
    or a
    jr z,upload_sat
    ld d,0aeh
upload_sat:
    ld e,0
    ld a,(_packed)
    cp 32
    jr nc,sat_byte_count
    inc a
sat_byte_count:
    add a,a
    add a,a
    ld hl,_sat_shadow
    call upload_sprite_bytes
    xor a
upload_next_run:
    ld hl,_pl_color_run_count
    cp (hl)
    ret z
    push af
    ld e,a
    ld d,0
    ld hl,_pl_color_run_first
    add hl,de
    ld l,(hl)
    ld h,0
    add hl,hl
    add hl,hl
    add hl,hl
    add hl,hl
    push hl
    ld hl,_pl_color_run_size
    add hl,de
    ld a,(hl)
    add a,a
    add a,a
    add a,a
    add a,a
    ld c,a
    pop hl
    push hl
    ld a,(_pl_sprite_stage_page)
    ld de,0a800h
    or a
    jr z,color_vram
    ld de,0ac00h
color_vram:
    add hl,de
    ex de,hl
    pop hl
    ld a,c
    ld bc,_color_shadow
    add hl,bc
    call upload_sprite_bytes
    pop af
    inc a
    jr upload_next_run

; DE=VRAM, HL=RAM source, A=byte count.
upload_sprite_bytes:
    ld bc,0
    push bc
    push de
    push hl
    ld c,a
    push bc
    call _sms2msx_vdp_upload_ram_atomic
    pop hl
    pop hl
    pop hl
    pop hl
    ret

player_idle_poses: defw _pl_player_pose_0, _pl_player_pose_1
player_walk_two_poses: defw _pl_player_pose_2, _pl_player_pose_3

SECTION bss_compiler
_pl_sprite_stage_page: defs 1
_pl_sprite_active_page: defs 1
_pl_color_run_count: defs 1
_pl_color_run_first: defs 18
_pl_color_run_size: defs 18
cached_colors: defs 128
cached_count: defs 2
_packed_colors: defs 64
_sat_scroll: defs 2
_sat_cursor: defs 2
group_slots: defs 1
gangow_sat_start: defs 1
player_draw_x: defs 1
group_layout: defs 1
group_x: defs 1
group_top_y: defs 1
group_top_visible: defs 1
group_bottom_y: defs 1
group_bottom_visible: defs 1
group_count: defs 1

_pl_player_sat_count: defs 1
