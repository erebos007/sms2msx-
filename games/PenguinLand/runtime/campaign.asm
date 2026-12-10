; The mapped source record contains metadata followed by 440 packed cells.
SECTION code_compiler
PUBLIC pl_campaign_load, campaign_unpack, campaign_codes
PUBLIC pl_campaign_palette, pl_campaign_spawns, pl_campaign_bonuses, pl_campaign_anim
EXTERN banked_call, pl_audio_bank_call, _pl_round_number, _level_world, _level_classes, pl_editor_active

pl_campaign_load:
    ld a,(_pl_round_number)
    dec a
    ld b,12
    cp 25
    jr c,campaign_bank_ready
    sub 25
    inc b
campaign_bank_ready:
    add a,a
    ld (campaign_index),a
    ld hl,campaign_copy
    ld a,b
    di
    call pl_audio_bank_call
    ei
    call banked_call
    defw campaign_unpack,3
    ret

campaign_copy:
    ld a,(campaign_index)
    ld l,a
    ld h,80h
    ld a,(hl)
    inc hl
    ld h,(hl)
    ld l,a
    ld de,pl_campaign_palette
    ld bc,campaign_codes-pl_campaign_palette
    ldir
    ; Expand from the back of the class buffer. The last source row is
    ; consumed before the last duplicate row reaches these addresses.
    ld de,_level_classes+3080
    ld bc,440
    ldir
    ret

SECTION CODE_3
EXTERN pl_campaign_templates, pl_campaign_wall_variants

campaign_unpack:
    push ix
    push iy
    ld ix,campaign_codes
    ld a,(pl_editor_active)
    or a
    jr nz,campaign_unpack_ready
    ld ix,_level_classes+3080
campaign_unpack_ready:
    ld iy,_level_world
    ld hl,_level_classes
    ld a,55
campaign_row:
    push af
    push hl
    ld b,16
campaign_cell:
    ld a,(ix+0)
    bit 0,b
    jr z,campaign_high
    inc ix
    jr campaign_code
campaign_high:
    rrca
    rrca
    rrca
    rrca
campaign_code:
    and 15
    push bc
    push hl
    call z,campaign_wall_variant
    ld l,a
    ld h,0
    ld c,a
    ld b,0
    add hl,hl
    add hl,hl
    add hl,bc
    ld de,pl_campaign_templates
    add hl,de
    ld a,(hl)
    ld (iy+0),a
    inc hl
    ld a,(hl)
    ld (iy+1),a
    inc hl
    ld a,(hl)
    ld (iy+32),a
    inc hl
    ld a,(hl)
    ld (iy+33),a
    inc hl
    ld a,(hl)
    inc iy
    inc iy
    pop hl
    ld (hl),a
    inc hl
    ld (hl),a
    inc hl
    pop bc
    djnz campaign_cell
    ex de,hl
    pop hl
    ld bc,32
    ldir
    ex de,hl
    ld de,32
    add iy,de
    pop af
    dec a
    jr nz,campaign_row
    pop iy
    pop ix
    ret

; Map_DrawRow / Random16: only update the stored value on equality.
campaign_wall_variant:
    ld a,(pl_editor_active)
    or a
    jr z,campaign_wall_random
    xor a
    ret
campaign_wall_random:
    ld a,r
    and 15
    ld c,a
    ld a,(campaign_random_last)
    cp c
    jr nz,campaign_wall_lookup
    inc a
    and 15
    ld c,a
    ld (campaign_random_last),a
campaign_wall_lookup:
    ld l,c
    ld h,0
    ld de,pl_campaign_wall_variants
    add hl,de
    ld a,(hl)
    ret

SECTION bss_compiler
pl_campaign_palette: defs 32
pl_campaign_spawns: defs 52
pl_campaign_bonuses: defs 49
pl_campaign_anim: defs 64
campaign_codes: defs 440
campaign_index: defb 0
campaign_random_last: defb 0
