; Round-level Gangow and rock/bomb scheduler. Coordinates presented to
; the SMS actor kernels are bytes relative to the committed scroll epoch.
SECTION CODE_7
EXTERN pl_psg_request
PUBLIC _pl_level_gangow, _pl_gangow_player_hidden, _pl_player_reaction_frame
PUBLIC _pl_level_rock, _pl_level_bomb, _pl_level_rock_at_point
PUBLIC _pl_level_apply_hazard_terrain, _pl_level_gangow_reset
PUBLIC _pl_level_gangow_service, _pl_level_gangow_player_tick, _pl_level_player_begin_hit, _pl_level_player_begin_block_hit
EXTERN _penguin, _player_facing_right, _pl_player_vx_fp, _pl_player_vy_fp
EXTERN _input_trig, _previous_trigger
EXTERN _pl_preview_egg_world_y, _pl_preview_egg_x, _pl_preview_round_lost
EXTERN pl_campaign_spawns, pl_editor_active
EXTERN _pl_preview_round_won, _pl_egg_vx_fp, _pl_bg_anim_frame, _pl_round_number
EXTERN _pl_gangow_spawn, _pl_gangow_scroll, _pl_gangow_splash, _pl_gangow_tick, pl_gangow_had_floor
EXTERN _pl_moving_blocks, _pl_blocks_touch_gangow, _pl_round_bonus_reset, _pl_round_bonus_service
EXTERN _pl_player_dig_frame, _pl_player_on_egg, _pl_onegg_stun
EXTERN _pl_terrain_world_set2x2, _pl_round_score_add, banked_call
EXTERN _pl_gangow_round1, _pl_gangow_round2

defc BEAR_COUNT = 5
defc BEAR_SIZE = 19
defc BEAR_X = 13
defc BEAR_Y = 14
defc BEAR_STATE = 9
defc BEAR_ACTIVE = 16
defc BEAR_DORMANT = 17
defc HAZARD_SIZE = 9
defc H_Y = 2
defc H_ACTIVE = 3
defc H_DORMANT = 4
defc H_TIMER = 5
defc H_WAIT = 6
defc H_PHASE = 7
defc H_ANIMATION = 8

_pl_level_player_begin_hit:
    ld a,(invincible)
    or a
    ret nz
; SMS FallBlock_HitPenguin only suppresses repeat hit states.
_pl_level_player_begin_block_hit:
    ld a,(push_state)
    cp 10
    ret nc
    ld a,10
    ld (push_state),a
    ret

; Callback from the source actor kernels: x, y and a context pointer.
terrain_callback:
    ld hl,4
    add hl,sp
    ld b,(hl)
    inc hl
    inc hl
    ld a,(hl)
    call terrain
    ld l,a
    ld h,0
    ret

; A=X, B=screen Y. Returns high-attribute class.
terrain:
    ld c,a
    ld l,b
    ld h,0
    ld de,(gangow_scroll)
    add hl,de
    ld a,h
    cp 3
    jr c,terrain_offset
    jr nz,terrain_empty
    ld a,l
    cp 70h
    jr nc,terrain_empty
terrain_offset:
    ld a,l
    and 0f8h
    ld l,a
    add hl,hl
    add hl,hl
    ld a,c
    rrca
    rrca
    rrca
    and 31
    ld e,a
    ld d,0
    add hl,de
    ld de,(terrain_classes)
    add hl,de
    ld a,(hl)
    and 0f0h
    cp 0e0h
    jr z,animated_terrain
    or a
    ret
animated_terrain:
    ld a,(_pl_bg_anim_frame)
    or a
    jr nz,terrain_empty
    ld a,0e0h
    or a
    ret
terrain_empty:
    xor a
    ret

_pl_level_gangow_reset:
    ld hl,2
    add hl,sp
    ld e,(hl)
    inc hl
    ld d,(hl)
    ld (terrain_classes),de
    ld hl,clear_state
    ld de,clear_state+1
    ld bc,clear_end-clear_state-1
    ld (hl),0
    ldir
    ld a,12
    ld (last_map_row),a
    call banked_call
    defw _pl_round_bonus_reset,5
    push ix
    push iy
    ld a,6
initial_row:
    push af
    ld c,a
    inc a
    add a,a
    add a,a
    add a,a
    add a,a
    ld b,a
    ld a,c
    cp 12
    ld a,0
    jr nz,initial_spawn
    inc a
