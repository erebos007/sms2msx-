; SlideBlock and falling block pool. Byte-space overlap follows the SMS
; unsigned endpoints, while tile probes translate into absolute WORLD rows.
SECTION CODE_7
PUBLIC _pl_moving_blocks, _pl_blocks_reset, _pl_blocks_begin, _pl_blocks_try_ground_push
PUBLIC _pl_blocks_service, _pl_blocks_touch_gangow, _pl_blocks_egg_support
EXTERN pl_egg_lose
EXTERN banked_call, _pl_terrain_world_set2x2
EXTERN _input_last, _player_facing_right, _pl_player_vx_fp, _pl_player_vy_fp
EXTERN _pl_preview_egg_x, _pl_preview_egg_world_y, _pl_egg_vx_fp
EXTERN _pl_preview_round_lost, _pl_preview_round_won, _pl_bg_anim_frame
EXTERN _pl_level_gangow, _pl_level_player_begin_block_hit
EXTERN pl_air_wall_probe, pl_air_wall_x, pl_air_wall_y
EXTERN _level_classes, _pl_player_scroll_px, pl_psg_button2
EXTERN _pl_player_on_egg

defc BLOCK_Y = 0
defc BLOCK_VY = 2
defc BLOCK_X = 4
defc BLOCK_FRACTION = 5
defc BLOCK_STATE = 6
defc BLOCK_TIMER = 7
defc BLOCK_CELL_X = 8
defc BLOCK_CELL_Y = 9
defc BLOCK_DIRECTION = 10
defc BLOCK_SIZE = 11
defc BLOCK_COUNT = 3
defc GANGOW_SIZE = 19

_pl_blocks_reset:
    ld hl,_pl_moving_blocks
    ld de,_pl_moving_blocks+1
    ld bc,BLOCK_COUNT*BLOCK_SIZE-1
    ld (hl),0
    ldir
    xor a
    ld (push_counter),a
    ret

_pl_blocks_begin:
    push iy
    ld iy,4
    add iy,sp
    ld e,(iy+6)
    ld d,(iy+4)
    ld b,(iy+2)
    ld c,(iy+0)
    pop iy
    jp begin_block

; E/D=macrocell, B=state, C=direction.
begin_block:
    push ix
    ld ix,_pl_moving_blocks
    ld a,BLOCK_COUNT
allocate_slot:
    push af
    ld a,(ix+BLOCK_STATE)
    or a
    jr z,allocate_block
    push de
    ld de,BLOCK_SIZE
    add ix,de
    pop de
    pop af
    dec a
    jr nz,allocate_slot
    ld hl,0
    pop ix
    ret
allocate_block:
    pop af
    ld (ix+BLOCK_CELL_X),e
    ld (ix+BLOCK_CELL_Y),d
    ld a,e
    add a,a
    add a,a
    add a,a
    add a,8
    ld (ix+BLOCK_X),a
    ld l,d
    ld h,0
    add hl,hl
    add hl,hl
    add hl,hl
    ld de,16
    add hl,de
    ld (ix+BLOCK_Y),l
    ld (ix+BLOCK_Y+1),h
    ld (ix+BLOCK_VY),0
    ld (ix+BLOCK_VY+1),0
    ld (ix+BLOCK_FRACTION),0
    ld (ix+BLOCK_DIRECTION),c
    ld (ix+BLOCK_STATE),b
    ld hl,1
    pop ix
    ret

; A=first, B=last, C=low, D=high. Carry signals overlap.
overlap:
    cp c
    jr nc,overlap_high
    ld a,b
    cp c
    ccf
    ret
overlap_high:
    cp d
    ret

; A = pixel X, HL = absolute Y. Return the visible SMS class.
tile:
    ld c,a
    ld de,(block_scroll)
    or a
    sbc hl,de
    jr c,tile_empty
    ld a,h
    or a
    jr nz,tile_empty
    ld a,l
    cp 192
    jr nc,tile_empty
    add hl,de
    ld a,h
    cp 3
    jr c,tile_offset
    jr nz,tile_empty
    ld a,l
    cp 70h
    jr nc,tile_empty
tile_offset:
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
    ld de,(block_classes)
    add hl,de
    ld a,(hl)
    and 0e0h
    cp 0e0h
    jr z,tile_animated
    or a
    ret
tile_animated:
    ld a,(_pl_bg_anim_frame)
    or a
    jr nz,tile_empty
    ld a,0e0h
    or a
    ret
tile_empty:
    xor a
    ret

