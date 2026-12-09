; SMS Gangow ground dispatch 26FEh–294Eh.
SECTION CODE_7
PUBLIC _pl_gangow_step_timed, _pl_gangow_step_ground

defc DESC = 0
defc VX = 2
defc FACING = 4
defc ANIMATION_FRAME = 5
defc ANIMATION_CLOCK = 6
defc FRAME_LIMIT = 7
defc FRAME_PERIOD = 8
defc STATE = 9
defc TIMER33 = 10
defc TIMER35 = 11
defc X_FRAC = 12
defc X_INT = 13
defc Y_SCREEN = 14
defc COOLDOWN = 15

_pl_gangow_step_timed:
    push ix
    ld hl,4
    add hl,sp
    ld e,(hl)
    inc hl
    ld d,(hl)
    push de
    pop ix
    call timed
    ld l,a
    ld h,0
    pop ix
    ret
timed:
    ld a,(ix+STATE)
    dec a
    jr z,timed_pursuit
    dec a
    jr z,timed_wait
    sub 2
    jr z,timed_contact
    dec a
    jr z,timed_recovery
timed_done:
    xor a
    ret
timed_pursuit:
    dec (ix+TIMER33)
    jr z,timed_resume
    ld a,1
    ret
timed_wait:
    call animate
    dec (ix+TIMER33)
    jr nz,timed_done
    ld (ix+TIMER33),20h
timed_resume:
    call resume_walk
    jr timed_done
timed_contact:
    dec (ix+ANIMATION_CLOCK)
    jr nz,timed_done
    ld (ix+DESC),8bh
    ld (ix+DESC+1),2ch
    ld (ix+ANIMATION_FRAME),0
    ld (ix+FRAME_LIMIT),4
    ld (ix+FRAME_PERIOD),10h
    ld (ix+TIMER35),60h
    ld (ix+STATE),5
    jr timed_done
timed_recovery:
    call animate
    dec (ix+TIMER35)
    jr nz,timed_done
    call enter_wait
    jr timed_done

animate:
    inc (ix+ANIMATION_CLOCK)
    ld a,(ix+ANIMATION_CLOCK)
    cp (ix+FRAME_PERIOD)
    ret c
    ld (ix+ANIMATION_CLOCK),0
    inc (ix+ANIMATION_FRAME)
    ld a,(ix+ANIMATION_FRAME)
    cp (ix+FRAME_LIMIT)
    ret c
    ld (ix+ANIMATION_FRAME),0
    ret
resume_walk:
    ld (ix+STATE),0
    ld (ix+VX),80h
    ld a,(ix+FACING)
    or a
    jr z,resume_left
    ld (ix+VX+1),0
    ld a,7bh
    jr set_descriptor
resume_left:
    ld (ix+VX+1),0ffh
    ld a,73h
set_descriptor:
    ld (ix+DESC),a
    ld (ix+DESC+1),2ch
    ret
enter_wait:
    ld (ix+ANIMATION_FRAME),0
    ld (ix+ANIMATION_CLOCK),0
    ld (ix+FRAME_LIMIT),2
    ld (ix+FRAME_PERIOD),8
    ld (ix+STATE),2
    ld (ix+TIMER33),40h
    ld a,83h
    jr set_descriptor

_pl_gangow_step_ground:
    push ix
    push iy
    ld iy,6
    add iy,sp
    ld l,(iy+12)
    ld h,(iy+13)
    push hl
    pop ix
    ld a,(ix+STATE)
    cp 6
    jp nc,ground_unhandled
    cp 3
    jp z,ground_unhandled
    or a
    jr z,ground_idle
    call timed
    or a
    call nz,walk
    jr ground_handled
ground_idle:
    ld a,(iy+8)             ; player Y
    cp (ix+Y_SCREEN)
    jr nz,check_egg
    ld a,(ix+COOLDOWN)
    or a
    jr nz,check_egg
    ld a,(ix+X_INT)
    sub 20h
    cp (iy+10)             ; player X
    jr nc,check_egg
    add a,40h
    cp (iy+10)
    jr c,check_egg
    ld a,(iy+10)
    cp (ix+X_INT)
    jr c,pursuit_left
    ld (ix+FACING),1
    ld (ix+VX+1),1
    ld a,7bh
    jr pursuit_start
pursuit_left:
    ld (ix+FACING),0
    ld (ix+VX+1),0ffh
    ld a,73h
pursuit_start:
    ld (ix+VX),0
    ld (ix+STATE),1
    ld (ix+TIMER33),40h
    call set_descriptor
    jr ground_handled
check_egg:
    ld a,(ix+TIMER33)
    or a
    jr z,egg_range
    dec (ix+TIMER33)
    jr ground_walk
egg_range:
    ld a,(ix+X_INT)
    sub 8
    cp (iy+6)              ; egg X
    jr nc,ground_walk
    add a,16
    cp (iy+6)
    jr c,ground_walk
    call enter_wait
    jr ground_handled
ground_walk:
    call walk
ground_handled:
    ld hl,1
    jr ground_return
ground_unhandled:
    ld hl,0
ground_return:
    pop iy
    pop ix
    ret

walk:
    ld a,(ix+X_FRAC)
    add a,(ix+VX)
    ld (ix+X_FRAC),a
    ld a,(ix+X_INT)
    adc a,(ix+VX+1)
    ld (ix+X_INT),a
    call animate
    ld c,255
    call front_probe
    jr nz,check_back
    ld c,1
    call front_probe
    ret nz
    ld a,(iy+4)             ; egg Y, modulo 256
    dec a
    cp (ix+Y_SCREEN)
    ret nc
check_back:
    ld c,255
    call back_probe
    jr nz,turn_and_wait
    ld c,1
    call back_probe
    jr z,turn_and_wait
    jr turn
turn_and_wait:
    call turn
    jp enter_wait
turn:
    ld a,(ix+FACING)
    or a
    ld a,0
    jr nz,turn_set
    inc a
turn_set:
    ld (ix+FACING),a
    ld (ix+TIMER33),0
    ld (ix+COOLDOWN),10h
    jp resume_walk

front_probe:
    ld a,(ix+FACING)
    or a
    ld a,8
    jr nz,probe
    ld a,247
    jr probe
back_probe:
    ld a,(ix+FACING)
    or a
    ld a,244
    jr nz,probe
    ld a,12
probe:
    push ix
    push iy
    add a,(ix+X_INT)
    ld l,a
    ld h,0
    push hl
    ld a,(ix+Y_SCREEN)
    add a,c
    ld l,a
    push hl
    ld l,(iy+0)
    ld h,(iy+1)
    push hl
    ld l,(iy+2)
    ld h,(iy+3)
    call indirect_probe
    pop de
    pop de
    pop de
    pop iy
    pop ix
    ld a,l
    and 0e0h
    ret
indirect_probe:
    jp (hl)
