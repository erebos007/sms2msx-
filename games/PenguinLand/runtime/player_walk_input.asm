; Penguin_WalkInput (134Dh), adapted to the MSX controller flags and
; collision plane. Source logic keeps signed 8.8 Vx and caps it at ±0100h.
SECTION CODE_4
PUBLIC _pl_player_walk_service
EXTERN _penguin, _player_facing_right, _level_classes, _pl_bg_anim_frame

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
PUBLIC pl_player_walk_regs
; B = left and C = right, as normalized by the native dispatcher.
pl_player_walk_regs:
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
    ld a,l
    or h
    jr z,integrate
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
    jr nz,blocked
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
    jr nz,blocked
    ld hl,(_penguin+5)
    ld de,3
    add hl,de
    call solid_at
    jr z,integrate
blocked:
    ld hl,0
    ld (_pl_player_vx_fp),hl
integrate:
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
PUBLIC _pl_player_vx_fp, _pl_player_run_counter
PUBLIC _pl_player_run_flag, _pl_player_horizontal_previous
_pl_player_vx_fp: defw 0
_pl_player_run_counter: defb 0
_pl_player_run_flag: defb 0
_pl_player_horizontal_previous: defb 0