_pl_blocks_service:
    push ix
    push iy
    ld iy,6
    add iy,sp
    ld l,(iy+8)
    ld h,(iy+9)
    ld (block_context),hl
    push hl
    ld de,34
    add hl,de
    ld e,(hl)
    inc hl
    ld d,(hl)
    ex de,hl
    inc hl
    ld a,(hl)
    pop hl
    or a
    jp nz,service_done
    ld a,(_pl_preview_round_lost)
    ld b,a
    ld a,(_pl_preview_round_won)
    or b
    jp nz,service_done
    ld de,28
    add hl,de
    ld e,(hl)
    inc hl
    ld d,(hl)
    ld (block_classes),de
    ld e,(iy+0)
    ld d,(iy+1)
    ld (block_scroll),de
    ld a,(_pl_preview_egg_world_y)
    sub e
    ld (egg_screen_y),a
    call check_push
    ld ix,_pl_moving_blocks
    ld a,BLOCK_COUNT
block_service_loop:
    push af
    ld a,(ix+BLOCK_Y)
    sub (iy+0)
    ld (block_screen_y),a
    ld a,(ix+BLOCK_STATE)
    cp 21h
    jr z,slide_start
    cp 22h
    jr z,slide_move
    cp 23h
    jp z,fall_start
    cp 24h
    jp z,fall_shake
    cp 25h
    jp z,fall_move
    jp block_service_next
slide_start:
    ld (ix+BLOCK_STATE),22h
    ld (ix+BLOCK_TIMER),16
    call check_above
    ; SMS $1898 queues the source clear for $08E5 in this same tick.
    ; Clear before the next player probe can start a second slide.
    call clear_original
slide_move:
    ld a,(ix+BLOCK_X)
    add a,(ix+BLOCK_DIRECTION)
    ld (ix+BLOCK_X),a
    ld a,(_pl_preview_egg_x)
    ld (contact_x),a
    ld a,(egg_screen_y)
    ld (contact_y),a
    ld a,9
    ld (block_half),a
    call box_contact
    jr nc,slide_bears
    ld h,(ix+BLOCK_DIRECTION)
    ld l,0
    ld (_pl_egg_vx_fp),hl
slide_bears:
    call move_gangows
    dec (ix+BLOCK_TIMER)
    jp nz,block_service_next
    call tile_at_block
    jr z,slide_fall
    ld d,(ix+BLOCK_CELL_Y)
    jp land_block
slide_fall:
    ld hl,0
    ld de,(_pl_player_vx_fp)
    or a
    sbc hl,de
    ld (_pl_player_vx_fp),hl
    ld (ix+BLOCK_STATE),25h
    jp block_service_next
fall_start:
    ld (ix+BLOCK_STATE),24h
    ld (ix+BLOCK_TIMER),64
    ld a,2
    call pl_psg_button2
    jp block_service_next
fall_shake:
    ld a,(ix+BLOCK_TIMER)
    cp 64
    jr nz,shake_tick
    ld e,(ix+BLOCK_CELL_X)
    ld d,(ix+BLOCK_CELL_Y)
    ld b,60h
    xor a
    call draw_art
shake_tick:
    ld a,(ix+BLOCK_CELL_X)
    add a,a
    add a,a
    add a,a
    add a,8
    ld (ix+BLOCK_X),a
    dec (ix+BLOCK_TIMER)
    jr nz,shake_offset
    call clear_original
    ld (ix+BLOCK_STATE),25h
    call check_above
    jp block_service_next
shake_offset:
    ; SMS 19DAh offsets the original block center by 0, +1, 0, -1.
    ld a,(ix+BLOCK_TIMER)
    and 6
    cp 2
    jr z,shake_right
    cp 6
    jp nz,block_service_next
    dec (ix+BLOCK_X)
    jp block_service_next
shake_right:
    inc (ix+BLOCK_X)
    jp block_service_next
fall_move:
    ld l,(ix+BLOCK_VY)
    ld h,(ix+BLOCK_VY+1)
    ld e,(ix+BLOCK_FRACTION)
    ld d,0
    add hl,de
    ld (ix+BLOCK_FRACTION),l
    ld e,h
    ld l,(ix+BLOCK_Y)
    ld h,(ix+BLOCK_Y+1)
    add hl,de
    ld (ix+BLOCK_Y),l
    ld (ix+BLOCK_Y+1),h
    ld a,l
    sub (iy+0)
    ld (block_screen_y),a
    ld l,(ix+BLOCK_VY)
    ld h,(ix+BLOCK_VY+1)
    ld de,40h
    add hl,de
    ld a,h
    cp 7
    jr c,save_fall_speed
    ld l,0
