; Normal round egg dispatcher, states 12h through 14h. The MSX adapter
; keeps world Y in a wide 8.8 accumulator through the 880-pixel map.
SECTION CODE_4
PUBLIC _pl_preview_egg_init, _pl_preview_egg_tick, _pl_preview_egg_roll_high
EXTERN banked_call, _penguin, _pl_bg_anim_frame, _pl_level_rock
EXTERN _pl_level_rock_at_point, _pl_level_player_begin_hit
EXTERN _pl_moving_blocks, _pl_blocks_egg_support, _pl_c0_live_contact, _pl_egg12_step_h28
EXTERN _pl_egg_roll_x, _pl_egg_vx_fp, _pl_player_run_flag

_pl_preview_egg_init:
    ld hl,egg_storage
    ld de,egg_storage+1
    ld bc,egg_storage_end-egg_storage-1
    ld (hl),0
    ldir
    ld a,12h
    ld (_egg),a
    ld (_pl_preview_egg_state),a
    ld a,0b8h
    ld (_egg+2),a
    ld (_pl_preview_egg_x),a
    ld (_pl_preview_egg_x_fp+1),a
    ld a,80
    ld (_egg+3),a
    ld (_egg+5),a
    ld (_pl_preview_egg_y),a
    ld (_pl_preview_egg_world_y),a
    ld (_pl_preview_egg_probe_world_y),a
    ld (_pl_preview_egg_world_y_fp+1),a
    ld a,80h
    ld (_pl_preview_egg_marker_screen_y),a
    ld a,0ffh
    ld (_pl_preview_egg_left_class),a
    ld (_pl_preview_egg_right_class),a
    ld a,1
    ld (support_actors+1),a
    ld (support_actors+4),a
    ld (support_actors+7),a
    ld hl,0
    ld (_pl_egg_vx_fp),hl
    ret

_pl_preview_egg_roll_high:
    ld a,(_egg+5)
    ld l,a
    ld h,0
    ret

_pl_preview_egg_tick:
    ld hl,2
    add hl,sp
    ld e,(hl)
    inc hl
    ld d,(hl)
    inc hl
    ld c,(hl)
    inc hl
    ld b,(hl)
    ld a,b
    or c
    ret z
    ld a,(_pl_preview_round_lost)
    ld hl,_pl_preview_round_won
    or (hl)
    ret nz
    ld (terrain_world),bc
    ld (terrain_world+2),de
    ld a,(_pl_bg_anim_frame)
    ld (terrain_world+4),a
    ld a,(_egg)
    cp 12h
    jp z,egg_on_ground
    cp 13h
    jp z,egg_in_air
    cp 14h
    jp z,egg_in_air
    jp publish_egg_x

egg_on_ground:
    ld hl,(_pl_preview_egg_world_y)
    or a
    sbc hl,de
    jp c,ground_outside
    ld a,h
    or a
    jp nz,ground_outside
    ld a,l
    cp 192
    jp nc,ground_outside
    ld (_egg+3),a
    ld a,(_pl_moving_blocks+6)
    ld hl,_pl_moving_blocks+17
    or (hl)
    ld hl,_pl_moving_blocks+28
    or (hl)
    jr nz,probe_mobile_support
    ; The proof bits were initialized once. Inactive slots carry no overlap.
    ld (support_actors),a
    ld (support_actors+3),a
    ld (support_actors+6),a
    ld a,(_pl_level_rock+3)
    or a
    jp nz,rock_external_state
    call egg_ground_static
    jr nc,egg_external_support
    jp ground_proof
probe_mobile_support:
    ld hl,support_actors
    push hl
    ld a,(_pl_preview_egg_x)
    ld l,a
    ld h,0
    push hl
    ld hl,(_pl_preview_egg_world_y)
    push hl
    push de
    call banked_call
    defw _pl_blocks_egg_support,7
    pop de
    pop de
    pop de
    pop de

egg_external_support:
    ld a,(_pl_level_rock+3)
    or a
    jr nz,rock_external_state
    ld (external_rock),a
    jr egg_probe_terrain
