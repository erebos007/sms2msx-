; SMS 0EB2h–0F2Ah live Button 2 gate, over the authoritative class plane.
SECTION CODE_4
PUBLIC _pl_h24_live_target
EXTERN _pl_sms_name_address_0766, _pl_c0_name_to_world
EXTERN pl_world_tile_offset_regs

_pl_h24_live_target:
    push ix
    push iy
    ld ix,6
    add ix,sp
    ld e,(ix+0)
    ld d,(ix+1)
    ld (target),de
    ld l,(ix+2)
    ld h,(ix+3)
    ld a,h
    or l
    jp z,no_action
    push hl
    pop iy
    ld l,(ix+4)
    ld h,(ix+5)
    ld a,h
    or l
    jp z,no_action
    push hl
    pop ix
    ld (iy+5),0
    ld a,(ix+0)
    cp 2
    jp nz,no_action
    ld a,(ix+1)
    or a
    jp nz,no_action
    ld a,(ix+2)
    or a
    jp z,no_action
    ld a,(ix+4)
    cp 192
    jp nc,no_action
    ld a,(ix+6)
    cp 224
    jp nc,no_action
    ld a,(ix+3)
    and 0f0h
    ld l,a
    ld h,0
    push hl
    ld l,(ix+4)
    push hl
    ld l,(ix+6)
    push hl
    call _pl_sms_name_address_0766
    pop de
    pop de
    pop de
    inc hl
    push hl
    call read_attribute
    pop hl
    or a
    jp z,no_action
    cp 0a0h
    jr nz,neighbor
    ld a,1
    jp map_target
neighbor:
    ld b,l
    ld a,(ix+5)
    or a
    ld de,4
    jr nz,neighbor_add
    ld de,-4
neighbor_add:
    add hl,de
    ld a,l
    xor b
    and 40h
    jr z,neighbor_row
    ld a,(ix+5)
    or a
    ld de,-64
    jr nz,neighbor_wrap
    ld de,64
neighbor_wrap:
    add hl,de
neighbor_row:
    ld a,l
    and 3fh
    cp 4
    jp c,no_action
    cp 3ch
    jp nc,no_action
    ld (neighbor_address),hl
    call read_attribute
    or a
    jp z,no_action
    ld (neighbor_class),a
    ld hl,(neighbor_address)
    ld de,-64
    add hl,de
    ld a,h
    cp 38h
    jr nc,overhead
    add a,7
    ld h,a
overhead:
    push hl
    add hl,hl
    add hl,hl
    ld a,h
    add a,a
    add a,a
    add a,a
    and 0f8h
    ld b,a
    ld a,(ix+6)
    and 0f0h
    ld c,a
    ld a,b
    sub c
    jr nc,overhead_y
    add a,0e0h
overhead_y:
    pop hl
    cp 0c8h
    jr nc,decode_neighbor
    call read_attribute
    or a
    jr z,decode_neighbor
    cp 0e0h
    jr nz,no_action
    ld a,(ix+7)
    or a
    jr z,no_action
decode_neighbor:
    ld a,(neighbor_class)
    ld hl,(neighbor_address)
    cp 20h
    ld a,2
    jp z,map_target
    ld a,(neighbor_class)
    cp 40h
    ld a,3
    jp z,map_target
    ld a,(neighbor_class)
    cp 60h
    ld a,5
    jp z,map_target
    ld a,(neighbor_class)
    cp 80h
    ld a,4
    jr nz,no_action
map_target:
    ld b,a
    ld a,(iy+5)
    or a
    jr nz,no_action
    push bc
    dec hl
    push hl
    push iy
    pop hl
    inc hl
    inc hl
    push hl
    ld hl,(target)
    push hl
    call _pl_c0_name_to_world
    pop de
    pop de
    pop de
    pop bc
    ld a,l
    or a
    jr z,no_action
    ld l,b
    ld h,0
    jr action_done
no_action:
    ld hl,0
action_done:
    pop iy
    pop ix
    ret

; HL = SMS high-byte name address; IY = current reader/epoch.
read_attribute:
    ld a,(iy+4)
    cp 1
    jr nz,invalid_attribute
    ld e,(iy+0)
    ld d,(iy+1)
    ld a,e
    or d
    jr z,invalid_attribute
    ld a,h
    sub 38h
    cp 7
    jr nc,invalid_attribute
    bit 0,l
    jr z,invalid_attribute
    ld h,a
    ld a,l
    rrca
    and 31
    ld c,a
    add hl,hl
    add hl,hl
    ld a,(iy+3)
    cp 28
    jr nc,invalid_attribute
    ld b,a
    ld a,h
    sub b
    jr nc,read_delta
    add a,28
read_delta:
    add a,(iy+2)
    jr c,invalid_attribute
    cp 110
    jr nc,invalid_attribute
    ld b,a
    call pl_world_tile_offset_regs
    add hl,de
    ld a,(hl)
    and 0e0h
    ret
invalid_attribute:
    ld (iy+5),1
    xor a
    ret

SECTION bss_compiler
target: defw 0
neighbor_address: defw 0
neighbor_class: defb 0
