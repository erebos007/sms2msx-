; SMS Cameel / brick (states 34h and 35h). Object order is bird,
; projectile, then the 29E7h spawn service.
SECTION CODE_6
PUBLIC _pl_level_cameel_reset, _pl_level_cameel_service
PUBLIC _pl_cameel_actors_reset, _pl_cameel_actors_scroll, _pl_cameel_actors_tick
EXTERN pl_egg_lose
EXTERN _penguin, _pl_preview_egg_x, _pl_preview_egg_world_y
EXTERN _pl_preview_round_lost, _pl_preview_round_won, _pl_egg_vx_fp

defc BIRD_X = 3
defc BIRD_Y = 5
defc BIRD_ACTIVE = 7
defc BRICK_X = 8
defc BRICK_Y = 10
defc BRICK_ACTIVE = 12
defc ANIMATION_FRAME = 13
defc ANIMATION_CLOCK = 14
defc TARGET_X = 15
defc RELEASED = 16
defc EGG_PHASE = 17

_pl_level_cameel_reset:
    ld hl,0
    ld (previous_scroll),hl
    ld hl,_pl_level_cameel
    jr reset_actors
_pl_cameel_actors_reset:
    ld hl,2
    add hl,sp
    ld e,(hl)
    inc hl
    ld d,(hl)
    ex de,hl
reset_actors:
    ld (hl),0
    inc hl
    ld (hl),8
    inc hl
    ld b,16
    xor a
reset_actor_byte:
    ld (hl),a
    inc hl
    djnz reset_actor_byte
    ret

_pl_cameel_actors_scroll:
    push ix
    ld hl,4
    add hl,sp
    ld d,(hl)
    ld e,0
    inc hl
    inc hl
    ld a,(hl)
    inc hl
    ld h,(hl)
    ld l,a
    push hl
    pop ix
    call shift_actors
    pop ix
    ret
shift_actors:
    ld a,(ix+BIRD_ACTIVE)
    or a
    jr z,shift_brick
    ld l,(ix+BIRD_Y)
    ld h,(ix+BIRD_Y+1)
    sbc hl,de
    jr c,shift_hide_bird
    ld (ix+BIRD_Y),l
    ld (ix+BIRD_Y+1),h
    jr shift_brick
shift_hide_bird:
    ld (ix+BIRD_ACTIVE),0
shift_brick:
    ld a,(ix+BRICK_ACTIVE)
    or a
    ret z
    ld l,(ix+BRICK_Y)
    ld h,(ix+BRICK_Y+1)
    sbc hl,de
    jr c,shift_hide_brick
    ld (ix+BRICK_Y),l
    ld (ix+BRICK_Y+1),h
    ret
shift_hide_brick:
    ld (ix+BRICK_ACTIVE),0
    ret

_pl_level_cameel_service:
    push ix
    push iy
    ld iy,6
    add iy,sp
    ld l,(iy+2)
    ld h,(iy+3)
    ld de,(previous_scroll)
    ld (previous_scroll),hl
    or a
    sbc hl,de
    ld a,l
    or a
    ld ix,_pl_level_cameel
    jr z,check_active
    ld d,a
    ld e,0
    call shift_actors
check_active:
    ld a,(iy+0)
    or a
    jr z,service_done
    ld a,(_pl_preview_round_lost)
    ld hl,_pl_preview_round_won
    or (hl)
    jr nz,service_done
    ld a,(_penguin+1)
    add a,8
    ld (player_hitbox),a
    ld a,(_penguin+5)
    add a,16
    sub (iy+2)
    ld (player_hitbox+1),a
    ld a,(_pl_preview_egg_x)
    ld (egg_hitbox),a
    ld a,(_pl_preview_egg_world_y)
    sub (iy+2)
    ld (egg_hitbox+1),a
    ld hl,(_pl_egg_vx_fp)
    ld de,egg_hitbox
    ld bc,player_hitbox
    call tick_actors
    ld a,l
    or a
    jr z,service_done
    call pl_egg_lose
service_done:
    pop iy
    pop ix
    ret

_pl_cameel_actors_tick:
    push ix
    push iy
    ld iy,6
    add iy,sp
    ld l,(iy+6)
    ld h,(iy+7)
    push hl
    pop ix
    ld l,(iy+0)
    ld h,(iy+1)
    ld e,(iy+2)
    ld d,(iy+3)
    ld c,(iy+4)
    ld b,(iy+5)
    call tick_actors
    pop iy
    pop ix
    ret

; IX = actor pool, HL = egg Vx, DE = egg box, BC = player box.
tick_actors:
    push hl
    push de
    push bc
    call update_bird
    pop iy
    call brick_player
    pop iy
    call brick_egg
    pop hl
    push af                   ; carry = egg hit
    ld a,h
    or l
    or (ix+BIRD_ACTIVE)
    jr nz,timer_reset
    ld a,(ix+2)
    or a
    jr nz,tick_done
    ld l,(ix+0)
    ld h,(ix+1)
    ld a,h
    or l
    jr z,spawn
    dec hl
    ld (ix+0),l
    ld (ix+1),h
    ld a,h
    or l
    jr nz,tick_done
