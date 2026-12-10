; Penguin_PushEgg and Egg_Roll. All horizontal velocities are signed 8.8.
SECTION CODE_6
PUBLIC _pl_grounded_egg_push, _pl_airborne_egg_push, _pl_reset_egg_contact, _pl_egg_roll_x
EXTERN _penguin, _pl_player_vy_fp, _pl_player_vx_fp, _pl_player_on_egg
EXTERN _pl_preview_egg_x, _pl_preview_egg_world_y, _pl_preview_egg_state
EXTERN _pl_player_terrain_solid, pl_side_contact_impulse, _pl_player_scroll_px

; B = held left, C = held right. Called before Object_MoveX integration.
_pl_grounded_egg_push:
    ld a,(_penguin+10)
    or a
    ret z
    ld a,(_pl_player_vy_fp+1)
    bit 7,a
    ret nz
    call egg_side_contact
    ret nc
    ld a,(_pl_preview_egg_state)
    cp 13h
    jp z,push_bounce
    ld a,(_pl_preview_egg_x)
    ld hl,(_pl_preview_egg_world_y)
    ld de,(_pl_player_vx_fp)
    call egg_side_probe
    jp nz,push_blocked
    ld hl,(_pl_player_vx_fp)
    ld a,h
    or l
    jp z,push_align
    ld (_pl_egg_vx_fp),hl
    ret

; SMS 110Bh counts 16 consecutive side contacts. The following tick
; transfers the latched +/-01C0h impulse, and further contact keeps it live.
_pl_airborne_egg_push:
    call egg_side_contact
    ld hl,air_egg_ticks
    jr nc,reset_air_egg_ticks
    ld a,(hl)
    cp 16
    jr z,transfer_air_impulse
    inc (hl)
    ret
transfer_air_impulse:
    ld hl,(pl_side_contact_impulse)
    ld (_pl_egg_vx_fp),hl
    ret
reset_air_egg_ticks:
    ld (hl),0
    ret

_pl_reset_egg_contact:
    xor a
    ld (air_egg_ticks),a
    ld hl,0
    ld (pl_side_contact_impulse),hl
    ret

; SMS Collide_PenguinPush. Carry indicates contact.
egg_side_contact:
    ld a,(_pl_preview_egg_state)
    sub 12h
    cp 2
    ret nc

    ; Source interval rule accepts foot == egg top on one side,
    ; and requires player top < egg foot on the other.
    ld hl,(_penguin+5)
    ld de,30
    add hl,de
    ld de,(_pl_preview_egg_world_y)
    or a
    sbc hl,de
    ld a,h
    or a
    ret nz
    ld a,l
    cp 28
    ret nc

    ld hl,(_pl_player_vx_fp)
    ld a,h
    or l
    jr nz,push_velocity_dir
    ld a,b
    or a
    jr nz,push_left
    ld a,c
    or a
    jr nz,push_right
    ; No direction uses the entire box, both sides at +/- 7.
    ld de,22
    ld b,28
    jr push_test
push_velocity_dir:
    bit 7,h
    jr z,push_right
push_left:
    ld de,0fe40h
    ld (pl_side_contact_impulse),de
    ld de,7
    jr push_point
push_right:
    ld de,01c0h
    ld (pl_side_contact_impulse),de
    ld de,23
push_point:
    ld b,14
push_test:
    ld hl,(_penguin+1)
    add hl,de
    ld a,(_pl_preview_egg_x)
    ld e,a
    ld d,0
    or a
    sbc hl,de
    ld a,h
    or a
    ret nz
    ld a,l
    cp b
    ret

push_bounce:
    ld de,(_pl_player_vx_fp)
    ld hl,0
    or a
    sbc hl,de
    ld (_pl_player_vx_fp),hl
    ld a,h
    or l
    ret nz
    jr push_align
push_blocked:
    call stop_horizontal

; Penguin_AlignEgg (143Eh) nudges X away from the egg by one pixel.
; The distance check is asymmetric and does not change the fraction.
push_align:
    ld a,(_penguin+1)
    add a,8
    ld b,a
    ld a,(_pl_preview_egg_x)
    sub b
    ld de,-1
    jr nc,push_align_range
    neg
    inc a
    ld de,1
push_align_range:
    cp 15
    ret nc
    ld hl,(_penguin+1)
    add hl,de
    ld (_penguin+1),hl
    ret

_pl_egg_roll_x:
    push ix
    ld ix,4
    add ix,sp
    ld de,(_pl_egg_vx_fp)
    ld a,(_pl_preview_egg_state)
    cp 14h
    jr z,carried_wall_probe
    ld a,d
    or e
    jr z,egg_roll_angle
    ld l,(ix+4)
    ld h,(ix+5)
    inc hl
    ld a,(hl)
    ld l,(ix+0)
    ld h,(ix+1)
    call egg_side_probe
    jp nz,egg_bounce
    jr roll_player_contact

; Egg_Carried probes only the foot, reverses on a wall and keeps moving.
carried_wall_probe:
    ld l,(ix+4)
    ld h,(ix+5)
    inc hl
    ld a,(hl)
    bit 7,d
    jr z,carried_wall_right
    sub 18
carried_wall_right:
    add a,9
    call pixel_x_tile
    ld l,(ix+0)
    ld h,(ix+1)
    dec hl
    call visible_terrain
    call nz,negate_egg_speed
