; Playable player movement. X integration follows WalkInput's side
; probe. Y uses the two head probes and the MSX floor/rock support test.
SECTION CODE_6
PUBLIC _pl_actor_init, _pl_actor_step, pl_actor_add_x
EXTERN pl_player_floor_support_regs, pl_player_landing_support_regs, _pl_player_scroll_px
EXTERN pl_psg_request
EXTERN _level_classes, _pl_bg_anim_frame, _pl_level_rock

_pl_actor_init:
    push ix
    ld ix,4
    add ix,sp
    ld e,(ix+4)
    ld d,(ix+5)
    ex de,hl
    xor a
    ld (hl),a
    inc hl
    ld a,(ix+2)
    ld (hl),a
    inc hl
    ld a,(ix+3)
    ld (hl),a
    inc hl
    xor a
    ld (hl),a
    inc hl
    ld (hl),a
    inc hl
    ld a,(ix+0)
    ld (hl),a
    inc hl
    ld a,(ix+1)
    ld (hl),a
    inc hl
    xor a
    ld (hl),a
    inc hl
    ld (hl),a
    inc hl
    ld (hl),a
    inc hl
    ld (hl),a
    pop ix
    ret

; Stack locals indexed by IY: integer X/Y, remaining steps, original
; vertical direction and prior grounded flag. Fractions stay in the actor.
_pl_actor_step:
    push ix
    push iy
    ld hl,10
    add hl,sp
    ld e,(hl)
    inc hl
    ld d,(hl)
    push de
    pop ix
    ld iy,-8
    add iy,sp
    ld sp,iy
    ld l,(ix+1)
    ld h,(ix+2)
    ld a,(ix+8)
    call pl_actor_add_x
    ld (iy+0),l
    ld (iy+1),h
    ld a,(ix+5)
    ld (iy+2),a
    ld a,(ix+6)
    ld (iy+3),a
    ld a,(ix+10)
    ld (iy+6),a
    ld (ix+10),0
    ld a,(ix+9)
    ld (iy+5),a
    or a
    jr z,actor_floor
    jp p,actor_steps
    neg
actor_steps:
    ld (iy+4),a
actor_next:
    bit 7,(iy+5)
    jr nz,actor_up
    call actor_floor_support
    or a
    jr nz,actor_land
    ; Static support cannot change before the next 8-pixel row.
    ld a,(_pl_level_rock+3)
    or a
    ld a,1
    jr nz,actor_down_count
    ld a,(iy+2)
    and 7
    neg
    add a,8
actor_down_count:
    call actor_limit_steps
    ld l,(iy+2)
    ld h,(iy+3)
    add hl,de
    jr actor_save_y
actor_head_hit:
    ld a,88h
    call pl_psg_request
    jr actor_stop_y
actor_up:
    ld l,(iy+2)
    ld h,(iy+3)
    dec hl
    bit 7,h
    jr nz,actor_stop_y
    push hl
    ld de,3
    call actor_head_probe
    pop hl
    jr nz,actor_head_hit
    push hl
    ld de,13
    call actor_head_probe
    pop hl
    jr nz,actor_head_hit
    ; The two head probes use the same class row until crossing its top.
    ld a,l
    and 7
    inc a
    call actor_limit_steps
    dec de
    or a
    sbc hl,de
actor_save_y:
    bit 7,(iy+5)
    call z,actor_wrap_fall_y
    ld (iy+2),l
    ld (iy+3),h
    ld a,(iy+4)
    or a
    jr nz,actor_next
    bit 7,(iy+5)
    jr nz,actor_finish
actor_floor:
    call actor_floor_support
    or a
    jr z,actor_finish
actor_land:
    ld (ix+10),1
actor_stop_y:
    ld (ix+9),0
actor_finish:
    ld a,(ix+10)
    or a
    jr z,actor_store
    ld a,(iy+6)
    or a
    jr nz,actor_store
    ; 11E9h: align the foot in screen space on the landing edge.
    ld l,(iy+2)
    ld h,(iy+3)
    ld de,16
    add hl,de
    ld de,(_pl_player_scroll_px)
    or a
    sbc hl,de
    jr c,actor_store
    ld a,l
    and 0f0h
    ld l,a
    add hl,de
    ld de,-16
    add hl,de
    ld (iy+2),l
    ld (iy+3),h
actor_store:
    ld a,(iy+0)
    ld (ix+1),a
    ld a,(iy+1)
    ld (ix+2),a
    add a,a
    sbc a,a
    ld (ix+3),a
    ld a,(iy+2)
    ld (ix+5),a
    ld a,(iy+3)
    ld (ix+6),a
    add a,a
    sbc a,a
    ld (ix+7),a
    ld hl,8
    add hl,sp
    ld sp,hl
    pop iy
    pop ix
    ret

; SMS Object_Gravity has an 8-bit screen Y. Keep the fractional
; position and horizontal velocity while wrapping the falling player.
actor_wrap_fall_y:
    ld de,(_pl_player_scroll_px)
    or a
    sbc hl,de
    jr c,actor_wrap_restore
    ld h,0
actor_wrap_restore:
    add hl,de
    ret

; Clamp A to the outstanding pixel steps. Return count in DE.
actor_limit_steps:
    cp (iy+4)
    jr c,actor_step_count
    ld a,(iy+4)
actor_step_count:
    ld e,a
    ld d,0
    ld a,(iy+4)
    sub e
    ld (iy+4),a
    ret

; HL = integer X, A = signed integer displacement.
pl_actor_add_x:
    ld e,a
    ld d,0
    bit 7,e
    jr z,actor_add_x
    dec d
actor_add_x:
    add hl,de
    ret

actor_floor_support:
    ld l,(iy+2)
    ld h,(iy+3)
    ld de,(_pl_player_scroll_px)
    or a
    sbc hl,de
    jr c,actor_floor_visible
    ld a,h
    or a
    jr nz,actor_floor_hidden
    ld a,l
    cp 192                       ; Penguin_Air skips floor probes at C0h.
    jr nc,actor_floor_hidden
actor_floor_visible:
    add hl,de
    ld c,(iy+0)
    ld b,(iy+1)
    ld de,16
    add hl,de
    ld a,(iy+6)
    or a
    jp z,pl_player_landing_support_regs
    jp pl_player_floor_support_regs
actor_floor_hidden:
    xor a
    ret

; HL = nonnegative pixel Y. DE = foot sample X offset.
actor_head_probe:
    ld a,h
    cp 3
    jr c,actor_head_y
    jr nz,actor_head_solid
    ld a,l
    cp 70h
    jr nc,actor_head_solid
actor_head_y:
    ld a,l
    and 0f8h
    ld l,a
    add hl,hl
    add hl,hl
    push hl
    ld l,(iy+0)
    ld h,(iy+1)
    add hl,de
    ld a,h
    or a
    pop de
    jr nz,actor_head_solid
    ld a,l
    rrca
    rrca
    rrca
    and 31
    ld l,a
    add hl,de
    ld de,_level_classes
    add hl,de
    ld a,(hl)
    and 0f0h
    cp 0e0h
    jr nz,actor_head_class
    ld a,(_pl_bg_anim_frame)
    or a
    jr z,actor_head_solid
    xor a
    ret
actor_head_class:
    and 0e0h
    ret
actor_head_solid:
    ld a,1
    or a
    ret
