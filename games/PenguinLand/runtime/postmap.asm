; Bank 6 post-map background. Screen 4 has three pattern/color thirds.
SECTION CODE_6
PUBLIC _pl_postmap_upload_gfx, _pl_postmap_stage_row
EXTERN pl_postmap_patterns, pl_postmap_patterns_end, pl_postmap_colors
EXTERN pl_postmap_pnt, _sms2msx_vdp_upload_ram_atomic

_pl_postmap_upload_gfx:
    ld de,2370h
postmap_third:
    push de
    ld hl,pl_postmap_patterns
    call upload_section
    pop de
    push de
    set 6,d
    ld hl,pl_postmap_colors
    call upload_section
    pop hl
    ld de,800h
    add hl,de
    ex de,hl
    ld a,d
    cp 40h
    jr c,postmap_third
    ret

; HL is the mapped ROM source and DE the VRAM destination.
upload_section:
    ld bc,pl_postmap_patterns_end-pl_postmap_patterns
upload_chunk:
    push bc
    push de
    push hl
    ld a,b
    or a
    jr nz,full_chunk
    ld a,c
    cp 128
    jr c,chunk_count
full_chunk:
    ld a,128
chunk_count:
    push af
    ld bc,0
    push bc
    push de
    push hl
    ld c,a
    push bc
    call _sms2msx_vdp_upload_ram_atomic
    pop bc
    pop bc
    pop bc
    pop bc
    pop af
    pop hl
    pop de
    pop bc
    push hl
    ld l,c
    ld h,b
    ld c,a
    ld b,0
    or a
    sbc hl,bc
    ld a,h
    or l
    jr z,last_chunk
    push hl
    ex de,hl
    add hl,bc
    ex de,hl
    pop hl
    ex (sp),hl
    add hl,bc
    pop bc
    jr upload_chunk
last_chunk:
    pop hl
    ret

_pl_postmap_stage_row:
    ld hl,2
    add hl,sp
    ld e,(hl)
    inc hl
    ld d,(hl)
    inc hl
    ld a,(hl)
    inc hl
    ld h,(hl)
    ld l,a
    ld bc,110
    or a
    sbc hl,bc
    ld a,h
    or a
    jr nz,blank_row
    ld a,l
    cp 14
    jr nc,blank_row
    add hl,hl
    add hl,hl
    add hl,hl
    add hl,hl
    add hl,hl
    ld bc,pl_postmap_pnt
    add hl,bc
    ld bc,32
    ldir
    ret
blank_row:
    ld b,32
    ld a,110
blank_tile:
    ld (de),a
    inc de
    djnz blank_tile
    ret
