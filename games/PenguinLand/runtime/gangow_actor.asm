; SMS Gangow state 31h: scrolling, gravity, contact and timed dispatch.
SECTION CODE_7
PUBLIC _pl_gangow_spawn, _pl_gangow_scroll, _pl_gangow_splash, _pl_gangow_tick
EXTERN _pl_gangow_step_ground
PUBLIC pl_gangow_had_floor

defc DESC = 0
defc FACING = 4
defc FRAME = 5
defc CLOCK = 6
defc LIMIT = 7
defc PERIOD = 8
defc STATE = 9
defc TIMER = 10
defc X_INT = 13
defc Y_SCREEN = 14
defc COOLDOWN = 15
defc ACTIVE = 16
defc DORMANT = 17
defc PHASE = 18

_pl_gangow_spawn:
    push ix
    ld ix,4
    add ix,sp
    ld l,(ix+8)
    ld h,(ix+9)
    push hl
    xor a
    ld b,19
spawn_clear:
    ld (hl),a
    inc hl
    djnz spawn_clear
    pop hl
    ld (hl),83h
    inc hl
    ld (hl),2ch
    ld de,FACING-1
    add hl,de
    ld a,(ix+2)
    ld (hl),a
    ld de,LIMIT-FACING
    add hl,de
    ld (hl),2
    inc hl
    ld (hl),8
    inc hl
    ld (hl),2
    inc hl
    ld (hl),40h
    ld de,X_INT-TIMER
    add hl,de
    ld a,(ix+6)
    ld (hl),a
    inc hl
    ld a,(ix+4)
    ld (hl),a
    inc hl
    inc hl
    ld (hl),1
    inc hl
    ld a,(ix+0)
    ld (hl),a
    pop ix
    ret

_pl_gangow_scroll:
    push ix
    ld hl,4
    add hl,sp
    ld c,(hl)
    inc hl
    inc hl
    ld e,(hl)
    inc hl
    ld d,(hl)
    push de
    pop ix
    ld a,(ix+ACTIVE)
    or a
    jr z,scroll_done
    ld a,(ix+Y_SCREEN)
    sub c
    jr c,scroll_hide
    ld (ix+Y_SCREEN),a
    cp 0c8h
    jr nc,scroll_done
    ld (ix+DORMANT),0
    jr scroll_done
scroll_hide:
    ld (ix+ACTIVE),0
scroll_done:
    pop ix
    ret

_pl_gangow_splash:
    push ix
    ld hl,4
    add hl,sp
    ld e,(hl)
    inc hl
    ld d,(hl)
    push de
    pop ix
    call splash
    pop ix
    ret
splash:
    ld (ix+DESC),93h
    ld (ix+DESC+1),2ch
    ld (ix+FRAME),0
    ld (ix+CLOCK),0
    ld (ix+LIMIT),2
    ld (ix+PERIOD),0ch
    ld (ix+TIMER),80h
    ld (ix+STATE),3
    ret

_pl_gangow_tick:
    xor a
    ld (pl_gangow_had_floor),a
    push ix
    push iy
    ld iy,6
    add iy,sp
    ld l,(iy+16)
    ld h,(iy+17)
    push hl
    pop ix
    ld a,(ix+ACTIVE)
    or a
    jp z,no_effect
    ld a,(ix+DORMANT)
    or a
    jp nz,no_effect
    ld a,(ix+Y_SCREEN)
    or a
    jp z,hide_no_effect
    cp 0c8h
    jp nc,hide_no_effect
    ld a,251
    ld c,1
    call terrain
    jr nz,on_ground
    ld a,4
    ld c,1
    call terrain
    jr nz,on_ground
    inc (ix+Y_SCREEN)
    inc (ix+Y_SCREEN)
    ld e,(iy+6)
    ld d,(iy+4)
    call touches
    jp nc,no_effect
    ld a,1
    jp tick_return
on_ground:
    ld a,1
    ld (pl_gangow_had_floor),a
    ld a,(ix+COOLDOWN)
    or a
    jr z,check_splash
    dec (ix+COOLDOWN)