rock_external_state:
    ld a,32h
    ld (external_rock),a
    ld a,(_pl_level_rock+6)
    ld (external_rock+1),a
    ld a,1
    ld (external_rock+2),a
    ld a,(_egg+3)
    call rock_at_egg
    ld (external_rock+3),a
    ld a,(_pl_level_rock+7)
    or a
    ld hl,128
    jr nz,set_external_speed
    ld hl,-128
set_external_speed:
    ld (external_rock+4),hl
egg_probe_terrain:
    ld hl,_egg
    push hl
    ld hl,external_rock
    push hl
    ld hl,terrain_world
    push hl
    ld hl,support_actors
    push hl
    ld hl,1
    push hl
    ld hl,egg_proof
    push hl
    call _pl_egg12_step_h28
    ld a,l
    ld hl,12
    add hl,sp
    ld sp,hl
ground_proof:
    ld (_pl_preview_egg_outcome),a
    ld a,(egg_proof)
    or a
    jr nz,ground_transition
    ld a,(egg_proof+4)
    or a
    jr nz,ground_transition
    ld a,(_pl_preview_egg_x)
    ld b,a
    ld a,(_egg+3)
    ld c,a
    ld a,b
    call world_class
    cp 0c0h
    call z,notify_force_field
ground_transition:
    ld a,(_egg)
    cp 12h
    jr z,ground_roll
    cp 13h
    jr nz,ground_report
    ld a,(_pl_preview_egg_state)
    cp 13h
    jr z,ground_run_gate
    xor a
    ld (_pl_preview_egg_grounded),a
    ld hl,0
    ld (_pl_preview_egg_vy_fp),hl
ground_run_gate:
    ld a,(_pl_player_run_flag)
    or a
    jr nz,ground_report
    ld hl,0
    ld (_pl_egg_vx_fp),hl
    jr ground_report
ground_roll:
    call roll_egg
ground_report:
    ld a,(_egg)
    ld (_pl_preview_egg_state),a
    ld a,(egg_proof)
    or a
    jr nz,clear_ground_evidence
    ld a,(egg_proof+4)
    cp 4
    jr z,clear_ground_evidence
    cp 2
    jr z,clear_ground_evidence
    ld a,(egg_proof+1)
    ld (_pl_preview_egg_left_class),a
    ld a,(egg_proof+2)
    ld (_pl_preview_egg_right_class),a
    ld hl,(_pl_preview_egg_world_y)
    ld (_pl_preview_egg_probe_world_y),hl
    jp publish_egg_x
clear_ground_evidence:
    call clear_evidence
    jp publish_egg_x
; Common case: no moving support or rock. Both probes share one row.
; Dynamic gates use the full state-12 proof path.
egg_ground_static:
    ld hl,(_pl_preview_egg_world_y)
    call egg_class_row
    ret nc
    ld a,(_egg+2)
    sub 5
    call static_probe_x
    cp 0e0h
    jr z,static_fallback
    ld b,a
    ld a,(_egg+2)
    add a,5
    call static_probe_x
    cp 0e0h
    jr z,static_fallback
    ld c,a
    xor a
    ld (egg_proof),a
    ld (egg_proof+3),a
    ld a,b
    ld (egg_proof+1),a
    ld a,c
    ld (egg_proof+2),a
    or b
    and 0e0h
    jr z,static_fall
    ld a,b
    and c
    cp 90h
    jr nz,static_stay
    ld a,b
    or c
    cp 90h
    jr nz,static_stay
static_fall:
    ld a,3
    ld (egg_proof+4),a
    ld a,13h
    ld (_egg),a
    ld a,(_egg+1)
    ld (_egg+4),a
    ld a,(_egg+2)
    sub 8
    ld (_egg+5),a
    ld a,1
    jr static_result
static_stay:
    xor a
    ld (egg_proof+4),a
static_result:
    ld (egg_proof+5),a
    scf
    ret
; HL = world Y. Return carry set and DE = row base if in bounds.
egg_class_row:
    ld a,h
    cp 3
    jr c,egg_row_in_bounds
    jr nz,static_fallback
    ld a,l
    cp 70h
    jr nc,static_fallback
egg_row_in_bounds:
    ld a,l
    and 0f8h
    ld l,a
    add hl,hl
    add hl,hl
    ld de,(terrain_world)
    add hl,de
    ex de,hl
    scf
    ret