initial_spawn:
    call spawn_row
    pop af
    inc a
    cp 13
    jr c,initial_row
    pop iy
    pop ix
    ret

; C=map row, B=screen Y, A=dormant.
spawn_row:
    ld (spawn_dormant),a
    ld a,b
    ld (spawn_y),a
    ld a,c
    ld (spawn_row_index),a
    ld hl,pl_campaign_spawns
    ld a,(pl_editor_active)
    or a
    jr nz,spawn_scan
    ld hl,_pl_gangow_round1
    ld a,(_pl_round_number)
    cp 2
    jr c,spawn_scan
    ld hl,_pl_gangow_round2
    jr z,spawn_scan
    ld hl,pl_campaign_spawns
spawn_scan:
    ld a,(hl)
    cp 255
    ret z
    ld b,a
    ld a,(spawn_row_index)
    cp b
    ret c
    inc hl
    ld e,(hl)
    inc hl
    ld d,(hl)
    inc hl
    jr nz,spawn_scan
    push hl
    ld a,d
    cp 8
    jr z,spawn_rock
    cp 9
    jr z,spawn_bomb
    ld ix,_pl_level_gangow
    ld b,BEAR_COUNT
find_bear:
    ld a,(ix+BEAR_ACTIVE)
    or a
    jr z,spawn_bear
    push de
    ld de,BEAR_SIZE
    add ix,de
    pop de
    djnz find_bear
    jr spawn_continue
spawn_bear:
    push ix
    ld l,e
    ld h,0
    push hl
    ld a,(spawn_y)
    ld l,a
    push hl
    ld a,r
    and 1
    xor 1
    ld l,a
    push hl
    ld a,(spawn_dormant)
    ld l,a
    push hl
    call _pl_gangow_spawn
    pop hl
    pop hl
    pop hl
    pop hl
    pop hl
    jr spawn_continue
spawn_rock:
    ld ix,_pl_level_rock
    ld b,80h
    ld c,0
    jr spawn_hazard
spawn_bomb:
    ld ix,_pl_level_bomb
    ld b,20h
    ld a,(spawn_dormant)
    ld c,a
spawn_hazard:
    ld a,(ix+H_ACTIVE)
    or a
    jr nz,spawn_continue
    ld (ix+0),0
    ld (ix+1),e
    ld a,(spawn_y)
    ld (ix+H_Y),a
    ld (ix+H_ACTIVE),1
    ld (ix+H_DORMANT),c
    ld (ix+H_TIMER),b
    ld (ix+H_WAIT),0
    ld (ix+H_PHASE),0
    ld (ix+H_ANIMATION),0
spawn_continue:
    pop hl
    jp spawn_scan

_pl_level_gangow_player_tick:
    ld hl,2
    add hl,sp
    ld e,(hl)
    inc hl
    ld d,(hl)
    ld (gangow_scroll),de
    ld a,(invincible)
    or a
    jr z,push_dispatch
    ld b,a
    and 1
    xor 1
    dec b
    jr nz,save_blink
    xor a
save_blink:
    ld (_pl_gangow_player_hidden),a
    ld a,b
    ld (invincible),a
push_dispatch:
    ld a,(push_state)
    or a
    jr z,not_busy
    cp 6
    jr z,turn_left
    cp 7
    jr z,turn_right
    cp 8
    jr z,push_walk
    cp 10
    jp z,begin_hit
    cp 11
    jp z,hit_physics
    jp hit_timer
not_busy:
    ld hl,0
    ret
turn_left:
    ld b,255
    xor a
    jr turn_player
turn_right:
    ld b,1
    ld a,1
turn_player:
    ld (_player_facing_right),a
    xor 1
    add a,27h
    ld (_pl_player_reaction_frame),a
    ld a,b
    ld (_penguin+8),a
    ld h,b
    ld l,0
    ld (_pl_player_vx_fp),hl
    xor a
    ld (_penguin+9),a
    ld h,a
    ld (_pl_player_vy_fp),hl
    ld hl,0820h
    ld a,h
    ld (push_state),a
    ld a,l
    ld (push_timer),a
busy:
    ld hl,1
    ret
push_walk:
    ld hl,push_timer
    dec (hl)
    jr z,stop_push
    call collision_coordinates
    ld a,(_pl_player_vx_fp+1)
    bit 7,a
    ld a,(player_x)
    jr z,walk_probe_right
    sub 6
    jr walk_probe
