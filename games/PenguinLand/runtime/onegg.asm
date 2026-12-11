; SMS 10B4h collision and state 5 (on the rolling egg).
SECTION CODE_6
EXTERN pl_dev_egg_invincible
PUBLIC _pl_onegg_enter, _pl_onegg_step, _pl_onegg_jump_velocity

defc PLAYER_PX = 0
defc PLAYER_PY = 2
defc PLAYER_VX = 4
defc PLAYER_VY = 6
defc PLAYER_STATE = 8
defc PLAYER_STUN = 9
defc PLAYER_GRAVITY = 10
defc PLAYER_YOFF = 11
defc PLAYER_HEIGHT = 12
defc PLAYER_XOFF = 13
defc PLAYER_WIDTH = 14
defc PLAYER_ID = 15
defc EGG_X = 0
defc EGG_Y = 1
defc EGG_YOFF = 2
defc EGG_HEIGHT = 3
defc EGG_XOFF = 4
defc EGG_WIDTH = 5
defc EGG_CONTACT = 6
defc EGG_CONTACT_ID = 7

_pl_onegg_enter:
    push ix
    push iy
    ld ix,6
    add ix,sp
    call save_probe
    ld l,(ix+4)
    ld h,(ix+5)
    push hl
    ld l,(ix+6)
    ld h,(ix+7)
    ld e,(ix+8)
    ld d,(ix+9)
    call load_actors
    call contact
    jr nc,enter_no_contact
    ld (ix+PLAYER_VY),0
    ld (ix+PLAYER_VY+1),0
    ld a,(iy+EGG_Y)
    sub 8
    jr nc,enter_y
    add a,32
enter_y:
    ld c,a
    ld a,(iy+EGG_X)
    sub 16
    push bc
    call terrain
    pop bc
    and 0e0h
    jr z,enter_push
    ld a,(iy+EGG_X)
    add a,16
    call terrain
    and 0e0h
    jr z,enter_push
    ld a,(pl_dev_egg_invincible)
    or a
    jr z,enter_crushed
enter_push:
    ld a,(iy+EGG_X)
    cp (ix+PLAYER_PX+1)
    ld a,1
    jr c,enter_velocities
    dec a
    dec a
enter_velocities:
    ld (ix+PLAYER_VX),0
    ld (ix+PLAYER_VX+1),a
    neg
    pop hl
    ld (hl),0
    inc hl
    ld (hl),a
    ld (ix+PLAYER_STATE),5
    ld hl,1
    jp onegg_return
enter_crushed:
    pop hl
    ld hl,2
    jp onegg_return
enter_no_contact:
    pop hl
    ld hl,0
    jp onegg_return

_pl_onegg_step:
    push ix
    push iy
    ld ix,6
    add ix,sp
    ld a,(ix+6)             ; pressed
    or a
    ld hl,1
    jp nz,onegg_return
    call save_probe
    ld a,(ix+4)             ; released
    push af
    ld l,(ix+8)
    ld h,(ix+9)
    ld e,(ix+10)
    ld d,(ix+11)
    call load_actors
    ld a,(ix+PLAYER_PX+1)
    bit 7,(ix+PLAYER_VX+1)
    jr z,step_probe_left
    add a,12
step_probe_left:
    sub 6
    ld b,a
    ld c,(ix+PLAYER_PY+1)
    dec c
    push bc
    call terrain
    pop bc
    push af
    ld a,c
    sub 12
    ld c,a
    ld a,b
    call terrain
    pop af
    and 0e0h
    jr z,step_x
    ld (ix+PLAYER_VX),0
    ld (ix+PLAYER_VX+1),0
step_x:
    ld a,(ix+PLAYER_PX)
    add a,(ix+PLAYER_VX)
    ld (ix+PLAYER_PX),a
    ld a,(ix+PLAYER_PX+1)
    adc a,(ix+PLAYER_VX+1)
    ld (ix+PLAYER_PX+1),a
    ld a,(ix+PLAYER_STUN)
    or a
    jr z,step_y
    dec (ix+PLAYER_STUN)
    pop af
    jr step_contact
step_y:
    ld a,(ix+PLAYER_PY)
    add a,(ix+PLAYER_VY)
    ld (ix+PLAYER_PY),a
    ld a,(ix+PLAYER_PY+1)
    adc a,(ix+PLAYER_VY+1)
    ld (ix+PLAYER_PY+1),a
    ld l,(ix+PLAYER_VY)
    ld h,(ix+PLAYER_VY+1)
    ld e,(ix+PLAYER_GRAVITY)
    ld d,0
    add hl,de
    pop af
    bit 7,h
    jr z,step_vy_cap
    or a
    jr z,step_save_vy
    sra h
    rr l
    jr step_save_vy
step_vy_cap:
    ld a,h
    cp 7
    jr c,step_save_vy
    ld l,0
step_save_vy:
    ld (ix+PLAYER_VY),l
    ld (ix+PLAYER_VY+1),h
step_contact:
    call contact
    jr c,step_done
    ld (ix+PLAYER_STATE),3
    ld (ix+PLAYER_VX),0
    ld (ix+PLAYER_VX+1),0
step_done:
    ld hl,0
onegg_return:
    pop iy
    pop ix
    ret

_pl_onegg_jump_velocity:
    ld hl,2
    add hl,sp
    ld b,(hl)
    inc hl
    inc hl
    ld a,(hl)
    ld hl,0fd80h
    and 0e0h
    ret nz
    ld a,b
    or a
    ld hl,0fc00h
    ret nz
    ld l,80h
    ret

save_probe:
    ld l,(ix+0)
    ld h,(ix+1)
    ld (probe_context),hl
    ld l,(ix+2)
    ld h,(ix+3)
    ld (probe_callback),hl
    ret
load_actors:
    push hl
    pop iy
    push de
    pop ix
    ret

; A = wrapped X, C = wrapped Y. The caller owns the current mapper bank.
terrain:
    push ix
    push iy
    ld l,a
    ld h,0
    push hl
    ld l,c
    push hl
    ld hl,(probe_context)
    push hl
    ld hl,(probe_callback)
    call indirect_probe
    pop de
    pop de
    pop de
    pop iy
    pop ix
    ld a,l
    ret
indirect_probe:
    jp (hl)

; 0BEEh/0BF4h: use an inclusive foot point and asymmetric X endpoints.
contact:
    ld (iy+EGG_CONTACT),0
    ld a,(iy+EGG_Y)
    add a,(iy+EGG_YOFF)
    ld c,a
    add a,(iy+EGG_HEIGHT)
    ld d,a
    ld a,(ix+PLAYER_PY+1)
    add a,(ix+PLAYER_YOFF)
    add a,(ix+PLAYER_HEIGHT)
    cp c
    jr c,no_contact
    cp d
    jr nc,no_contact
    ld a,(iy+EGG_X)
    add a,(iy+EGG_XOFF)
    ld c,a
    add a,(iy+EGG_WIDTH)
    ld d,a
    ld a,(ix+PLAYER_PX+1)
    add a,(ix+PLAYER_XOFF)
    cp c
    jr nc,contact_far
    add a,(ix+PLAYER_WIDTH)
    cp c
    jr c,no_contact
    jr keep_contact
contact_far:
    cp d
    jr nc,no_contact
keep_contact:
    ld (iy+EGG_CONTACT),1
    ld a,(ix+PLAYER_ID)
    ld (iy+EGG_CONTACT_ID),a
    scf
    ret
no_contact:
    or a
    ret

SECTION bss_compiler
probe_context: defw 0
probe_callback: defw 0