spawn:
    ld (ix+2),1
    ld (ix+BIRD_X),0
    ld (ix+BIRD_X+1),0f8h
    ld (ix+BIRD_Y),0
    ld (ix+BIRD_Y+1),10h
    ld (ix+BIRD_ACTIVE),1
    ld (ix+BRICK_X),0
    ld (ix+BRICK_X+1),0f8h
    ld (ix+BRICK_Y),0
    ld (ix+BRICK_Y+1),18h
    ld (ix+BRICK_ACTIVE),1
    ld (ix+ANIMATION_FRAME),0
    ld (ix+ANIMATION_CLOCK),0
    ld (ix+RELEASED),0
    ld (ix+EGG_PHASE),0
    ld a,(iy+0)
    ld (ix+TARGET_X),a
    jr tick_done
timer_reset:
    ld (ix+0),0
    ld (ix+1),8
    ld (ix+2),0
tick_done:
    pop af
    ld hl,0
    rl l
    ret

update_bird:
    ld a,(ix+BIRD_ACTIVE)
    or a
    ret z
    ld a,(ix+BIRD_X+1)
    cp 8
    jr c,hide_bird
    ld a,(ix+BIRD_Y+1)
    cp 0c0h
    jr nc,hide_bird
    inc (ix+ANIMATION_CLOCK)
    ld a,(ix+ANIMATION_CLOCK)
    cp 12
    jr nz,bird_move
    ld (ix+ANIMATION_CLOCK),0
    ld a,(ix+ANIMATION_FRAME)
    inc a
    and 3
    ld (ix+ANIMATION_FRAME),a
bird_move:
    ld l,(ix+BIRD_X)
    ld h,(ix+BIRD_X+1)
    ld de,-160
    add hl,de
    ld (ix+BIRD_X),l
    ld (ix+BIRD_X+1),h
    ld a,(ix+RELEASED)
    or a
    ret nz
    ld a,h
    add a,4
    ld b,a
    ld a,(ix+TARGET_X)
    sub 4
    ld c,a
    add a,8
    ld d,a
    ld a,h
    call overlap
    ret nc
    ld (ix+RELEASED),1
    ret
hide_bird:
    ld (ix+BIRD_ACTIVE),0
    ret

brick_player:
    ld a,(ix+BRICK_ACTIVE)
    or a
    ret z
    call hit_brick
    jr c,hide_brick
    ld a,(ix+BRICK_X+1)
    cp 8
    jr c,hide_brick
    ld a,(ix+BRICK_Y+1)
    cp 0c0h
    ret c
hide_brick:
    ld (ix+BRICK_ACTIVE),0
    ret

brick_egg:
    ld a,(ix+BRICK_ACTIVE)
    or a
    ret z
    ld a,(ix+RELEASED)
    or a
    jr nz,brick_fall
    ld l,(ix+BRICK_X)
    ld h,(ix+BRICK_X+1)
    ld de,-160
    add hl,de
    ld (ix+BRICK_X),l
    ld (ix+BRICK_X+1),h
    or a
    ret
brick_fall:
    ld l,(ix+BRICK_Y)
    ld h,(ix+BRICK_Y+1)
    ld de,64
    add hl,de
    ld a,(iy+1)
    cp h
    jr nc,save_brick_y
    add hl,de
save_brick_y:
    ld (ix+BRICK_Y),l
    ld (ix+BRICK_Y+1),h
    ld a,(ix+EGG_PHASE)
    cpl
    ld (ix+EGG_PHASE),a
    or a
    ret nz
hit_brick:
    ld a,(iy+1)
    add a,(iy+3)
    ld c,a
    add a,(iy+5)
    ld d,a
    ld b,(ix+BRICK_Y+1)
    ld a,b
    sub 4
    call overlap
    ret nc
    ld a,(iy+0)
    add a,(iy+2)
    ld c,a
    add a,(iy+4)
    ld d,a
    ld a,(ix+BRICK_X+1)
    add a,2
    ld b,a
    sub 4
overlap:
    ; 0C88h: A/B = projectile start/end, C/D = target start/end.
    cp c
    jr nc,overlap_far
    ld a,b
    cp c
    ccf
    ret
overlap_far:
    cp d
    ret

; Offset/size constants are shared by the two source collision witnesses.
SECTION data_compiler
player_hitbox: defb 0,0,249,242,14,14
egg_hitbox: defb 0,0,249,242,14,14

SECTION bss_compiler
PUBLIC _pl_level_cameel
_pl_level_cameel: defs 18
previous_scroll: defw 0
