; SMS 14F0h–1613h: external actor gate, terrain probes and fall commit.
SECTION CODE_4
PUBLIC _pl_egg12_step_h28, _pl_egg12_prefilter_c580
EXTERN _pl_egg12_probe_world

defc STEP_STAY = 0
defc STEP_ENTER13 = 1
defc STEP_EXTERNAL_X = 2
defc STEP_UNRESOLVED = 3
defc STEP_INVALID = 4
defc PREFILTER_TERRAIN = 0
defc PREFILTER_SKIP = 1
defc PREFILTER_UNKNOWN = 2
defc PREFILTER_INVALID = 3

_pl_egg12_step_h28:
    push ix
    push iy
    ld ix,6
    add ix,sp
    ld l,(ix+0)
    ld h,(ix+1)
    ld a,h
    or l
    jp z,step_invalid
    ld (hl),PREFILTER_INVALID
    inc hl
    xor a
    ld (hl),a
    inc hl
    ld (hl),a
    inc hl
    ld (hl),a
    inc hl
    ld (hl),4                ; terrain.route = INVALID
    inc hl
    ld (hl),STEP_INVALID
    ld l,(ix+6)
    ld h,(ix+7)
    ld a,h
    or l
    jp z,step_invalid
    ld a,(hl)
    inc hl
    or (hl)
    jp z,step_invalid
    ld e,(ix+8)
    ld d,(ix+9)
    ld a,d
    or e
    jp z,step_invalid
    ld l,(ix+10)
    ld h,(ix+11)
    ld a,h
    or l
    jp z,step_invalid
    ld a,(hl)
    cp 12h
    jp nz,step_invalid
    push hl
    pop iy
    ld l,(iy+1)
    ld h,(iy+2)
    push hl                  ; original X, including its fraction
    ld hl,12h
    push hl
    push iy
    pop hl
    inc hl
    push hl
    push de
    call _pl_egg12_prefilter_c580
    pop de
    pop de
    pop de
    ld a,l
    pop de
    ld l,(ix+0)
    ld h,(ix+1)
    ld (hl),a
    cp PREFILTER_UNKNOWN
    jr z,step_unresolved
    cp PREFILTER_SKIP
    jr nz,step_terrain
    ld a,(iy+1)
    cp e
    jr nz,step_external
    ld a,(iy+2)
    cp d
    jr nz,step_external
    jr step_stay
step_terrain:
    or a
    jr nz,step_invalid
    ld a,(ix+2)              ; caller attested the actor pool
    or a
    jr z,step_unresolved
    ld a,(ix+4)
    or (ix+5)
    jr z,step_unresolved
    push iy
    ld hl,12h
    push hl
    ld l,(iy+2)
    push hl
    ld l,(iy+3)
    push hl
    ld l,(ix+6)
    ld h,(ix+7)
    push hl
    ld l,(ix+4)
    ld h,(ix+5)
    push hl
    ld l,(ix+0)
    ld h,(ix+1)
    inc hl
    push hl
    call _pl_egg12_probe_world
    pop de
    pop de
    pop de
    pop de
    pop de
    pop de
    pop iy
    ld a,l
    cp 2                     ; terrain route UNKNOWN
    jr z,step_unresolved
    cp 4
    jr z,step_invalid
    cp 3                     ; terrain route ELIGIBLE
    jr nz,step_stay
    ld (iy+0),13h
    ld a,(iy+1)
    ld (iy+4),a
    ld a,(iy+2)
    sub 8
    ld (iy+5),a
    ld a,STEP_ENTER13
    jr step_set_result
step_external:
    ld a,STEP_EXTERNAL_X
    jr step_set_result
step_unresolved:
    ld a,STEP_UNRESOLVED
    jr step_set_result
step_stay:
    xor a
step_set_result:
    ld l,(ix+0)
    ld h,(ix+1)
    ld de,5
    add hl,de
    ld (hl),a
    jr step_return
step_invalid:
    ld a,STEP_INVALID
step_return:
    ld l,a
    ld h,0
    pop iy
    pop ix
    ret

_pl_egg12_prefilter_c580:
    ld hl,2
    add hl,sp
    ld e,(hl)
    inc hl
    ld d,(hl)
    inc hl
    ld c,(hl)
    inc hl
    ld b,(hl)
    inc hl
    ld a,(hl)
    cp 12h
    jr nz,prefilter_invalid
    ld a,d
    or e
    jr z,prefilter_invalid
    ld a,b
    or c
    jr z,prefilter_invalid
    ex de,hl
    ld a,(hl)
    cp 32h
    jr nz,prefilter_terrain
    inc hl
    ld d,(hl)                ; field33
    inc hl
    ld a,(hl)
    or a
    jr z,prefilter_unknown
    inc hl
    ld a,(hl)
    or a
    jr z,prefilter_terrain
    ld a,d
    or a
    jr nz,prefilter_skip
    inc hl
    ld e,(hl)
    inc hl
    ld d,(hl)
    ld a,(bc)
    add a,e
    ld (bc),a
    inc bc
    ld a,(bc)
    adc a,d
    ld (bc),a
prefilter_skip:
    ld hl,PREFILTER_SKIP
    ret
prefilter_terrain:
    ld hl,PREFILTER_TERRAIN
    ret
prefilter_unknown:
    ld hl,PREFILTER_UNKNOWN
    ret
prefilter_invalid:
    ld hl,PREFILTER_INVALID
    ret
