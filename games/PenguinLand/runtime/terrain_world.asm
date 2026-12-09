; SMS name-ring coordinates and atomic logical macrocell edits.
SECTION CODE_4
PUBLIC _pl_sms_name_address_0766, _pl_sms_make_anchor, _pl_c0_name_to_world
PUBLIC _pl_terrain_world_set2x2
EXTERN pl_world_tile_offset_regs, _pl_pnt_dirty_edit

_pl_sms_name_address_0766:
    ld hl,2
    add hl,sp
    ld a,(hl)
    cp 0e0h
    jr nc,name_invalid
    ld b,a
    inc hl
    inc hl
    ld a,(hl)
    cp 0c0h
    jr nc,name_invalid
    add a,b
    jr c,name_wrap
    cp 0e0h
    jr c,name_row
name_wrap:
    add a,20h
name_row:
    and 0f8h
    ld e,a
    ld d,0
    inc hl
    inc hl
    ld a,(hl)
    and 0f8h
    rrca
    rrca
    ex de,hl
    add hl,hl
    add hl,hl
    add hl,hl
    or l
    ld l,a
    ld de,3800h
    add hl,de
    ret
name_invalid:
    ld hl,0ffffh
    ret

_pl_sms_make_anchor:
    push ix
    ld ix,4
    add ix,sp
    ld e,(ix+0)
    ld d,(ix+1)
    ld a,d
    or e
    jp z,anchor_invalid
    ld hl,2
    add hl,de
    ld (hl),0
    ld l,(ix+4)
    ld h,(ix+5)
    push hl
    ld bc,785
    or a
    sbc hl,bc
    pop hl
    jp nc,anchor_invalid
    ld a,(ix+2)
    cp 224
    jp nc,anchor_invalid
    push hl
    ld bc,224
anchor_mod:
    or a
    sbc hl,bc
    jr nc,anchor_mod
    add hl,bc
    ld a,l
    cp (ix+2)
    pop hl
    jp nz,anchor_invalid
    srl h
    rr l
    srl h
    rr l
    srl h
    rr l
    ld a,l
    ld (de),a
    inc de
    ld a,(ix+2)
    rrca
    rrca
    rrca
    and 31
    ld (de),a
    inc de
    ld a,1
    ld (de),a
    ld hl,1
    pop ix
    ret
anchor_invalid:
    ld hl,0
    pop ix
    ret

_pl_c0_name_to_world:
    push ix
    ld ix,4
    add ix,sp
    ld e,(ix+0)
    ld d,(ix+1)
    ld a,e
    or d
    jp z,anchor_invalid
    ld l,(ix+2)
    ld h,(ix+3)
    ld a,h
    or l
    jp z,anchor_invalid
    ld b,(hl)
    ld a,b
    cp 99
    jp nc,anchor_invalid
    inc hl
    ld c,(hl)
    ld a,c
    cp 28
    jp nc,anchor_invalid
    xor b
    and 1
    jp nz,anchor_invalid
    inc hl
    ld a,(hl)
    cp 1
    jp nz,anchor_invalid
    ld a,(ix+5)
    sub 38h
    cp 8
    jp nc,anchor_invalid
    ld h,a
    ld a,(ix+4)
    and 43h
    jp nz,anchor_invalid
    ld a,(ix+4)
    ld l,a
    add hl,hl
    add hl,hl
    ld a,h
    cp 28
    jp nc,anchor_invalid
    sub c
    jr nc,name_delta
    add a,28
name_delta:
    cp 27
    jp nc,anchor_invalid
    add a,b
    cp 109
    jp nc,anchor_invalid
    ld b,a
    ld a,(ix+4)
    rrca
    and 31
    ld (de),a
    inc de
    ld a,b
    ld (de),a
    ld hl,1
    pop ix
    ret

_pl_terrain_world_set2x2:
    push ix
    push iy
    ld ix,6
    add ix,sp
    ld a,(ix+8)
    cp 31
    jp nc,edit_invalid
    and 1
    jp nz,edit_invalid
    ld a,(ix+6)
    cp 109
    jp nc,edit_invalid
    and 1
    jp nz,edit_invalid
    ld a,(ix+4)
    cp 99
    jp nc,edit_invalid
    ld a,(ix+2)
    and 15
    jp nz,edit_invalid
    ld a,(ix+0)
    or (ix+1)
    jp z,edit_invalid
    ld l,(ix+10)
    ld h,(ix+11)
    ld a,l
    or h
    jp z,edit_invalid
    push hl
    pop iy
    ld a,(iy+0)
    or (iy+1)
    jp z,edit_invalid
    ld l,(iy+2)
    ld h,(iy+3)
    ld a,h
    or l
    jp z,edit_invalid
    ld a,(hl)
    inc hl
    or (hl)
    jp z,edit_invalid
    ld a,(iy+4)
    or (iy+5)
    jp z,edit_invalid
    xor a
    ld (edit_index),a
    inc a
    ld (edit_result),a
edit_next:
    ld a,(edit_index)
    rrca
    and 1
    add a,(ix+6)
    ld b,a
    ld a,(edit_index)
    and 1
    add a,(ix+8)
    ld c,a
    call pl_world_tile_offset_regs
    ld e,(iy+0)
    ld d,(iy+1)
    add hl,de
    ld a,(ix+2)
    ld (hl),a
    ld l,(iy+4)
    ld h,(iy+5)
    push hl
    ld l,(iy+2)
    ld h,(iy+3)
    push hl
    ld l,c
    ld h,0
    push hl
    ld l,b
    push hl
    ld l,(ix+0)
    ld h,(ix+1)
    ld a,(edit_index)
    ld e,a
    ld d,0
    add hl,de
    ld l,(hl)
    ld h,0
    push hl
    ld l,(ix+4)
    push hl
    call _pl_pnt_dirty_edit
    ld a,l
    ld hl,12
    add hl,sp
    ld sp,hl
    or a
    jr z,edit_invalid
    ld b,a
    ld a,1
edit_result_bit:
    add a,a
    djnz edit_result_bit
    ld hl,edit_result
    or (hl)
    ld (hl),a
    ld hl,edit_index
    inc (hl)
    ld a,(hl)
    cp 4
    jp nz,edit_next
    ld a,(edit_result)
    ld l,a
    ld h,0
    jr edit_done
edit_invalid:
    ld hl,0
edit_done:
    pop iy
    pop ix
    ret

SECTION bss_compiler
edit_index: defb 0
edit_result: defb 0
