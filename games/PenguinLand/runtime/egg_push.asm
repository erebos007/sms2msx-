; Penguin_PushEgg and Egg_Roll. All horizontal velocities are signed 8.8.
SECTION CODE_6
PUBLIC _pl_grounded_egg_push, _pl_egg_roll_x
EXTERN _penguin, _pl_player_vy_fp, _pl_player_vx_fp, _pl_player_on_egg
EXTERN _pl_preview_egg_x, _pl_preview_egg_world_y, _pl_preview_egg_state
EXTERN _pl_player_terrain_solid

_pl_grounded_egg_push:
    ld hl,(_pl_player_vx_fp)
    ld a,h
    or l
    ret z
    ld a,(_penguin+10)
    or a
    ret z
    ld a,(_pl_player_vy_fp+1)
    bit 7,a
    ret nz
    ld a,(_pl_preview_egg_state)
    cp 12h
    ret nz
    ld hl,(_penguin+5)
    ld de,29                  ; abs(player foot Y - egg foot Y) < 14
    add hl,de
    ld de,(_pl_preview_egg_world_y)
    or a
    sbc hl,de
    ld a,h
    or a
    ret nz
    ld a,l
    cp 27
    ret nc
    ld a,(_pl_player_vx_fp+1)
    add a,a
    ld de,16                  ; player's foot anchor + 8
    jr nc,push_front
    ld e,0                    ; player's foot anchor - 8
push_front:
    ld hl,(_penguin+1)
    add hl,de
    ld de,7
    add hl,de
    ld a,(_pl_preview_egg_x)
    ld e,a
    or a
    sbc hl,de
    ld a,h
    or a
    ret nz
    ld a,l
    cp 14
    ret nc
    ld a,(_pl_preview_egg_x)
    ld hl,(_pl_preview_egg_world_y)
    ld de,(_pl_player_vx_fp)
    call egg_side_probe
    jp nz,stop_horizontal
    ld hl,(_pl_player_vx_fp)
    ld (_pl_egg_vx_fp),hl
    ret

_pl_egg_roll_x:
    push ix
    ld ix,4
    add ix,sp
    ld de,(_pl_egg_vx_fp)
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
    jr nz,egg_bounce
    ld l,(ix+4)
    ld h,(ix+5)
    inc hl
    ld a,(hl)
    ld b,(ix+0)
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
    ld de,(_pl_egg_vx_fp)
    ld hl,0
    or a
    sbc hl,de
    ld (_pl_egg_vx_fp),hl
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

advance_egg_word:
    ld a,(hl)
    add a,e
    ld (hl),a
    inc hl
    ld a,(hl)
    adc a,d
    ld (hl),a
    ret

; A = egg pixel X, B = egg foot Y low byte.
push_player_from_egg:
    ld e,a
    ld a,(_pl_player_on_egg)
    or a
    ret nz
    ld a,(_penguin+10)
    or a
    ret z
    ld a,(_penguin+5)
    add a,16
    ld d,a                    ; player foot
    sub 14
    ld c,a                    ; player top
    ld a,b
    sub 14
    cp c
    jr nc,compare_egg_top
    ld a,b
    cp c
    ret c
    jr check_push_point
compare_egg_top:
    cp d
    ret nc
check_push_point:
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
    ld a,d
    sub 8
    ld l,a
    ld h,0
    call probe_terrain
    call nz,stop_horizontal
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