roll_player_contact:
    ld l,(ix+4)
    ld h,(ix+5)
    inc hl
    ld a,(hl)
    ld c,(ix+0)
    ld b,(ix+1)
    call push_player_from_egg
    ld de,(_pl_egg_vx_fp)
    ld a,d
    or e
    jr z,egg_roll_angle
    ld l,(ix+2)
    ld h,(ix+3)
    call advance_egg_word
    ld l,(ix+4)
    ld h,(ix+5)
    call advance_egg_word
    ld a,(_pl_player_on_egg)
    or a
    jr nz,egg_roll_save
    ld hl,-16
    bit 7,d
    jr z,egg_brake
    ld hl,16
egg_brake:
    add hl,de
    ex de,hl
egg_roll_angle:
    ld l,(ix+2)
    ld h,(ix+3)
    inc hl
    ld a,(hl)
    add a,2
    and 15
    cp 4
    jr c,egg_roll_save
    ld hl,-32
    cp 10
    jr c,egg_roll_bias
    ld hl,32
egg_roll_bias:
    add hl,de
    ex de,hl
egg_roll_save:
    ld (_pl_egg_vx_fp),de
    pop ix
    ret

egg_bounce:
    call negate_egg_speed
    ld hl,0
    ld a,(_pl_player_on_egg)
    or a
    jr z,egg_bounce_done
    ld de,(_pl_player_vx_fp)
    ld hl,0
    sbc hl,de
    ld (_pl_player_vx_fp),hl
egg_bounce_done:
    pop ix
    ret

negate_egg_speed:
    ld de,(_pl_egg_vx_fp)
    ld hl,0
    or a
    sbc hl,de
    ld (_pl_egg_vx_fp),hl
    ret

advance_egg_word:
    ld a,(hl)
    add a,e
    ld (hl),a
    inc hl
    ld a,(hl)
    adc a,d
    ld (hl),a
    ret

; A = egg pixel X, BC = absolute egg foot Y. Egg_Roll excludes states
; 3 and 5, while Egg_Carried checks side contact in those states too.
push_player_from_egg:
    ld e,a
    ld a,(_pl_preview_egg_state)
    cp 14h
    jr z,push_reverse_height
    ld a,(_pl_player_on_egg)
    or a
    ret nz
    ld a,(_penguin+10)
    or a
    ret z
push_reverse_height:
    push de
    ld hl,(_penguin+5)
    ld de,29
    add hl,de
    or a
    sbc hl,bc
    pop de
    ld a,h
    or a
    ret nz
    ld a,l
    cp 28
    ret nc

    ld a,(_pl_egg_vx_fp+1)
    ld h,a
    ld a,e
    bit 7,h
    jr z,egg_point_right
    sub 16
egg_point_right:
    add a,8
    ld b,a                    ; leading egg point
    ld a,(_penguin+1)
    inc a                     ; player foot anchor - 7
    cp b
    jr z,check_player_right
    ret nc
check_player_right:
    add a,14
    cp b
    ret z
    ret c
    ld a,(_penguin+1)
    bit 7,h
    jr z,player_point_right
    sub 14
player_point_right:
    add a,15
    call pixel_x_tile
    ld hl,(_penguin+5)
    ld de,8
    add hl,de
    call visible_terrain
    jr z,transfer_egg_speed
    ld a,(_pl_preview_egg_state)
    cp 14h
    jp nz,stop_horizontal
    ld hl,0
    ld (_pl_egg_vx_fp),hl
    ret
transfer_egg_speed:
    ld de,(_pl_egg_vx_fp)
    ld bc,0
    bit 7,d
    jr z,add_player_x
    dec bc
add_player_x:
    ld hl,(_penguin)
    add hl,de
    ld (_penguin),hl
    ld hl,(_penguin+2)
    adc hl,bc
    ld (_penguin+2),hl
    ret

stop_horizontal:
    ld hl,0
    ld (_pl_egg_vx_fp),hl
    ld (_pl_player_vx_fp),hl
    xor a
    ld (_penguin+8),a
    ret

; A = egg pixel X, HL = foot Y, DE = direction as signed 8.8.
egg_side_probe:
    bit 7,d
    jr z,egg_side_right
    sub 18
egg_side_right:
    add a,9
    call pixel_x_tile
    dec hl
    push hl
    push bc
    call probe_terrain
    pop bc
    pop hl
    ret nz
    ld de,-12
    add hl,de
    jp probe_terrain

pixel_x_tile:
    rrca
    rrca
    rrca
    and 31
    ld c,a
    ld b,0
    ret

; Tile_AtPoint skips probes outside the source's 192 scanlines.
visible_terrain:
    ld de,(_pl_player_scroll_px)
    or a
    sbc hl,de
    jr c,terrain_not_visible
    ld a,h
    or a
    jr nz,terrain_not_visible
    ld a,l
    cp 192
    jr nc,terrain_not_visible
    add hl,de
    jp probe_terrain
terrain_not_visible:
    xor a
    ret

; BC = tile X, HL = pixel Y. The logical terrain reader ignores context.
probe_terrain:
    srl h
    rr l
    srl h
    rr l
    srl h
    rr l
    push bc
    push hl
    ld hl,0
    push hl
    call _pl_player_terrain_solid
    pop de
    pop de
    pop de
    ld a,l
    or a
    ret

SECTION bss_compiler
PUBLIC _pl_egg_vx_fp
_pl_egg_vx_fp: defw 0
air_egg_ticks: defs 1
