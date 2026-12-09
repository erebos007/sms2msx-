; The playable cartridge uses full ring recovery on overflow.
SECTION CODE_4
PUBLIC _pl_pnt_dirty_reset, _pl_pnt_dirty_edit, _pl_pnt_dirty_flush
EXTERN _pl_world_replace_tile, pl_world_ring_address_regs, pl_world_tile_offset_regs

defc DIRTY_COUNT = 32
defc DIRTY_RESYNC = 33
defc DIRTY_REVISION = 34

_pl_pnt_dirty_reset:
    ld hl,2
    add hl,sp
    ld e,(hl)
    inc hl
    ld d,(hl)
    ld a,d
    or e
    ret z
    ld hl,DIRTY_COUNT
    add hl,de
    xor a
    ld (hl),a
    inc hl
    ld (hl),a
    inc hl
    ld (hl),a
    inc hl
    ld (hl),a
    ret

_pl_pnt_dirty_edit:
    push ix
    push iy
    ld ix,6
    add ix,sp
    ld l,(ix+10)
    ld h,(ix+11)
    ld a,h
    or l
    jr z,dirty_invalid
    push hl
    pop iy
    ld l,(ix+8)
    ld h,(ix+9)
    push hl
    ld l,(ix+6)
    ld h,(ix+7)
    push hl
    ld l,(ix+4)
    ld h,(ix+5)
    push hl
    ld l,(ix+2)
    ld h,(ix+3)
    push hl
    call _pl_world_replace_tile
    pop de
    pop de
    pop de
    pop de
    ld a,l
    or a
    jr z,dirty_invalid
    inc (iy+DIRTY_REVISION)
    jr nz,dirty_check_resync
    inc (iy+DIRTY_REVISION+1)
dirty_check_resync:
    ld a,(iy+DIRTY_RESYNC)
    or a
    jr nz,dirty_resync
    ld b,(ix+4)
    ld c,(ix+6)
    ld a,(ix+0)
    call pl_world_ring_address_regs
    jr nc,dirty_nonresident
    ld d,b
    ld e,c
    push iy
    pop hl
    ld b,(iy+DIRTY_COUNT)
    ld a,b
    or a
    jr z,dirty_append
dirty_scan:
    ld a,(hl)
    inc hl
    cp e
    jr nz,dirty_scan_next
    ld a,(hl)
    cp d
    jr z,dirty_queued
dirty_scan_next:
    inc hl
    djnz dirty_scan
dirty_append:
    ld a,(iy+DIRTY_COUNT)
    cp 16
    jr z,dirty_overflow
    ld (hl),e
    inc hl
    ld (hl),d
    inc (iy+DIRTY_COUNT)
dirty_queued:
    ld hl,1
    jr dirty_return
dirty_overflow:
    ld (iy+DIRTY_RESYNC),1
dirty_resync:
    ld hl,3
    jr dirty_return
dirty_nonresident:
    ld hl,2
    jr dirty_return
dirty_invalid:
    ld hl,0
dirty_return:
    pop iy
    pop ix
    ret

_pl_pnt_dirty_flush:
    push ix
    push iy
    ld ix,6
    add ix,sp
    ld l,(ix+12)
    ld h,(ix+13)
    ld a,l
    or h
    jp z,flush_invalid
    push hl
    pop iy
    ld a,(iy+DIRTY_RESYNC)
    or a
    jp nz,flush_invalid
    ld a,(ix+2)
    or (ix+3)
    jp z,flush_invalid
    ld l,(ix+10)
    ld h,(ix+11)
    ld a,l
    or h
    jp z,flush_invalid
    ld a,(hl)
    inc hl
    or (hl)
    jp z,flush_invalid
    ld e,0
flush_next:
    ld a,(iy+DIRTY_COUNT)
    or a
    jr z,flush_done
    ld b,(iy+1)
    ld c,(iy+0)
    ld a,(ix+7)
    or a
    jr nz,flush_resident
    ld a,(ix+6)
    cp b
    jr z,flush_remove
flush_resident:
    ld a,(ix+8)
    call pl_world_ring_address_regs
    jr nc,flush_remove
    ld a,e
    cp (ix+4)
    jr nc,flush_done
    push de
    push ix
    push iy
    push hl
    call pl_world_tile_offset_regs
    ex de,hl
    ld l,(ix+10)
    ld h,(ix+11)
    ld a,(hl)
    inc hl
    ld h,(hl)
    ld l,a
    add hl,de
    ld l,(hl)
    ld h,0
    push hl
    ld l,(ix+0)
    ld h,(ix+1)
    push hl
    ld l,(ix+2)
    ld h,(ix+3)
    call flush_indirect
    pop de
    pop de
    pop de
    pop iy
    pop ix
    pop de
    inc e
flush_remove:
    dec (iy+DIRTY_COUNT)
    jr z,flush_done
    push de
    push iy
    pop de
    ld hl,2
    add hl,de
    ld a,(iy+DIRTY_COUNT)
    add a,a
    ld c,a
    ld b,0
    ldir
    pop de
    jr flush_next
flush_done:
    ld l,e
    ld h,0
    pop iy
    pop ix
    ret
flush_invalid:
    ld e,0
    jr flush_done
flush_indirect:
    jp (hl)
