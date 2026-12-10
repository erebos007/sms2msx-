; Logical collision plane for the gameplay cartridge.
SECTION code_compiler
PUBLIC _pl_player_floor_support, _pl_player_terrain_solid, _pl_onegg_tile_class
PUBLIC pl_player_floor_support_regs, pl_player_landing_support_regs
EXTERN _level_classes, _pl_bg_anim_frame, _pl_player_scroll_px, _pl_level_rock

_pl_player_floor_support:
    ld hl,2
    add hl,sp
    ld e,(hl)
    inc hl
    ld d,(hl)
    inc hl
    ld c,(hl)
    inc hl
    ld b,(hl)
    ex de,hl
    call pl_player_floor_support_regs
    ld l,a
    ld h,0
    ret

; HL = absolute foot Y, BC = player X. Returns A=0/1.
pl_player_floor_support_regs:
    call floor_query
    or a
    ret z
    ld a,1
    ret

; SMS 11D2h rejects an animated center tile while its gate is open,
; even if a different tile still supports one side of the Penguin.
pl_player_landing_support_regs:
    call floor_query
    cp 0e0h
    ret nz
    ld a,(_pl_bg_anim_frame)
    sub 1
    sbc a,a
    and 1
    ret

floor_query:
    push hl
    ld de,(_pl_player_scroll_px)
    or a
    sbc hl,de
    jr c,floor_outside
    ld a,h
    or a
    jr nz,floor_outside
    ld a,l
    cp 192
    jr nc,floor_outside
    ld d,a
    ld a,(_pl_level_rock+3)
    or a
    jr z,floor_plane
    push bc
    ld b,d
    ld a,(_pl_level_rock+2)
    sub 16
    cp b
    jr z,floor_rock_x
    jr nc,floor_restore
floor_rock_x:
    add a,8
    cp b
    jr z,floor_restore
    jr c,floor_restore
    ld a,c
    add a,8
    ld b,a
    ld a,(_pl_level_rock+1)
    sub 8
    cp b
    jr z,floor_rock_x_end
    jr nc,floor_restore
floor_rock_x_end:
    add a,16
    cp b
    jr z,floor_restore
    jr nc,floor_rock_supported
floor_restore:
    pop bc
floor_plane:
    pop hl
    call terrain_row
    jr nc,floor_unsupported
    ex de,hl
    ld l,c
    ld h,b
    inc hl
    inc hl
    inc hl
    call floor_read
    call apply_gate
    and 0e0h
    jr nz,floor_center
    ld l,c
    ld h,b
    push bc
    ld bc,13
    add hl,bc
    pop bc
    call floor_read
    call apply_gate
    and 0e0h
    jr z,floor_unsupported
floor_center:
    ld l,c
    ld h,b
    ld bc,8
    add hl,bc
    call floor_read
    cp 0b0h
    jr z,floor_unsupported
    cp 0e0h
    ret z
floor_supported:
    ld a,1
    ret
floor_rock_supported:
    pop bc
    pop hl
    jr floor_supported
floor_outside:
    pop hl
floor_unsupported:
    xor a
    ret

; HL = pixel X, DE = row base. Preserve BC and DE.
floor_read:
    ld a,h
    or a
    jr nz,floor_wide_x
    ld a,l
    rrca
    rrca
    rrca
    and 31
    ld l,a
    jr floor_fetch
floor_wide_x:
    srl h
    rr l
    srl h
    rr l
    srl h
    rr l
floor_fetch:
    add hl,de
    ld a,(hl)
    and 0f0h
    ret

_pl_player_terrain_solid:
    ld hl,4
    add hl,sp
    ld e,(hl)
    inc hl
    ld d,(hl)
    inc hl
    ld c,(hl)
    inc hl
    ld b,(hl)
    ld a,b
    or a
    jr nz,terrain_solid
    ld a,c
    cp 32
    jr nc,terrain_solid
    ex de,hl
    ld a,h
    or a
    jr nz,terrain_solid
    ld a,l
    cp 110
    jr nc,terrain_solid
    add hl,hl
    add hl,hl
    add hl,hl
    call terrain_row
    add hl,bc
    ld a,(hl)
    and 0f0h
    call apply_gate
    and 0e0h
    ld hl,0
    ret z
terrain_solid:
    ld hl,1
    ret

_pl_onegg_tile_class:
    ld hl,2
    add hl,sp
    ld a,(hl)
    cp 0c0h
    jr nc,terrain_empty
    ld e,a
    ld d,0
    inc hl
    inc hl
    ld a,(hl)
    rrca
    rrca
    rrca
    and 31
    ld c,a
    ld b,0
    ld hl,(_pl_player_scroll_px)
    add hl,de
    call terrain_row
    jr nc,terrain_empty
    add hl,bc
    ld a,(hl)
    and 0f0h
    call apply_gate
    ld l,a
    ld h,0
    ret
terrain_empty:
    ld hl,0
    ret

; HL = world pixel Y. Return carry set and HL = row base when in range.
terrain_row:
    ld a,h
    cp 3
    jr c,terrain_row_valid
    jr nz,terrain_row_invalid
    ld a,l
    cp 70h
    jr nc,terrain_row_invalid
terrain_row_valid:
    ld a,l
    and 0f8h
    ld l,a
    add hl,hl
    add hl,hl
    ld de,_level_classes
    add hl,de
    scf
    ret
terrain_row_invalid:
    or a
    ret

apply_gate:
    cp 0e0h
    ret nz
    ld a,(_pl_bg_anim_frame)
    or a
    ld a,0e0h
    ret z
    xor a
    ret