save_fall_speed:
    ld (ix+BLOCK_VY),l
    ld (ix+BLOCK_VY+1),h
    ld a,(block_screen_y)
    cp 208
    jr nc,release_block
    call tile_at_block
    jr z,fall_collision
    ld l,(ix+BLOCK_Y)
    ld h,(ix+BLOCK_Y+1)
    ld a,l
    and 0f0h
    ld l,a
    ld de,16
    or a
    sbc hl,de
    srl h
    rr l
    srl h
    rr l
    srl h
    rr l
    ld d,l
land_block:
    ld a,(ix+BLOCK_X)
    sub 8
    rrca
    rrca
    rrca
    and 31
    ld e,a
    ld b,40h
    ld a,5
    call draw_art
release_block:
    ld (ix+BLOCK_STATE),0
    jr block_service_next
fall_collision:
    call block_half_width
    ld (block_half),a
    ld a,(_pl_preview_egg_x)
    ld (contact_x),a
    ld a,(egg_screen_y)
    ld (contact_y),a
    call contact_point_y
    jr nc,fall_player
    call contact_horizontal
    jr nc,fall_player
    ld a,1
    call pl_egg_lose
    jr block_service_next
fall_player:
    ld a,(iy+4)
    ld (contact_x),a
    ld a,(iy+2)
    sub (iy+0)
    ld (contact_y),a
    call contact_point_y
    jr nc,block_service_next
    call contact_horizontal
    jr nc,block_service_next
    ld l,(ix+BLOCK_VY)
    ld h,(ix+BLOCK_VY+1)
    ld (_pl_player_vy_fp),hl
    call _pl_level_player_begin_block_hit
block_service_next:
    ld de,BLOCK_SIZE
    add ix,de
    pop af
    dec a
    jp nz,block_service_loop
service_done:
    pop iy
    pop ix
    ret

tile_at_block:
    ld a,(ix+BLOCK_X)
    ld l,(ix+BLOCK_Y)
    ld h,(ix+BLOCK_Y+1)
    jp tile
clear_original:
    ld e,(ix+BLOCK_CELL_X)
    ld d,(ix+BLOCK_CELL_Y)
    ld b,0
    ld a,82
    jp draw_art

box_contact:
    ld a,(contact_y)
    ld d,a
    sub 14
    ld c,a
    ld a,(block_screen_y)
    ld b,a
    sub 16
    call overlap
    ret nc
    jr contact_horizontal
contact_point_y:
    ld a,(contact_y)
    ld d,a
    sub 14
    ld c,a
    ld a,(block_screen_y)
    ld b,a
    jp overlap
; SlideBlock_Move changes only the state/velocities on entering 25h.
; A falling slider retains its original +/-9 box; a normal fall uses +/-8.
block_half_width:
    ld a,(ix+BLOCK_STATE)
    cp 22h
    ld a,9
    ret z
    ld a,(ix+BLOCK_STATE)
    cp 25h
    ld a,8
    ret nz
    ld a,(ix+BLOCK_DIRECTION)
    or a
    ld a,8
    ret z
    inc a
    ret

contact_horizontal:
    ld a,(contact_x)
    sub 7
    ld c,a
    add a,14
    ld d,a
    ld a,(block_half)
    ld e,a
    ld a,(ix+BLOCK_X)
    add a,e
    ld b,a
    ld a,(ix+BLOCK_X)
    sub e
    jp overlap

move_gangows:
    push iy
    ld iy,_pl_level_gangow
    ld a,5
push_gangow:
    push af
    ld a,(iy+16)
    or a
    jr z,next_push_gangow
    ld a,(iy+14)
    sub 13
    ld c,a
    add a,11
    ld d,a
    ld a,(block_screen_y)
    ld b,a
    sub 16
    call overlap
    jr nc,next_push_gangow
    ld a,(iy+13)
    sub 8
    ld c,a
    add a,16
    ld d,a
    ld a,(ix+BLOCK_X)
    add a,9
    ld b,a
    sub 18
    call overlap
    jr nc,next_push_gangow
    ld a,(iy+13)
    add a,(ix+BLOCK_DIRECTION)
    ld (iy+13),a
    ld (iy+2),0
    ld (iy+3),0
next_push_gangow:
    ld de,GANGOW_SIZE
    add iy,de
    pop af
    dec a
    jr nz,push_gangow
    pop iy
    ret

