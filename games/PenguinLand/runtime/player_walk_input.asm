; Penguin_WalkInput (134Dh), adapted to the MSX controller flags and
; collision plane. Source logic keeps signed 8.8 Vx and caps it at ±0100h.
SECTION CODE_4
PUBLIC _pl_player_walk_service
EXTERN _penguin, _player_facing_right, _level_classes, _pl_bg_anim_frame
EXTERN _pl_level_rock, _pl_player_scroll_px

_pl_player_walk_service:
    ; sccz80 pushes left, then right, as two stack words.
    ld hl,2
    add hl,sp
    ld c,(hl)
    inc hl
    inc hl
    ld b,(hl)
    jp pl_player_walk_regs

SECTION code_compiler
PUBLIC pl_player_walk_regs, pl_player_walk_accelerate, pl_player_walk_probe, pl_player_walk_integrate
PUBLIC pl_player_stop_x
pl_player_walk_regs:
    call pl_player_walk_accelerate
    call pl_player_walk_probe
    call c,pl_player_stop_x
pl_player_walk_integrate:
    ; Keep the integer X for Object_MoveX's MSX equivalent. The carry
    ; from the fractional byte contributes one pixel to the integer Vx.
    ld hl,(_pl_player_vx_fp)
    ld a,(_penguin)
    add a,l
    ld (_penguin),a
    ld a,h
    adc a,0
    ld (_penguin+8),a
    ret

; B = left and C = right, as normalized by the native dispatcher.
pl_player_walk_accelerate:
    ld a,b
    or c
    ld d,a
    ld a,(_pl_player_horizontal_previous)
    and d
    ld a,d
    ld (_pl_player_horizontal_previous),a
    jr z,reset_run
    ld hl,_pl_player_run_counter
    inc (hl)
    ld a,(hl)
    cp 50h
    jr nz,walk_speed
    dec (hl)
    ld a,1
    ld (_pl_player_run_flag),a
    jr walk_speed
reset_run:
    xor a
    ld (_pl_player_run_counter),a
    ld (_pl_player_run_flag),a
walk_speed:
    ld hl,(_pl_player_vx_fp)
    ld a,b
    or a
    jr nz,hold_left
    ld a,c
    or a
    jr nz,hold_right
    ld a,h
    or l
    jr z,store_velocity
    bit 7,h
    jr z,accelerate_left
    jr accelerate_right
hold_left:
    xor a
    ld (_player_facing_right),a
accelerate_left:
    ld de,-16
    add hl,de
    bit 7,h
    jr z,store_velocity
    ld a,h
    cp 0ffh
    jr z,store_velocity
    ld hl,-256
    jr store_velocity
hold_right:
    ld a,1
    ld (_player_facing_right),a
accelerate_right:
    ld de,16
    add hl,de
    bit 7,h
    jr nz,store_velocity
    ld a,h
    or a
    jr z,store_velocity
    ld hl,256
store_velocity:
    ld (_pl_player_vx_fp),hl
    ld a,(_pl_level_rock+3)
    or a
    ret z
    ld a,(_penguin+10)
    or a
    ret nz
    jp air_rock_contact

pl_player_walk_probe:
    ld hl,(_pl_player_vx_fp)
    ld a,(_penguin+10)
    or a
    jr nz,ground_probe_velocity
    ld a,1
    ld (pl_air_wall_probe),a
    jr probe_direction
ground_probe_velocity:
    ld a,l
    or h
    ret z
probe_direction:
    ld de,14
    bit 7,h
    jr z,probe_x
    ld e,2
probe_x:
    ld hl,(_penguin+1)
    add hl,de
    ; Tile X is valid only for a pixel coordinate below 256.
    ld a,h
    or a
    jr nz,pl_player_stop_x
    ld a,l
    rrca
    rrca
    rrca
    and 31
    ld c,a
    ld b,0
    ld hl,(_penguin+5)
    ld de,15
    add hl,de
    call solid_at
    jr z,probe_head
    cp 40h
    jr nz,pl_player_stop_x
    call record_block_wall
    ret c
    jr pl_player_stop_x
probe_head:
    ld hl,(_penguin+5)
    ld de,3
    add hl,de
    call solid_at
    ret z
pl_player_stop_x:
    or a
    ld hl,0
    ld (_pl_player_vx_fp),hl
    ret