walk_probe_right:
    add a,6
walk_probe:
    push af
    ld a,(player_y)
    dec a
    ld b,a
    pop af
    push bc
    push af
    call reaction_tile
    pop de
    pop bc
    and 0e0h
    jr nz,stop_push
    ld a,b
    sub 12
    ld b,a
    ld a,d
    call reaction_tile
    and 0e0h
    jr nz,stop_push
    call player_hits_egg
    jr c,stop_push
    ld hl,_penguin
    ld de,(_pl_player_vx_fp)
    call add_velocity
    jp busy
stop_push:
    ld a,(_pl_player_vx_fp+1)
    rlca
    and 1
    add a,21h
    ld (_pl_player_reaction_frame),a
    ld a,9
    ld (push_state),a
    xor a
    ld (push_timer),a
    jr sound_dazed
begin_hit:
    xor a
    ld (_pl_player_on_egg),a
    ld (_penguin+10),a
    ld a,(_player_facing_right)
    xor 1
    add a,21h
    ld (_pl_player_reaction_frame),a
    ld a,11
    ld (push_state),a
    xor a
    ld (push_timer),a
sound_dazed:
    ld a,91h
    call pl_psg_request
    jp busy
; Penguin_Hit (131Eh) probes at the foot. A point outside the display
; has no terrain, but the reaction timer still runs to completion.
hit_physics:
    ld hl,(_penguin+5)
    ld de,16
    add hl,de
    ld de,(gangow_scroll)
    or a
    sbc hl,de
    jr c,hit_gravity
    ld a,h
    or a
    jr nz,hit_gravity
    ld a,l
    ld b,a
    ld a,(_penguin+1)
    add a,8
    call reaction_tile
    and 0e0h
    jr nz,hit_timer
hit_gravity:
    ld hl,_pl_onegg_stun
    ld a,(hl)
    or a
    jr z,hit_velocity
    dec (hl)
    jr hit_timer
hit_velocity:
    ld hl,_penguin+4
    ld de,(_pl_player_vy_fp)
    call add_velocity
    ld hl,(_pl_player_vy_fp)
    ld de,20h
    add hl,de
    bit 7,h
    jr z,hit_limit_speed
    ld a,(_input_trig)
    or a
    jr nz,store_hit_speed
    ld a,(_previous_trigger)
    or a
    jr z,store_hit_speed
    sra h
    rr l
    jr store_hit_speed
hit_limit_speed:
    ld a,h
    cp 7
    jr c,store_hit_speed
    ld l,0
store_hit_speed:
    ld (_pl_player_vy_fp),hl
hit_timer:
    ld hl,push_timer
    dec (hl)
    jr nz,advance_reaction
    ld a,(push_state)
    cp 11
    jr nz,clear_push
    ; The SMS resets foot Y to screen zero. The MSX actor stores top Y,
    ; 16 pixels above the foot, including negative world coordinates.
    ld hl,(gangow_scroll)
    ld de,-16
    add hl,de
    ld (_penguin+5),hl
    ld a,h
    add a,a
    sbc a,a
    ld (_penguin+7),a
    xor a
    ld (_penguin+4),a
clear_push:
    xor a
    ld (_pl_player_reaction_frame),a
    ld (push_state),a
    ld (_penguin+8),a
    ld (_penguin+9),a
    inc a
    ld (_penguin+10),a
    ld hl,0
    ld (_pl_player_vx_fp),hl
    ld (_pl_player_vy_fp),hl
    ld a,40h
    ld (invincible),a
    jp busy

advance_reaction:
    ld a,(hl)
    and 7
    jp nz,busy
    ld a,(_pl_player_reaction_frame)
    add a,2
    cp 27h
    jr c,record_reaction
    sub 6
record_reaction:
    ld (_pl_player_reaction_frame),a
    jp busy

add_velocity:
    ld a,d
    rlca
    sbc a,a
    ld c,a
    ld a,(hl)
    add a,e
    ld (hl),a
    inc hl
    ld a,(hl)
    adc a,d
    ld (hl),a
    inc hl
    ld a,(hl)
    adc a,c
    ld (hl),a
    inc hl
    ld a,(hl)
    adc a,c
    ld (hl),a
    ret