check_above:
    ld a,(ix+BLOCK_CELL_Y)
    ld l,a
    ld h,0
    add hl,hl
    add hl,hl
    add hl,hl
    ld de,16
    or a
    sbc hl,de
    ld (probe_y),hl
    ld a,(ix+BLOCK_CELL_X)
    add a,a
    add a,a
    add a,a
    ld (probe_x),a
    call tile
    cp 40h
    ret nz
    ld hl,(probe_y)
    ld a,(probe_x)
    add a,16
    call tile
    jr z,drop_above
    ld hl,(probe_y)
    ld a,(probe_x)
    sub 16
    call tile
    ret nz
drop_above:
    ld e,(ix+BLOCK_CELL_X)
    ld a,(ix+BLOCK_CELL_Y)
    sub 2
    ld d,a
    ld bc,2300h
    jp begin_block

; SMS 0D5Ch: the runner's signed VX selects the destination.
; Return L=1 only if the block has a free destination and a free slot.
_pl_blocks_try_ground_push:
    ld hl,_level_classes
    ld (block_classes),hl
    ld hl,(_pl_player_scroll_px)
    ld (block_scroll),hl
    ld a,(_pl_preview_egg_world_y)
    sub l
    ld (egg_screen_y),a
    ld hl,(pl_air_wall_y)
    ld (probe_y),hl
    ld a,(pl_air_wall_x)
    ld (probe_x),a
    ld a,(_pl_player_vx_fp+1)
    add a,a
    ld a,1
    jr nc,ground_slide_direction
    dec a
    dec a
ground_slide_direction:
    ld (push_direction),a
    jr try_slide

; SMS 112Bh uses ProbeA captured before Object_Gravity. No air probe
; means this tick ran another player state and leaves C2A5 unchanged.
check_push:
    ld a,(pl_air_wall_probe)
    or a
    ret z
    cp 40h
    jr nz,reset_push
    ld a,(_input_last)
    cp 2
    jr c,reset_push
    cp 5
    jr z,reset_push
    cp 9
    jr nc,reset_push
    ld hl,(pl_air_wall_y)
    ld de,(block_scroll)
    or a
    sbc hl,de
    jr c,reset_push
    ld a,h
    or a
    jr nz,reset_push
    ld a,l
    cp 192
    jr nc,reset_push
    add hl,de
    ld (probe_y),hl
    ld a,(pl_air_wall_x)
    ld (probe_x),a
    ld a,(_player_facing_right)
    or a
    ld a,1
    jr nz,save_push_direction
    dec a
    dec a
save_push_direction:
    ld (push_direction),a
    jr push_timer

reset_push:
    xor a
    ld (push_counter),a
    ret
push_timer:
    ld a,(push_counter)
    cp 16
    ret nc
    inc a
    ld (push_counter),a
    cp 16
    ret c
    call try_slide
    ret nc
    jr reset_push

; Align the 2x2 cell and share SMS occupancy tests between walk and air.
try_slide:
    ld hl,(probe_y)
    ld a,l
    and 0f0h
    ld l,a
    ld (probe_y),hl
    ld a,(probe_x)
    and 0f0h
    ld (probe_x),a
    ld b,a
    ld a,(push_direction)
    add a,a
    add a,a
    add a,a
    add a,a
    ld (push_spacing),a
    add a,b
    call tile
    jr nz,slide_adjacent_blocked
    ld a,(_pl_preview_egg_x)
    sub 7
    ld c,a
    add a,14
    ld d,a
    ld a,(push_spacing)
    ld e,a
    ld a,(probe_x)
    add a,e
    ld b,a
    add a,16
    ld b,a
    sub 16
    call overlap
    jr nc,start_slide
    ld a,(egg_screen_y)
    ld d,a
    sub 14
    ld c,a
    ld a,(block_scroll)
    ld e,a
    ld a,(probe_y)
    sub e
    add a,16
    ld b,a
    sub 16
    call overlap
    jr nc,start_slide
    ld a,(push_spacing)
    add a,a
    ld e,a
    ld a,(probe_x)
    add a,e
    ld hl,(probe_y)
    call tile
    jr nz,slide_no_slot
start_slide:
    ld a,(probe_x)
    rrca
    rrca
    rrca
    and 31
    ld e,a
    ld hl,(probe_y)
    srl h
    rr l
    srl h
    rr l
    srl h
    rr l
    ld d,l
    ld a,(push_direction)
    ld c,a
    ld b,21h
    call begin_block
    or a
    ret
slide_adjacent_blocked:
    ld hl,0
    scf
    ret
slide_no_slot:
    ld hl,0
    or a
    ret

