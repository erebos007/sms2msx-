; Bank 3 terrain data. The build prepares class and Round 2 graphics
; from the original packed macrocell records.
SECTION CODE_3
PUBLIC _sms_banked_stage_gfx, _sms_banked_copy_world
PUBLIC _sms_banked_copy_classes, _sms_banked_copy_b2_graphics
PUBLIC _sms_banked_copy_b2_class40_graphics, _sms_banked_copy_c0_graphics
PUBLIC _sms_banked_load_round02, _sms_banked_copy_bg_anim
EXTERN _row_buffer, _banked_gfx_kind, _banked_gfx_offset
EXTERN level01_patterns, level01_colors
EXTERN level01_world, level01_classes, level02_world, level02_classes_packed
EXTERN level01_b2_phase_graphics, level01_b2_class40_graphics
EXTERN level01_c0_phase_graphics, level01_bg_anim_patterns, level01_bg_anim_colors

_sms_banked_stage_gfx:
    ld hl,level01_patterns
    ld a,(_banked_gfx_kind)
    or a
    jr z,stage_gfx
    ld hl,level01_colors
stage_gfx:
    ld de,(_banked_gfx_offset)
    add hl,de
    ld de,_row_buffer
    ld bc,16
    ldir
    ret

_sms_banked_copy_world:
    ld hl,level01_world
    ld bc,3520
    jr copy_buffer
_sms_banked_copy_classes:
    ld hl,level01_classes
    ld bc,3520
    jr copy_buffer
_sms_banked_copy_b2_graphics:
    ld hl,level01_b2_phase_graphics
    ld bc,24
    jr copy_buffer
_sms_banked_copy_b2_class40_graphics:
    ld hl,level01_b2_class40_graphics
    ld bc,12
    jr copy_buffer
_sms_banked_copy_c0_graphics:
    ld hl,level01_c0_phase_graphics
    ld bc,32
copy_buffer:
    pop af
    pop de
    push de
    push af
    ldir
    ret

_sms_banked_load_round02:
    push ix
    ld ix,4
    add ix,sp
    ld e,(ix+2)
    ld d,(ix+3)
    ld hl,level02_world
    ld bc,3520
    ldir
    ld e,(ix+0)
    ld d,(ix+1)
    ld hl,level02_classes_packed
    ld a,55
round_row:
    push af
    push de
    ld b,16
round_cell:
    ld a,(hl)
    inc hl
    ld (de),a
    inc de
    ld (de),a
    inc de
    djnz round_cell
    ex (sp),hl
    ld bc,32
    ldir
    pop hl
    pop af
    dec a
    jr nz,round_row
round_complete:
    pop ix
    ret

_sms_banked_copy_bg_anim:
    push ix
    ld ix,4
    add ix,sp
    ld l,(ix+4)
    ld h,0
    add hl,hl
    add hl,hl
    add hl,hl
    add hl,hl
    add hl,hl
    add hl,hl
    push hl
    ld de,level01_bg_anim_patterns
    add hl,de
    ld e,(ix+2)
    ld d,(ix+3)
    ld bc,64
    ldir
    pop hl
    ld de,level01_bg_anim_colors
    add hl,de
    ld e,(ix+0)
    ld d,(ix+1)
    ld bc,64
    ldir
    pop ix
    ret
