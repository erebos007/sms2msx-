; Normal round player dispatcher. Shared RAM retains the current MSX
; object layout while SMS walk, jump and landing rules are ported.
SECTION CODE_6
PUBLIC _pl_gameplay_step
PUBLIC _pl_player_reset_dig, _pl_player_start_dig
EXTERN banked_call
EXTERN _penguin, _read_direction, _read_jump, _input_last, _input_trig
EXTERN _previous_trigger, _penguin_frame, _frame_count, _idle_clock
EXTERN _pl_level_gangow_player_tick, _pl_player_scroll_px, _pl_player_on_egg
EXTERN _pl_onegg_runtime_service, _pl_onegg_runtime_enter, _pl_player_start_jump_velocity
EXTERN _pl_level_rock, _pl_level_rock_at_point, pl_player_floor_support_regs
EXTERN pl_player_walk_accelerate, pl_player_walk_probe, pl_player_walk_integrate, _pl_player_vx_fp
EXTERN _pl_grounded_egg_push, _pl_airborne_egg_push, pl_air_wall_probe
EXTERN _pl_blocks_try_ground_push, pl_player_stop_x, pl_bonus_reverse
EXTERN _pl_preview_egg_world_y, _pl_preview_round_lost
EXTERN _pl_actor_step, pl_actor_add_x, _pl_player_terrain_solid, _world

_pl_gameplay_step:
    xor a
    ld (pl_air_wall_probe),a
    call _read_direction
    ld a,l
    ld (_input_last),a
    sub 6
    cp 3
    ld a,0
    adc a,0
    ld (walk_left),a
    ld a,(_input_last)
    sub 2
    cp 3
    ld a,0
    adc a,0
    ld (walk_right),a
    call _read_jump
    ld a,l
    ld (_input_trig),a
    ld hl,(_penguin)
    ld (previous_x),hl
    ld hl,(_penguin+2)
    ld (previous_x+2),hl
    ld hl,(_pl_player_scroll_px)
    push hl
    call banked_call
    defw _pl_level_gangow_player_tick,7
    pop de
    ld a,l
    or a
    jr z,handle_dig
    call _pl_player_reset_dig
    jp save_trigger

handle_dig:
    ld hl,_pl_player_dig_ticks
    ld a,(hl)
    or a
    jr z,not_digging
    dec (hl)
    ld hl,dig_clock
    dec (hl)
    jr nz,dig_pose
    ld (hl),5
    ld hl,dig_phase
    inc (hl)
dig_pose:
    ld a,(dig_phase)
    and 3
    ld e,a
    ld d,0
    ld hl,dig_frames
    add hl,de
    ld a,(hl)
    ld (_pl_player_dig_frame),a
    jp save_trigger
not_digging:
    ld (_pl_player_dig_frame),a

    ld a,(_penguin+10)
    or a
    jr z,air_animation
    call reset_air_animation
    jr handle_on_egg
air_animation:
    ld a,(_pl_player_on_egg)
    or a
    jr nz,handle_on_egg
    ld hl,_pl_player_air_clock
    dec (hl)
    jr nz,handle_on_egg
    ld (hl),6
    ld a,(_pl_player_air_phase)
    inc a
    and 3
    ld (_pl_player_air_phase),a
handle_on_egg:
    ld a,(_input_trig)
    ld l,a
    ld h,0
    push hl
    ld a,(_previous_trigger)
    ld l,a
    push hl
    call _pl_onegg_runtime_service
    pop de
    pop de
    ld a,l
    or a
    jr z,ground_actions
    call jump_edge
    call nz,reset_air_animation
    jp save_trigger

ground_actions:
    ld a,(_penguin+10)
    or a
    jr z,walk
    ld bc,(_penguin+1)
    ld hl,(_penguin+5)
    ld de,16
    add hl,de
    call pl_player_floor_support_regs
    or a
    jr z,start_walk_fall
    call rock_motion
    call jump_edge
    jr z,walk
    call _pl_player_start_jump_velocity
    ld (_pl_player_vy_fp),hl
    xor a
    ld (_penguin+10),a
    jp save_trigger