check_splash:
    ld a,(ix+STATE)
    cp 3
    jr z,ground_dispatch_zero
    xor a
    ld c,248
    call terrain
    call nz,splash
    ld a,(ix+STATE)
    cp 3
    jr nc,ground_dispatch_zero
    ld a,(ix+PHASE)
    cpl
    ld (ix+PHASE),a
    or a
    jr z,egg_contact
    ld a,(iy+10)
    or a
    jr z,ground_dispatch_zero
    ld a,(iy+8)
    or a
    jr nz,ground_dispatch_zero
    ld e,(iy+14)
    ld d,(iy+12)
    call touches
    jr nc,ground_dispatch_zero
    ld a,4
    jr turn_effect
egg_contact:
    ld e,(iy+6)
    ld d,(iy+4)
    call touches
    jr nc,ground_dispatch_zero
    ld a,(ix+FACING)
    or a
    ld a,29
    jr nz,egg_probe
    ld a,227
egg_probe:
    ld c,248
    call terrain
    ld a,1
    jr nz,ground_dispatch
    ld a,2
turn_effect:
    ld b,a
    ld a,(ix+FACING)
    or a
    ld a,87h
    jr z,set_contact
    inc b
    ld a,89h
set_contact:
    ld (ix+DESC),a
    ld (ix+DESC+1),2ch
    ld (ix+STATE),4
    ld (ix+FRAME),0
    ld (ix+CLOCK),20h
    ld a,b
    jr ground_dispatch
ground_dispatch_zero:
    xor a
ground_dispatch:
    push af
    ld a,(ix+Y_SCREEN)
    and 0f0h
    ld (ix+Y_SCREEN),a
    ld a,(ix+STATE)
    cp 3
    jr z,splash_tick
    push ix
    ld l,(iy+14)
    ld h,(iy+15)
    push hl
    ld l,(iy+12)
    ld h,(iy+13)
    push hl
    ld l,(iy+6)
    ld h,(iy+7)
    push hl
    ld l,(iy+4)
    ld h,(iy+5)
    push hl
    ld l,(iy+2)
    ld h,(iy+3)
    push hl
    ld l,(iy+0)
    ld h,(iy+1)
    push hl
    call _pl_gangow_step_ground
    ld hl,14
    add hl,sp
    ld sp,hl
    jr restore_effect
splash_tick:
    inc (ix+CLOCK)
    ld a,(ix+CLOCK)
    cp (ix+PERIOD)
    jr c,splash_timer
    ld (ix+CLOCK),0
    inc (ix+FRAME)
    ld a,(ix+FRAME)
    cp (ix+LIMIT)
    jr c,splash_timer
    ld (ix+FRAME),0
splash_timer:
    dec (ix+TIMER)
    jr nz,restore_effect
    ld (ix+ACTIVE),0
    pop af
    ld a,6
    jr tick_return
restore_effect:
    pop af
    jr tick_return
hide_no_effect:
    ld (ix+ACTIVE),0
no_effect:
    xor a
tick_return:
    ld l,a
    ld h,0
    pop iy
    pop ix
    ret

; DE = target Y/X. Carry indicates overlap under the SMS byte rules.
touches:
    ld a,d
    sub 14
    ld c,a
    ld a,(ix+Y_SCREEN)
    sub 2
    ld b,a
    sub 11
    call overlap
    ret nc
    ld a,e
    sub 7
    ld c,a
    add a,14
    ld d,a
    ld a,(ix+X_INT)
    add a,8
    ld b,a
    sub 16
overlap:
    cp c
    jr nc,overlap_far
    ld a,b
    cp c
    ccf
    ret
overlap_far:
    cp d
    ret

; A = X offset, C = Y offset. Callback arguments wrap to a byte.
terrain:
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
    call terrain_indirect
    pop de
    pop de
    pop de
    pop iy
    pop ix
    ld a,l
    and 0e0h
    ret
terrain_indirect:
    jp (hl)

SECTION bss_compiler
pl_gangow_had_floor: defs 1