; SMS Tile_AtPoint has no collision below the 192-line viewport.
reaction_tile:
    push af
    ld a,b
    cp 192
    jr nc,reaction_outside
    pop af
    jp terrain
reaction_outside:
    pop af
    xor a
    ret

collision_coordinates:
    ld a,(_penguin+1)
    add a,8
    ld (player_x),a
    ld a,(gangow_scroll)
    ld b,a
    ld a,(_penguin+5)
    add a,16
    sub b
    ld (player_y),a
    ld a,(_pl_preview_egg_world_y)
    sub b
    ld (egg_y),a
    ret

player_hits_egg:
    ld a,(egg_y)
    ld d,a
    sub 14
    ld c,a
    ld a,(player_y)
    ld b,a
    sub 14
    call range_overlap
    ret nc
    ld a,(_pl_player_vx_fp+1)
    bit 7,a
    ld a,(player_x)
    jr z,player_point_right
    sub 8
    jr player_point
player_point_right:
    add a,8
player_point:
    ld b,a
    ld a,(_pl_preview_egg_x)
    sub 7
    ld c,a
    ld a,b
    cp c
    jr c,egg_miss
    ld a,c
    add a,14
    ld c,a
    ld a,b
    cp c
    ret
egg_miss:
    or a
    ret

range_overlap:
    cp c
    jr nc,range_upper
    ld a,b
    cp c
    ccf
    ret
range_upper:
    cp d
    ret

; Hazard targets use player/egg dimensions or the slightly shifted
; Gangow bounds. HL = hazard and A = 1 for the rolling rock.
touch_hazard:
    push ix
    push hl
    pop ix
    ld e,a
    ld a,(ix+H_ACTIVE)
    or a
    jr z,hazard_contact_done
    ld a,(hazard_target_y)
    ld d,a
    ld a,(hazard_target_bear)
    or a
    ld a,d
    jr nz,bear_vertical
    sub 14
    jr hazard_vertical
bear_vertical:
    dec a
    dec a
    ld d,a
    sub 11
hazard_vertical:
    ld c,a
    ld a,(ix+H_Y)
    ld b,a
    dec e
    jr z,rock_vertical
    sub 12
    jr hazard_y_test
rock_vertical:
    sub 8
    ld b,a
    sub 8
hazard_y_test:
    call hazard_overlap
    jr nc,hazard_contact_done
    ld a,(hazard_target_x)
    ld b,a
    ld a,(hazard_target_bear)
    or a
    ld a,b
    jr nz,bear_horizontal
    sub 7
    ld c,a
    add a,14
    jr hazard_horizontal
bear_horizontal:
    sub 8
    ld c,a
    add a,16
hazard_horizontal:
    ld d,a
    ld a,(ix+1)
    inc e
    jr z,bomb_horizontal
    add a,8
    ld b,a
    sub 16
    jr hazard_x_test
bomb_horizontal:
    add a,4
    ld b,a
    sub 8
hazard_x_test:
    call hazard_overlap
hazard_contact_done:
    pop ix
    ret

; Range_Overlap is directional at a shared endpoint. Bomb_Update
; leads with the bomb, while Gangow_HitByRock leads with the bear.
hazard_overlap:
    push af
    ld a,(hazard_target_bear)
    or a
    jr z,hazard_original_order
    pop af
    ld h,a
    ld l,b
    ld a,c
    ld b,d
    ld c,h
    ld d,l
    jp range_overlap
hazard_original_order:
    pop af
    jp range_overlap

_pl_level_rock_at_point:
    ld a,(_pl_level_rock+H_ACTIVE)
    or a
    jr z,no_rock
    ld hl,4
    add hl,sp
    ld b,(hl)
    ld a,(_pl_level_rock+1)
    sub 8
    ld c,a
    add a,16
    ld d,a
    ld a,b
    call range_overlap
    jr nc,no_rock
    ld hl,2
    add hl,sp
    ld b,(hl)
    ld a,(_pl_level_rock+H_Y)
    sub 16
    ld c,a
    add a,8
    ld d,a
    ld a,b
    call range_overlap
    jr nc,no_rock
    ld hl,1
    ret
no_rock:
    ld hl,0
    ret