; 0E9Eh: loss of support switches state before walking/jump input.
; Penguin_StartFall starts with zero VY and returns until the next tick.
start_walk_fall:
    xor a
    ld (_penguin+10),a
    ld (_penguin+9),a
    ld hl,0
    ld (_pl_player_vy_fp),hl
    call reset_air_animation
    jp save_trigger

walk:
    call walk_direction
    call pl_player_walk_accelerate
    ld a,(_penguin+10)
    or a
    jr nz,ground_walk
    ; SMS tests the landing-on-egg branch before a sustained side contact.
    ld hl,(previous_x+2)
    push hl
    ld hl,(previous_x)
    push hl
    call _pl_onegg_runtime_enter
    pop de
    pop de
    ld a,l
    or a
    jp nz,save_trigger
    call walk_direction
    call _pl_airborne_egg_push
    call pl_player_walk_probe
    call pl_player_walk_integrate
    jr gravity

ground_walk:
    call pl_player_walk_probe
    jr nc,ground_egg
    call banked_call
    defw _pl_blocks_try_ground_push,7
    ld a,l
    or a
    call z,pl_player_stop_x
ground_egg:
    call walk_direction
    call _pl_grounded_egg_push
    call pl_player_walk_integrate
ground_move:
    ; Penguin_Walk only integrates X. The next tick checks the new floor.
    ld a,(_penguin+8)
    ld hl,(_penguin+1)
    call pl_actor_add_x
    ld (_penguin+1),hl
    ld a,h
    add a,a
    sbc a,a
    ld (_penguin+3),a
    call walk_animation
    jp save_trigger

gravity:
    ld hl,(_pl_player_vy_fp)
    ld a,(_penguin+4)
    ld e,a
    ld d,0
    add hl,de
    ld (y_integral),hl
    ld a,h
    ld (_penguin+9),a
    ld hl,(_pl_player_vy_fp)
    ld de,32
    add hl,de
    bit 7,h
    jr nz,shorten_jump
    ld a,h
    cp 7
    jr c,save_vy
    ld l,0
    jr save_vy
shorten_jump:
    ld a,(_input_trig)
    or a
    jr nz,save_vy
    ld a,(_previous_trigger)
    or a
    jr z,save_vy
    sra h
    rr l
save_vy:
    ld (_pl_player_vy_fp),hl
    ld hl,_penguin
    push hl
    ld hl,_pl_player_terrain_solid
    push hl
    ld hl,_world
    push hl
    call _pl_actor_step
    pop de
    pop de
    pop de
    ld a,(_penguin+10)
    or a
    jr nz,clear_vy
    ld hl,(y_integral)
    ld a,h
    or a
    jr z,keep_fraction
    ld a,(_penguin+9)
    or a
    jr nz,keep_fraction
clear_vy:
    ld hl,0
    ld (_pl_player_vy_fp),hl
keep_fraction:
    ld a,l
    ld (_penguin+4),a
    ld a,(_frame_count)
    rrca
    rrca
    rrca
    and 1
    ld (_penguin_frame),a
    call check_player_fall
save_trigger:
    ld a,(_input_trig)
    ld (_previous_trigger),a
    ret

; Penguin_Air stops testing the floor at screen Y=C0h. The SMS
; coordinate then wraps. In the port, the camera follows the egg and
; actor Y is wide: lose the round if the player falls out of view
; while the egg remains more than 120 pixels behind.
check_player_fall:
    ld hl,(_penguin+5)
    ld de,(_pl_player_scroll_px)
    or a
    sbc hl,de
    ret c
    ld de,200
    or a
    sbc hl,de
    ret c
    ld hl,(_penguin+5)
    ld de,(_pl_preview_egg_world_y)
    or a
    sbc hl,de
    ret c
    ld de,120
    or a
    sbc hl,de
    ret c
    ld a,1
    ld (_pl_preview_round_lost),a
    ret

walk_direction:
    ld a,(walk_left)
    ld b,a
    ld a,(walk_right)
    ld c,a
    ret

reset_air_animation:
    xor a
    ld (_pl_player_air_phase),a
    ld a,4
    ld (_pl_player_air_clock),a
    ret

