; Tile_AtPoint 0744h, using the MSX copy of the logical class plane.
SECTION CODE_4
PUBLIC _pl_egg12_world_class, _pl_egg12_probe_world
EXTERN _pl_egg12_probe

_pl_egg12_world_class:
    ld hl,4
    add hl,sp
    ld a,(hl)
    cp 0c0h
    jr nc,pl_egg_class_empty
    ld c,a
    ld b,0
    dec hl
    ld d,(hl)
    dec hl
    ld e,(hl)
    ld a,d
    or e
    jr z,pl_egg_class_empty
    ex de,hl
    ld e,(hl)
    inc hl
    ld d,(hl)
    ld a,d
    or e
    jr z,pl_egg_class_empty
    inc hl
    push hl
    push de
    ld e,(hl)
    inc hl
    ld d,(hl)
    ex de,hl
    add hl,bc
    ld a,h
    cp 3
    jr c,pl_egg_class_in_bounds
    jr nz,pl_egg_class_invalid
    ld a,l
    cp 70h
    jr nc,pl_egg_class_invalid
pl_egg_class_in_bounds:
    ld a,l
    and 0f8h
    ld l,a
    add hl,hl
    add hl,hl
    pop de
    add hl,de
    ex de,hl
    ld hl,8
    add hl,sp
    ld a,(hl)
    rrca
    rrca
    rrca
    and 31
    ld l,a
    ld h,0
    add hl,de
    ld a,(hl)
    and 0f0h
    pop hl
    cp 0e0h
    jr nz,pl_egg_class_return
    inc hl
    inc hl
    ld a,(hl)
    inc hl
    ld (hl),1
    or a
    jr nz,pl_egg_class_empty
    ld a,0e0h
pl_egg_class_return:
    ld l,a
    ld h,0
    jr pl_egg_class_done
pl_egg_class_invalid:
    pop de
    pop hl
    ld de,4
    add hl,de
    ld (hl),1
pl_egg_class_empty:
    ld hl,0
pl_egg_class_done:
    ret

; Arguments from SP+2 are decision, actors, world, Y, X, state.
; All arguments are words in the sccz80 calling convention.
_pl_egg12_probe_world:
    push ix
    ld ix,4
    add ix,sp
    ld e,(ix+0)
    ld d,(ix+1)
    ld a,d
    or e
    jr z,egg_probe_invalid
    ld l,(ix+4)
    ld h,(ix+5)
    ld a,h
    or l
    jr z,egg_probe_invalid
    ld a,(hl)
    inc hl
    or (hl)
    jr z,egg_probe_invalid
    inc hl
    inc hl
    inc hl
    inc hl
    xor a
    ld (hl),a
    inc hl
    ld (hl),a
    push hl
    push de
    ld l,(ix+10)
    ld h,(ix+11)
    push hl
    ld l,(ix+8)
    ld h,(ix+9)
    push hl
    ld l,(ix+6)
    ld h,(ix+7)
    push hl
    ld hl,_pl_egg12_world_class
    push hl
    ld l,(ix+4)
    ld h,(ix+5)
    push hl
    ld l,(ix+2)
    ld h,(ix+3)
    push hl
    push de
    call _pl_egg12_probe
    pop de
    pop de
    pop de
    pop de
    pop de
    pop de
    pop de
    pop de
    ex (sp),hl
    ld a,(hl)
    pop hl
    or a
    jr z,egg_probe_return
    ld a,l
    cp 4
    jr z,egg_probe_return
    ex de,hl
    inc hl
    inc hl
    inc hl
    ld (hl),2
    ld hl,2
    jr egg_probe_return
egg_probe_invalid:
    ld hl,4
egg_probe_return:
    pop ix
    ret