static_probe_x:
    rrca
    rrca
    rrca
    and 31
    ld l,a
    ld h,0
    add hl,de
    ld a,(hl)
    and 0f0h
    ret
static_fallback:
    or a
    ret

ground_outside:
    ld a,3
    ld (_pl_preview_egg_outcome),a
    ret

egg_in_air:
    ld a,(_pl_preview_egg_grounded)
    or a
    jp nz,publish_egg_x
    ld hl,(_pl_preview_egg_world_y_fp)
    ld (candidate_y),hl
    ld hl,(_pl_preview_egg_world_y_fp+2)
    ld (candidate_y+2),hl
    xor a
    ld (catch_allowed),a
    ld hl,(_pl_preview_egg_world_y)
    ld de,(terrain_world+2)
    or a
    sbc hl,de
    ld a,l
    ld (_egg+3),a
    ld a,(_egg)
    cp 14h
    jr nz,move_falling
    ld hl,(_pl_preview_egg_world_y)
    call egg_touches_player
    jr c,carry_roll
    ld a,13h
    ld (_egg),a
carry_roll:
    call roll_egg
    ld a,(_pl_preview_egg_state)
    cp 13h
    jr nz,fall_coordinates
    jr integrate_fall
move_falling:
    call move_falling_x
    ld a,1
    ld (catch_allowed),a
integrate_fall:
    ld hl,(candidate_y)
    ld de,(_pl_preview_egg_vy_fp)
    add hl,de
    ld (candidate_y),hl
    ld hl,(candidate_y+2)
    jr nc,fall_high
    inc hl
fall_high:
    bit 7,d
    jr z,fall_store_high
    dec hl
fall_store_high:
    ld (candidate_y+2),hl
    ld hl,64
    add hl,de
    bit 7,h
    jr nz,save_fall_velocity
    ld a,h
    cp 7
    jp c,save_fall_velocity
    ld l,0
save_fall_velocity:
    ld (_pl_preview_egg_vy_fp),hl
fall_coordinates:
    ld hl,(candidate_y+1)
    ld (next_world_y),hl
    ld (_pl_preview_egg_probe_world_y),hl
    ld de,(_pl_preview_egg_world_y)
    or a
    sbc hl,de
    ld (fallen_pixels),hl
    ld a,(_egg+2)
    ld (_pl_preview_egg_x),a
    call clear_evidence
    ld hl,(next_world_y)
    ld de,(terrain_world+2)
    or a
    sbc hl,de
    jp c,save_fall
    ld (fall_screen_y),hl
    ld a,h
    or a
    jp nz,fall_outcome
    ld a,l
    call rock_at_egg
    or a
    jr nz,fall_marker_check
    ld a,(fall_screen_y)
    cp 0b8h
    jr nc,fall_check_catch_break
    ld a,(_pl_preview_egg_x)
    ld b,a
    ld a,(fall_screen_y)
    ld c,a
    ld a,b
    call world_class
    or a
    jr z,fall_check_catch_clear
    cp 90h
    jr z,fall_check_catch_clear
fall_marker_check:
    ld a,(_pl_preview_egg_marker_screen_y)
    add a,8
    ld hl,fall_screen_y
    cp (hl)
    jr c,fall_check_catch_break
    ld a,1
    jr fall_check_catch
fall_check_catch_break:
    ld a,2
    jr fall_check_catch
fall_check_catch_clear:
    xor a
fall_check_catch:
    push af
    ld a,(catch_allowed)
    or a
    jr z,apply_fall_route
    ld hl,(next_world_y)
    call egg_touches_player
    jr nc,apply_fall_route
    pop af
    ld a,(_pl_preview_egg_marker_screen_y)
    add a,8
    ld hl,fall_screen_y
    cp (hl)
    jr c,fall_lost
    call begin_carried
    call align_fall_y
    jp save_fall
apply_fall_route:
    pop af
    or a
    jp z,save_fall
    dec a
    jr z,fall_land
fall_outcome:
    ld hl,(terrain_world+2)
    ld de,784
    or a
    sbc hl,de
    jr c,fall_lost
    ld a,1
    ld (_pl_preview_round_won),a
fall_land:
    ld a,12h
    ld (_egg),a
    call align_fall_y
    ld a,1
    ld (_pl_preview_egg_grounded),a
    jp save_fall