; Shift an active hazard by B pixels using IX.
shift_hazard:
    ld a,(ix+H_ACTIVE)
    or a
    ret z
    ld a,(ix+H_Y)
    sub b
    jr c,remove_hazard
    ld (ix+H_Y),a
    cp 0c8h
    ret nc
    ld (ix+H_DORMANT),0
    ret
remove_hazard:
    ld (ix+H_ACTIVE),0
    ret

update_rock:
    ld ix,_pl_level_rock
    ld a,(ix+H_ACTIVE)
    or a
    ret z
    ld a,(ix+H_WAIT)
    or a
    jr z,rock_move
    dec (ix+H_WAIT)
    ret
rock_move:
    ld a,(ix+H_Y)
    cp 0d1h
    jr nc,remove_hazard
    ld l,(ix+0)
    ld h,(ix+1)
    ld de,80h
    ld a,(ix+H_PHASE)
    or a
    jr nz,rock_add
    ld de,0ff80h
rock_add:
    add hl,de
    ld (ix+0),l
    ld (ix+1),h
    dec (ix+H_TIMER)
    ret nz
    ld (ix+H_TIMER),80h
    ld (ix+H_WAIT),10h
    ld a,(ix+H_PHASE)
    xor 1
    ld (ix+H_PHASE),a
    ret

update_bomb:
    ld ix,_pl_level_bomb
    ld a,(ix+H_ACTIVE)
    or a
    ret z
    ld a,(ix+H_TIMER)
    cp 10h
    ld a,0
    adc a,0
    ld (ix+H_ANIMATION),a
    ld a,(ix+H_DORMANT)
    or a
    ret nz
    ld a,(ix+H_Y)
    cp 0e1h
    jr nc,remove_hazard
    ld a,(ix+H_WAIT)
    or a
    jr z,bomb_descend
    dec (ix+H_Y)
    inc (ix+H_TIMER)
    ld a,(ix+H_TIMER)
    cp 20h
    ret nz
    ld (ix+H_WAIT),0
    ret
bomb_descend:
    inc (ix+H_Y)
    inc (ix+H_Y)
    dec (ix+H_TIMER)
    dec (ix+H_TIMER)
    jr nz,bomb_test_contact
    ld (ix+H_WAIT),1
    ld a,(ix+H_Y)
    sub 12
    ld b,a
    ld a,(ix+1)
    sub 4
    push af
    call terrain
    and 0e0h
    ld b,a
    pop af
    ld c,a
    ld a,b
    cp 40h
    ret nz
    ld a,c
    rrca
    rrca
    rrca
    and 1eh
    ld (bomb_edit_x),a
    ld a,(ix+H_Y)
    sub 12
    ld l,a
    ld h,0
    ld de,(gangow_scroll)
    add hl,de
    srl h
    rr l
    srl h
    rr l
    srl h
    rr l
    ld a,l
    and 0feh
    ld (bomb_edit_y),a
    ld a,1
    ld (bomb_edit_pending),a
    ret
bomb_test_contact:
    xor a
    ld (hazard_target_bear),a
    ld a,(ix+H_PHASE)
    xor 1
    ld (ix+H_PHASE),a
    jr z,bomb_egg_test
    ld a,(push_state)
    ld b,a
    ld a,(invincible)
    or b
    ret nz
    ld a,(player_x)
    ld (hazard_target_x),a
    ld a,(player_y)
    ld (hazard_target_y),a
    ld hl,_pl_level_bomb
    xor a
    call touch_hazard
    ret nc
    jp _pl_level_player_begin_hit
bomb_egg_test:
    ld a,(_pl_preview_egg_x)
    ld (hazard_target_x),a
    ld a,(egg_y)
    ld (hazard_target_y),a
    ld hl,_pl_level_bomb
    xor a
    call touch_hazard
    ret nc
    ld a,1
    ld (_pl_preview_round_lost),a
    ret

_pl_level_apply_hazard_terrain:
    ld a,(bomb_edit_pending)
    or a
    ret z
    ld hl,2
    add hl,sp
    ld c,(hl)
    inc hl
    inc hl
    ld e,(hl)
    inc hl
    ld d,(hl)
    push de
    ld a,(bomb_edit_x)
    ld l,a
    ld h,0
    push hl
    ld a,(bomb_edit_y)
    ld l,a
    push hl
    ld l,c
    push hl
    ld l,0
    push hl
    ld hl,blank_ground
    push hl
    call banked_call
    defw _pl_terrain_world_set2x2,4
    pop hl
    pop hl
    pop hl
    pop hl
    pop hl
    pop hl
    xor a
    ld (bomb_edit_pending),a
    ret