_pl_player_reset_dig:
    xor a
    ld (_pl_player_dig_frame),a
    ld (_pl_player_dig_ticks),a
    ret

_pl_player_start_dig:
    ; 0FD1h: align the foot anchor to the macrocell center.
    ld hl,(_penguin)
    ld de,0800h
    add hl,de
    ld de,(_penguin+2)
    jr nc,dig_align_low
    inc de
dig_align_low:
    ld a,h
    and 0f0h
    ld h,a
    ld l,0
    ld (_penguin),hl
    ld (_penguin+2),de
    ld hl,0
    ld (_pl_player_vx_fp),hl
    ld (_pl_player_vy_fp),hl
    ld (_penguin+8),hl
    xor a
    ld (dig_phase),a
    ld a,5
    ld (dig_clock),a
    ld a,40
    ld (_pl_player_dig_ticks),a
    ld a,1bh
    ld (_pl_player_dig_frame),a
    ret

jump_edge:
    ld a,(_input_trig)
    or a
    ret z
    ld a,(_previous_trigger)
    or a
    jr z,new_jump
    xor a
    ret
new_jump:
    inc a
    ret

rock_motion:
    ld a,(_pl_level_rock+3)
    or a
    ret z
    ld a,(_pl_level_rock+6)
    or a
    ret nz
    ld a,(_penguin+1)
    add a,8
    ld l,a
    ld h,0
    push hl
    ld a,(_pl_player_scroll_px)
    ld b,a
    ld a,(_penguin+5)
    add a,16
    sub b
    ld l,a
    push hl
    call banked_call
    defw _pl_level_rock_at_point,7
    pop de
    pop de
    ld a,l
    or a
    ret z
    ld a,(_pl_level_rock+7)
    or a
    ld de,128
    ld bc,0
    jr nz,move_on_rock
    ld de,-128
    dec bc
move_on_rock:
    ld hl,(_penguin)
    add hl,de
    ld (_penguin),hl
    ld hl,(_penguin+2)
    adc hl,bc
    ld (_penguin+2),hl
    ret

walk_animation:
    ld hl,(_pl_player_stride)
    ld de,(_pl_player_vx_fp)
    add hl,de
    ld (_pl_player_stride),hl
    ld a,(walk_left)
    or d
    or e
    ld b,a
    ld a,(walk_right)
    or b
    jr z,idle_animation
    ld a,h
    rrca
    rrca
    and 7
    ld hl,walk_frames
    jr select_ground_frame
idle_animation:
    ld hl,_idle_clock
    inc (hl)
    ld a,(pl_bonus_reverse)
    or a
    ld b,8
    jr z,idle_threshold
    ld b,12
idle_threshold:
    ld a,(hl)
    cp b
    ret nz
    ld (hl),0
    ld a,(_pl_player_idle_phase)
    inc a
    and 3
    ld (_pl_player_idle_phase),a
    ld hl,idle_frames
select_ground_frame:
    ld e,a
    ld d,0
    add hl,de
    ld a,(hl)
    ld (_pl_player_ground_frame),a
    ret
walk_frames: defb 7,9,11,9,7,13,15,13
idle_frames: defb 1,3,5,3
dig_frames: defb 1bh,1dh,1fh,1dh

SECTION bss_compiler
PUBLIC _pl_player_vy_fp, _pl_player_stride, _pl_player_ground_frame
PUBLIC _pl_player_idle_phase, _pl_player_air_phase, _pl_player_air_clock
PUBLIC _pl_player_dig_frame, _pl_player_dig_ticks
_pl_player_vy_fp: defw 0
_pl_player_stride: defw 0
_pl_player_ground_frame: defb 0
_pl_player_idle_phase: defb 0
_pl_player_air_phase: defb 0
_pl_player_air_clock: defb 0
walk_left: defb 0
walk_right: defb 0
previous_x: defs 4
y_integral: defw 0
_pl_player_dig_frame: defb 0
_pl_player_dig_ticks: defb 0
dig_clock: defb 0
dig_phase: defb 0