fall_lost:
    ld a,(pl_dev_egg_invincible)
    or a
    jr nz,fall_land
    ld a,1
    call pl_egg_lose
save_fall:
    ld hl,(fallen_pixels)
    bit 7,h
    jr nz,save_fall_position
    ld a,h
    or a
    jr nz,fall_saturate
    ld a,(_pl_preview_egg_falls)
    add a,l
    jp nc,save_fall_pixels
fall_saturate:
    ld a,255
save_fall_pixels:
    ld (_pl_preview_egg_falls),a
save_fall_position:
    ld hl,(next_world_y)
    ld (_pl_preview_egg_world_y),hl
    ld a,l
    ld (_pl_preview_egg_y),a
    ld hl,(candidate_y)
    ld (_pl_preview_egg_world_y_fp),hl
    ld hl,(candidate_y+2)
    ld (_pl_preview_egg_world_y_fp+2),hl
    ld a,(_egg)
    ld (_pl_preview_egg_state),a
publish_egg_x:
    ld hl,(_egg+1)
    ld (_pl_preview_egg_x_fp),hl
    ld a,h
    ld (_pl_preview_egg_x),a
    ld a,(_egg+5)
    add a,2
    and 1ch
    rrca
    rrca
    ld (_pl_preview_egg_frame),a
    ret

align_fall_y:
    ld a,(fall_screen_y)
    and 0f0h
    ld (_egg+3),a
    ld l,a
    ld h,0
    ld de,(terrain_world+2)
    add hl,de
    ld (next_world_y),hl
    ld (candidate_y+1),hl
    xor a
    ld (candidate_y),a
    ld (candidate_y+3),a
    ret

clear_evidence:
    ld a,255
    ld (_pl_preview_egg_left_class),a
    ld (_pl_preview_egg_right_class),a
    ret

roll_egg:
    ld hl,_egg+1
    push hl
    ld hl,_egg+4
    push hl
    ld hl,(_pl_preview_egg_world_y)
    push hl
    call banked_call
    defw _pl_egg_roll_x,6
    pop de
    pop de
    pop de
    ret

; Collide_WithYOffset compares the egg's bottom point with the player's
; -14/+0 interval. Use full world Y before applying the byte-space X test.
SECTION code_compiler
egg_touches_player:
    ex de,hl
    ld hl,(_penguin+5)
    inc hl
    inc hl
    ex de,hl
    or a
    sbc hl,de
    ld a,h
    or a
    ret nz
    ld a,l
    cp 14
    ret nc

egg_contact_x:
    ld a,(_penguin+1)
    inc a
    ld c,a
    ld a,(_egg+2)
    sub 7
    cp c
    jr nc,egg_contact_far
    add a,14
    cp c
    ccf
    ret
egg_contact_far:
    ld b,a
    ld a,c
    add a,14
    ld c,a
    ld a,b
    cp c
    ret
SECTION CODE_4
move_falling_x:
    ld hl,(_pl_egg_vx_fp)
    ld a,h
    or l
    ret z
    ld a,(_egg+2)
    bit 7,h
    jr z,fall_probe_right
    sub 18
fall_probe_right:
    add a,9
    ld b,a
    ld a,(_egg+3)
    dec a
    ld c,a
    ld a,b
    push bc
    call world_class
    pop bc
    push af
    ld a,c
    sub 12
    ld c,a
    ld a,b
    call world_class
    pop bc
    or b
    and 0e0h
    ld hl,(_pl_egg_vx_fp)
    jr z,fall_add_x
    ld hl,0
    ld (_pl_egg_vx_fp),hl
fall_add_x:
    ld de,(_egg+1)
    add hl,de
    ld (_egg+1),hl
    ld hl,(_pl_egg_vx_fp)
    ld de,(_egg+4)
    add hl,de
    ld (_egg+4),hl
    ret

begin_carried:
    ld hl,0
    ld (_pl_preview_egg_vy_fp),hl
    ld a,(_egg+2)
    ld b,a
    ld a,(_penguin+1)
    add a,8
    cp b
    ld hl,0180h
    jr c,carry_speed
    ld hl,-384