; A=first art ID, B=class, D=y, E=x.
draw_art:
    ld hl,block_art
    ld (hl),a
    or a
    jr z,art_second
    inc a
art_second:
    inc hl
    ld (hl),a
    or a
    jr z,art_third
    inc a
art_third:
    inc hl
    ld (hl),a
    or a
    jr z,art_fourth
    inc a
art_fourth:
    inc hl
    ld (hl),a
    ld hl,(block_context)
    push de
    ld de,28
    add hl,de
    pop de
    push hl
    ld l,e
    ld h,0
    push hl
    ld l,d
    push hl
    ld hl,(block_context)
    ld de,34
    add hl,de
    ld e,(hl)
    inc hl
    ld d,(hl)
    ld a,(de)
    ld l,a
    ld h,0
    push hl
    ld l,b
    push hl
    ld hl,block_art
    push hl
    call banked_call
    defw _pl_terrain_world_set2x2,4
    pop hl
    pop hl
    pop hl
    pop hl
    pop hl
    pop hl
    ret

_pl_blocks_touch_gangow:
    push ix
    push iy
    ld iy,6
    add iy,sp
    ld l,(iy+2)
    ld h,(iy+3)
    push hl
    pop iy
    ld hl,6
    add hl,sp
    ld a,(hl)
    ld (support_scroll),a
    ld ix,_pl_moving_blocks
    ld a,BLOCK_COUNT
touch_block:
    push af
    ld a,(ix+BLOCK_STATE)
    cp 22h
    jr c,next_touch_block
    cp 23h
    jr z,next_touch_block
    ld a,(support_scroll)
    ld d,a
    ld a,(ix+BLOCK_Y)
    sub d
    ld d,a
    sub 16
    ld c,a
    ld a,(iy+14)
    sub 2
    ld b,a
    sub 11
    call overlap
    jr nc,next_touch_block
    call block_half_width
    ld e,a
    ld a,(ix+BLOCK_X)
    sub e
    ld c,a
    add a,e
    add a,e
    ld d,a
    ld a,(iy+13)
    add a,8
    ld b,a
    sub 16
    call overlap
    jr c,touch_found
next_touch_block:
    ld de,BLOCK_SIZE
    add ix,de
    pop af
    dec a
    jr nz,touch_block
    ld hl,0
    jr touch_return
touch_found:
    pop af
    ld a,(support_scroll)
    ld b,a
    ld a,(ix+BLOCK_Y)
    sub b
    ld hl,1
    cp (iy+14)
    jr nz,touch_return
    ; Same-height contact aborts this Gangow's update (SMS 29D4h).
    inc l
touch_return:
    pop iy
    pop ix
    ret

_pl_blocks_egg_support:
    push ix
    push iy
    ld iy,6
    add iy,sp
    ld a,(iy+0)
    ld (support_scroll),a
    ld a,(iy+2)
    sub (iy+0)
    ld (contact_y),a
    ld a,(iy+4)
    ld (contact_x),a
    ld l,(iy+6)
    ld h,(iy+7)
    push hl
    pop iy
    ld ix,_pl_moving_blocks
    ld a,BLOCK_COUNT
support_slot:
    push af
    ld (iy+0),0
    ld (iy+1),1
    ld (iy+2),0
    ld a,(ix+BLOCK_STATE)
    or a
    jr z,support_next
    ld (iy+0),1
    ld a,(support_scroll)
    ld d,a
    ld a,(ix+BLOCK_Y)
    sub d
    ld d,a
    sub 16
    ld c,a
    ld a,(contact_y)
    ld b,a
    call overlap
    jr nc,support_next
    call block_half_width
    ld e,a
    ld a,(ix+BLOCK_X)
    sub e
    ld c,a
    add a,e
    add a,e
    ld d,a
    ld a,(contact_x)
    add a,7
    ld b,a
    sub 14
    call overlap
    jr nc,support_next
    ld (iy+2),1
support_next:
    ld de,3
    add iy,de
    ld de,BLOCK_SIZE
    add ix,de
    pop af
    dec a
    jr nz,support_slot
    pop iy
    pop ix
    ret

SECTION bss_compiler
_pl_moving_blocks: defs BLOCK_COUNT*BLOCK_SIZE
push_counter: defs 1
block_context: defs 2
block_classes: defs 2
block_scroll: defs 2
egg_screen_y: defs 1
block_screen_y: defs 1
contact_x: defs 1
contact_y: defs 1
block_half: defs 1
probe_x: defs 1
probe_y: defs 2
push_direction: defs 1
push_spacing: defs 1
block_art: defs 4
support_scroll: defs 1