_pl_level_gangow_service:
    push iy
    push ix
    ld iy,6
    add iy,sp
    ld l,(iy+2)
    ld h,(iy+3)
    ld de,(actor_scroll)
    or a
    sbc hl,de
    jr z,map_row
    ld a,l
    ld (scroll_delta),a
    add hl,de
    ld (actor_scroll),hl
    ld b,a
    ld ix,_pl_level_rock
    call shift_hazard
    ld a,(scroll_delta)
    ld b,a
    ld ix,_pl_level_bomb
    call shift_hazard
    ld ix,_pl_level_gangow
    ld b,BEAR_COUNT
scroll_bears:
    push bc
    push ix
    ld a,(scroll_delta)
    ld l,a
    ld h,0
    push hl
    call _pl_gangow_scroll
    pop hl
    pop hl
    ld de,BEAR_SIZE
    add ix,de
    pop bc
    djnz scroll_bears
map_row:
    ld a,(iy+2)
    and 0f0h
    or (iy+3)
    rrca
    rrca
    rrca
    rrca
    add a,12
    ld (target_map_row),a
check_spawn:
    ld hl,last_map_row
    ld a,(target_map_row)
    cp (hl)
    jr z,service_actors
    jr c,service_actors
    inc (hl)
    ld a,(hl)
    cp 55
    jr nc,check_spawn
    ld a,(_pl_level_bomb+H_Y)
    cp 0e1h
    jr c,cull_bears
    xor a
    ld (_pl_level_bomb+H_ACTIVE),a
cull_bears:
    ld ix,_pl_level_gangow
    ld de,BEAR_SIZE
    ld b,BEAR_COUNT
cull_bear:
    ld a,(ix+BEAR_Y)
    cp 0f0h
    jr c,cull_next
    ld (ix+BEAR_ACTIVE),0
cull_next:
    add ix,de
    djnz cull_bear
    ld a,(last_map_row)
    ld c,a
    ld b,0d0h
    ld a,1
    call spawn_row
    jr check_spawn
service_actors:
    ld a,(iy+0)
    or a
    jp z,service_end
    ld a,(_pl_preview_round_won)
    ld b,a
    ld a,(_pl_preview_round_lost)
    or b
    jp nz,service_end
    ld a,(_penguin+1)
    add a,8
    ld (player_x),a
    ld a,(_penguin+5)
    add a,16
    sub (iy+2)
    ld (player_y),a
    ld a,(_pl_preview_egg_world_y)
    sub (iy+2)
    ld (egg_y),a
    call update_rock
    call update_bomb
    ld l,(iy+2)
    ld h,(iy+3)
    push hl
    ld hl,1
    push hl
    call banked_call
    defw _pl_round_bonus_service,5
    pop hl
    pop hl
    ld ix,_pl_level_gangow
    ld a,BEAR_COUNT
service_bear:
    push af
    ld a,(ix+BEAR_ACTIVE)
    or a
    jp z,service_next
    ld a,(ix+BEAR_DORMANT)
    or a
    jp nz,service_next
    ld a,(ix+BEAR_STATE)
    cp 3
    jr z,tick_bear
    ld a,(_pl_moving_blocks+6)
    ld hl,_pl_moving_blocks+17
    or (hl)
    ld hl,_pl_moving_blocks+28
    or (hl)
    jr z,tick_bear
    call bear_floor_for_blocks
    jr z,tick_bear
    push ix
    ld l,(iy+2)
    ld h,(iy+3)
    push hl
    call _pl_blocks_touch_gangow
    pop bc
    pop bc
    ld a,l
    cp 2
    jp z,service_next
    or a
    call nz,splash_bear
tick_bear:
    ; Projectile contact uses the pose before Gangow's motion this tick.
    ld a,(ix+BEAR_X)
    ld (hazard_target_x),a
    ld a,(ix+BEAR_Y)
    ld (hazard_target_y),a
    ld a,(ix+BEAR_STATE)
    push af
    push ix
    ld h,0
    ld a,(player_x)
    ld l,a
    push hl
    ld a,(player_y)
    ld l,a
    push hl
    ld a,(_pl_player_dig_frame)
    or a
    ld a,0
    jr nz,bear_player_state
    ld a,(_penguin+10)