carry_speed:
    ld (_pl_egg_vx_fp),hl
    ld a,14h
    ld (_egg),a
    ld a,(terrain_world+2)
    ld b,a
    ld a,(_penguin+5)
    add a,8
    sub b
    cp 0f8h
    jr c,carry_probe_right
    sub 32
carry_probe_right:
    ld c,a
    ld a,(_penguin+1)
    add a,24
    push bc
    call world_class
    pop bc
    and 0e0h
    ret z
    ld a,(_penguin+1)
    sub 8
    call world_class
    and 0e0h
    ret z
    call banked_call
    defw _pl_level_player_begin_hit,7
    ret

; A = X, C = screen Y.
world_class:
    ld b,a
    ld a,c
    cp 0c0h
    jr nc,world_class_empty
    ld e,c
    ld d,0
    ld hl,(terrain_world+2)
    add hl,de
    call egg_class_row
    jr nc,world_class_invalid
    ld a,b
    call static_probe_x
    cp 0e0h
    ret nz
    ld a,1
    ld (terrain_world+6),a
    ld a,(terrain_world+4)
    or a
    ld a,0e0h
    ret z
    jr world_class_empty
world_class_invalid:
    ld a,1
    ld (terrain_world+5),a
world_class_empty:
    xor a
    ret

rock_at_egg:
    ld c,a
    ld a,(_pl_level_rock+3)
    or a
    ret z
    ld a,(_pl_preview_egg_x)
    ld l,a
    ld h,0
    push hl
    ld l,c
    push hl
    call banked_call
    defw _pl_level_rock_at_point,7
    pop de
    pop de
    ld a,l
    ret

notify_force_field:
    ld a,(_pl_preview_egg_x)
    ld l,a
    ld h,0
    push hl
    ld hl,(_pl_preview_egg_world_y)
    push hl
    ld hl,(terrain_world+2)
    push hl
    call banked_call
    defw _pl_c0_live_contact,1
    pop de
    pop de
    pop de
    ret

SECTION bss_compiler
PUBLIC _pl_preview_egg_x, _pl_preview_egg_y, _pl_preview_egg_state
PUBLIC _pl_preview_egg_frame, _pl_preview_egg_outcome, _pl_preview_egg_falls
PUBLIC _pl_preview_egg_world_y, _pl_preview_egg_x_fp, _pl_preview_egg_grounded
PUBLIC _pl_preview_egg_marker_screen_y, _pl_preview_round_lost, _pl_preview_round_won
PUBLIC _pl_preview_egg_left_class, _pl_preview_egg_right_class
PUBLIC _pl_preview_egg_probe_world_y, _pl_preview_egg_world_y_fp, _pl_preview_egg_vy_fp
egg_storage:
_pl_preview_egg_x: defb 0
_pl_preview_egg_y: defb 0
_pl_preview_egg_state: defb 0
_pl_preview_egg_frame: defb 0
_pl_preview_egg_outcome: defb 0
_pl_preview_egg_falls: defb 0
_pl_preview_egg_world_y: defw 0
_pl_preview_egg_x_fp: defw 0
_pl_preview_egg_grounded: defb 0
_pl_preview_egg_marker_screen_y: defb 0
_pl_preview_round_lost: defb 0
_pl_preview_round_won: defb 0
_pl_preview_egg_left_class: defb 0
_pl_preview_egg_right_class: defb 0
_pl_preview_egg_probe_world_y: defw 0
_egg: defs 6
terrain_world: defs 7
external_rock: defs 6
support_actors: defs 9
egg_proof: defs 6
_pl_preview_egg_world_y_fp: defs 4
_pl_preview_egg_vy_fp: defw 0
candidate_y: defs 4
next_world_y: defw 0
fall_screen_y: defw 0
fallen_pixels: defw 0
catch_allowed: defb 0
egg_storage_end:

SECTION code_compiler
PUBLIC pl_egg_lose
pl_egg_lose:
    push af
    ld a,(pl_dev_egg_invincible)
    or a
    jr nz,egg_loss_ignored
    pop af
    ld (_pl_preview_round_lost),a
    ret
egg_loss_ignored:
    pop af
    ret

SECTION bss_compiler
PUBLIC pl_dev_egg_invincible
pl_dev_egg_invincible: defb 0
