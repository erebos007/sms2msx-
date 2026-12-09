SECTION code_compiler
PUBLIC _pl_world_is_solid, _pl_world_replace_tile, _pl_world_ring_pnt_address
PUBLIC pl_world_tile_offset_regs, pl_world_ring_address_regs

_pl_world_is_solid:
    push ix
    ld ix,4
    add ix,sp
    ld c,(ix+4)
    ld b,(ix+2)
    ld a,(ix+5)
    or (ix+3)
    jr nz,world_solid
    ld e,(ix+0)
    ld d,(ix+1)
    call world_lookup
    jr nc,world_solid
    ld a,(hl)
    ld l,(ix+0)
    ld h,(ix+1)
    inc hl
    inc hl
    ld e,(hl)
    inc hl
    ld d,(hl)
    ld l,a
    ld h,0
    ld a,d
    or e
    jr z,world_solid
    add hl,de
    ld a,(hl)
    or a
    jr nz,world_solid
    jr world_false
world_solid:
    ld hl,1
    pop ix
    ret

_pl_world_replace_tile:
    push ix
    ld ix,4
    add ix,sp
    ld c,(ix+4)
    ld b,(ix+2)
    ld a,(ix+5)
    or (ix+3)
    jr nz,world_false
    ld e,(ix+6)
    ld d,(ix+7)
    call world_lookup
    jr nc,world_false
    ld a,(ix+0)
    ld (hl),a
    ld hl,1
    pop ix
    ret

_pl_world_ring_pnt_address:
    push ix
    ld ix,4
    add ix,sp
    ld e,(ix+0)
    ld d,(ix+1)
    ld a,e
    or d
    jr z,world_false
    ld c,(ix+6)
    ld b,(ix+4)
    ld a,(ix+7)
    or (ix+5)
    jr nz,world_false
    ld a,(ix+2)
    call pl_world_ring_address_regs
    jr nc,world_false
    ex de,hl
    ld (hl),e
    inc hl
    ld (hl),d
    ld hl,1
    pop ix
    ret
world_false:
    ld hl,0
    pop ix
    ret

; DE = world, B/C = tile Y/X. Carry indicates a valid tile.
world_lookup:
    ld a,b
    cp 110
    jr nc,world_invalid
    ld a,c
    cp 32
    jr nc,world_invalid
    ld a,d
    or e
    ret z
    ex de,hl
    ld e,(hl)
    inc hl
    ld d,(hl)
    ld a,d
    or e
    ret z
    call pl_world_tile_offset_regs
    add hl,de
    scf
    ret

; B/C = tile Y/X. Both coordinates are already checked by the caller.
pl_world_tile_offset_regs:
    ld l,b
    ld h,0
    add hl,hl
    add hl,hl
    add hl,hl
    add hl,hl
    add hl,hl
    ld a,l
    or c
    ld l,a
    ret

; A = scroll row, B/C = tile Y/X. HL = resident PNT address on carry.
pl_world_ring_address_regs:
    ld h,a
    ld a,c
    cp 32
    jr nc,world_invalid
    ld a,b
    cp 110
    jr nc,world_invalid
    sub h
    jr c,world_invalid
    cp 32
    jr nc,world_invalid
    push bc
    ld a,b
    and 31
    ld b,a
    call pl_world_tile_offset_regs
    set 7,h
    pop bc
    scf
    ret
world_invalid:
    or a
    ret