bear_player_state:
    ld l,a
    push hl
    ld a,(invincible)
    ld b,a
    ld a,(push_state)
    or b
    jr z,push_busy_flag
    ld a,1
push_busy_flag:
    ld l,a
    push hl
    ld a,(_pl_preview_egg_x)
    ld l,a
    push hl
    ld a,(egg_y)
    ld l,a
    push hl
    ld hl,terrain_callback
    push hl
    ld hl,0
    push hl
    call _pl_gangow_tick
    pop bc
    pop bc
    pop bc
    pop bc
    pop bc
    pop bc
    pop bc
    pop bc
    pop bc
    pop af
    cp 3
    jr z,bear_tick_result
    ld a,(ix+BEAR_STATE)
    cp 3
    call z,sound_splash
bear_tick_result:
    push hl
    ld a,(pl_gangow_had_floor)
    or a
    jr z,apply_effect
    call vulnerable_bear
    jr z,apply_effect
    ld a,1
    ld (hazard_target_bear),a
    ld hl,_pl_level_rock
    call touch_hazard
    jr c,bear_splash
    ld hl,_pl_level_bomb
    xor a
    call touch_hazard
    jr nc,apply_effect
bear_splash:
    call splash_bear
apply_effect:
    pop hl
    ld a,l
    or a
    jr z,service_next
    cp 1
    jr nz,effect_push_egg_left
    ld (_pl_preview_round_lost),a
    jr service_next
effect_push_egg_left:
    cp 2
    jr nz,effect_push_egg_right
    ld hl,0fe00h
    jr apply_egg_speed
effect_push_egg_right:
    cp 3
    jr nz,effect_turn
    ld hl,200h
apply_egg_speed:
    ld (_pl_egg_vx_fp),hl
    ld a,8ah
    call pl_psg_request
    jr service_next
effect_turn:
    cp 6
    jr nc,effect_score
    add a,2
    ld (push_state),a
    jr service_next
effect_score:
    ld hl,9
    push hl
    call banked_call
    defw _pl_round_score_add,6
    pop hl
service_next:
    ld de,BEAR_SIZE
    add ix,de
    pop af
    dec a
    jp nz,service_bear
service_end:
    pop ix
    pop iy
    ret

; Gangow_TileBelow (2889h) gates the block check in Gangow_Update.
; Avoid the extra reads when the block pool is empty.
bear_floor_for_blocks:
    ld a,(ix+BEAR_Y)
    or a
    ret z
    cp 0c8h
    jr nc,no_bear_floor
    inc a
    ld b,a
    ld a,(ix+BEAR_X)
    sub 5
    call terrain
    and 0e0h
    ret nz
    ld a,(ix+BEAR_X)
    add a,4
    call terrain
    and 0e0h
    ret
no_bear_floor:
    xor a
    ret

vulnerable_bear:
    ld a,(ix+BEAR_ACTIVE)
    or a
    ret z
    ld a,(ix+BEAR_DORMANT)
    or a
    jr nz,bear_unavailable
    ld a,(ix+BEAR_STATE)
    cp 3
    ret
bear_unavailable:
    xor a
    ret
splash_bear:
    push ix
    call _pl_gangow_splash
    pop hl
sound_splash:
    ld a,8ch
    jp pl_psg_request

blank_ground: defb 0,0,0,0

SECTION bss_compiler
terrain_classes: defs 2
clear_state:
_pl_level_gangow: defs BEAR_COUNT*BEAR_SIZE
_pl_level_rock: defs HAZARD_SIZE
_pl_level_bomb: defs HAZARD_SIZE
_pl_gangow_player_hidden: defs 1
_pl_player_reaction_frame: defs 1
gangow_scroll: defs 2
actor_scroll: defs 2
push_state: defs 1
push_timer: defs 1
invincible: defs 1
bomb_edit_pending: defs 1
clear_end:
last_map_row: defs 1
bomb_edit_x: defs 1
bomb_edit_y: defs 1
spawn_dormant: defs 1
spawn_y: defs 1
spawn_row_index: defs 1
player_x: defs 1
player_y: defs 1
egg_y: defs 1
hazard_target_x: defs 1
hazard_target_y: defs 1
hazard_target_bear: defs 1
scroll_delta: defs 1
target_map_row: defs 1
