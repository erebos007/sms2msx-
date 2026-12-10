; Normalized campaign records carry tiles, metadata and one class per 2x2 cell.
SECTION code_compiler
PUBLIC pl_campaign_load
PUBLIC pl_campaign_palette, pl_campaign_spawns, pl_campaign_bonuses, pl_campaign_anim
EXTERN pl_audio_bank_call, _pl_round_number, _level_world, _level_classes

pl_campaign_load:
    ld a,(_pl_round_number)
    sub 3
    ld b,14
campaign_bank:
    inc b
    sub 3
    jr nc,campaign_bank
    add a,3
    add a,a
    ld (campaign_index),a
    ld hl,campaign_copy
    ld a,b
    di
    call pl_audio_bank_call
    ei
    ret

campaign_copy:
    ld a,(campaign_index)
    ld l,a
    ld h,80h
    ld a,(hl)
    inc hl
    ld h,(hl)
    ld l,a
    ld de,_level_world
    ld bc,3520
    ldir
    ld de,pl_campaign_palette
    ld bc,campaign_index-pl_campaign_palette
    ldir
    ld de,_level_classes
    ld a,55
campaign_row:
    push af
    push de
    ld b,16
campaign_cell:
    ld a,(hl)
    inc hl
    ld (de),a
    inc de
    ld (de),a
    inc de
    djnz campaign_cell
    ex (sp),hl
    ld bc,32
    ldir
    pop hl
    pop af
    dec a
    jr nz,campaign_row
    ret

SECTION bss_compiler
pl_campaign_palette: defs 32
pl_campaign_spawns: defs 52
pl_campaign_bonuses: defs 49
pl_campaign_anim: defs 64
campaign_index: defb 0