; The first Object_ProbeSide point is one pixel above the foot.
; Retain the struck macrocell before gravity can change its row.
record_block_wall:
    ld a,(_penguin+10)
    or a
    jr z,record_air_wall
    ld a,(_pl_player_run_counter)
    cp 32
    ccf
    ret nc
    jr record_wall_position
record_air_wall:
    ld a,40h
    ld (pl_air_wall_probe),a
record_wall_position:
    push af
    ld a,c
    add a,a
    add a,a
    add a,a
    ld (pl_air_wall_x),a
    ld hl,(_penguin+5)
    ld de,15
    add hl,de
    ld (pl_air_wall_y),hl
    pop af
    ret

; SMS 1018h: while airborne, test the player's leading edge against the rock.
; At rest use the held direction, or the full box with neither side held.
air_rock_contact:
    push bc
    ld a,(_pl_level_rock+2)
    sub 16
    ld d,a
    add a,8
    ld e,a
    ld a,(_pl_player_scroll_px)
    ld b,a
    ld a,(_penguin+5)
    sub b
    add a,2
    ld h,a
    add a,14
    ld l,a
    call rock_range_overlap
    pop bc
    ret nc

    ld a,(_pl_level_rock+1)
    sub 8
    ld d,a
    add a,16
    ld e,a
    ld hl,(_pl_player_vx_fp)
    ld a,h
    or l
    jr z,air_rock_held
    bit 7,h
    jr nz,air_rock_left
    jr air_rock_right
air_rock_held:
    ld a,b
    or a
    jr nz,air_rock_left
    ld a,c
    or a
    jr nz,air_rock_right
    ld a,(_penguin+1)
    inc a
    ld h,a
    add a,14
    ld l,a
    jr air_rock_side
air_rock_left:
    ld hl,0fe40h
    ld (pl_side_contact_impulse),hl
    ld a,(_penguin+1)
    jr air_rock_point
air_rock_right:
    ld hl,01c0h
    ld (pl_side_contact_impulse),hl
    ld a,(_penguin+1)
    add a,16
air_rock_point:
    ld h,a
    ld l,a
air_rock_side:
    call rock_range_overlap
    ret nc

    ld hl,0
    ld (_pl_player_vx_fp),hl
    ld a,(_pl_level_rock+7)
    or a
    ld de,0080h
    ld bc,0
    jr nz,air_rock_move
    ld de,0ff80h
    dec bc
air_rock_move:
    ld hl,(_penguin)
    add hl,de
    ld (_penguin),hl
    ld hl,(_penguin+2)
    adc hl,bc
    ld (_penguin+2),hl
    ret

; SMS 0C88h. First end is inclusive at the other interval's start.
rock_range_overlap:
    ld a,h
    cp d
    jr nc,rock_range_end
    ld a,l
    cp d
    ccf
    ret
rock_range_end:
    cp e
    ret

; HL = world pixel Y, BC = tile X. Returns NZ for a solid cell.
solid_at:
    ld a,h
    cp 3
    jr c,in_bounds
    jr nz,out_of_bounds
    ld a,l
    cp 70h
    jr nc,out_of_bounds
in_bounds:
    ld a,l
    and 0f8h
    ld l,a
    add hl,hl
    add hl,hl
    add hl,bc
    ld de,_level_classes
    add hl,de
    ld a,(hl)
    and 0f0h
    cp 0e0h
    jr nz,test_solid
    ld a,(_pl_bg_anim_frame)
    or a
    jr z,out_of_bounds
    xor a
    ret
test_solid:
    and 0e0h
    ret
out_of_bounds:
    ld a,1
    or a
    ret

SECTION bss_compiler
PUBLIC pl_side_contact_impulse, pl_air_wall_probe, pl_air_wall_x, pl_air_wall_y
pl_air_wall_probe: defs 1
pl_air_wall_x: defs 1
pl_air_wall_y: defs 2
pl_side_contact_impulse: defs 2
PUBLIC _pl_player_vx_fp, _pl_player_run_counter
PUBLIC _pl_player_run_flag, _pl_player_horizontal_previous
_pl_player_vx_fp: defw 0
_pl_player_run_counter: defb 0
_pl_player_run_flag: defb 0
_pl_player_horizontal_previous: defb 0
