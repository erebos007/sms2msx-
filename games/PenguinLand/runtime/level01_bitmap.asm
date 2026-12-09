; SCREEN 5 background output. Use the same 256-line physical ring
; and sprite tables. A PNT tile becomes eight packed bitmap rows.
SECTION code_compiler
PUBLIC pl_bitmap_init, pl_bitmap_transfer
EXTERN banked_call, bitmap_ring_init, bitmap_write_pending, pl_video_option, pl_bitmap_actor_init

pl_bitmap_init:
    di
    in a,(99h)
    ld a,6
    out (99h),a
    ld a,80h
    out (99h),a
    ld a,1fh
    out (99h),a
    ld a,82h
    out (99h),a
    ld a,8
    out (99h),a
    ld a,88h
    out (99h),a
    call banked_call
    defw bitmap_ring_init,1
    ld a,pl_video_option
    cp 6
    call z,pl_bitmap_actor_init
    ei
    ret

pl_bitmap_transfer:
    call banked_call
    defw bitmap_write_pending,1
    xor a
    ld (present_size),a
    ret

SECTION CODE_1
PUBLIC bitmap_ring_init, bitmap_write_pending
EXTERN _level_world, pl_bitmap_tiles, present_address, present_bytes, present_size
EXTERN sms2msx_vdp_write_address_regs, pl_bitmap_clone_tiles

bitmap_ring_init:
    xor a
    ld (mirror_updates),a
    ld hl,8000h
    ld (bitmap_name),hl
    ld hl,_level_world
    ld (bitmap_source),hl
    ld a,32
    ld (bitmap_count),a
    ld b,32
next_init_row:
    push bc
    call bitmap_write
    ld hl,(bitmap_name)
    ld de,32
    add hl,de
    ld (bitmap_name),hl
    ld hl,(bitmap_source)
    add hl,de
    ld (bitmap_source),hl
    pop bc
    djnz next_init_row
    ld a,pl_video_option
    cp 6
    ret nz
    ld a,1
    ld (mirror_updates),a
    ret

bitmap_write_pending:
    ld a,(present_size)
    or a
    ret z
    ld (bitmap_count),a
    ld hl,(present_address)
    ld (bitmap_name),hl
    ld hl,(present_bytes)
    ld (bitmap_source),hl

bitmap_write:
    ld hl,(bitmap_name)
    ld a,l
    and 31
    add a,a
    add a,a
    ld c,a
    ld a,l
    and 0e0h
    ld l,a
    res 7,h
    add hl,hl
    add hl,hl
    add hl,hl
    add hl,hl
    add hl,hl
    ld l,c
    ld (bitmap_vram),hl
    ld (bitmap_origin),hl
    xor a
    ld (bitmap_scan),a
next_scanline:
    ld hl,(bitmap_source)
    ld de,bitmap_line
    ld a,(bitmap_count)
    ld b,a
next_tile:
    push hl
    push bc
    ld a,(hl)
    ld l,a
    ld h,0
    add hl,hl
    add hl,hl
    add hl,hl
    add hl,hl
    add hl,hl
    ld a,(bitmap_scan)
    ld c,a
    ld b,0
    add hl,bc
    ld bc,pl_bitmap_tiles
    add hl,bc
    ldi
    ldi
    ldi
    ldi
    pop bc
    pop hl
    inc hl
    djnz next_tile
    ld de,(bitmap_vram)
    ld a,(mirror_updates)
    or a
    jr z,write_scanline
    set 7,d
write_scanline:
    call write_bitmap_line
    ld hl,(bitmap_vram)
    ld de,128
    add hl,de
    ld (bitmap_vram),hl
    ld a,(bitmap_scan)
    add a,4
    ld (bitmap_scan),a
    cp 32
    jr nz,next_scanline
    ld a,(mirror_updates)
    or a
    ret z
    ld a,(bitmap_count)
    ld de,(bitmap_origin)
    jp pl_bitmap_clone_tiles

write_bitmap_line:
    call sms2msx_vdp_write_address_regs
    ld a,(bitmap_count)
    add a,a
    add a,a
    ld b,a
    ld hl,bitmap_line
    ld c,98h
    otir
    ret

SECTION bss_compiler
bitmap_name: defs 2
bitmap_source: defs 2
bitmap_vram: defs 2
bitmap_origin: defs 2
bitmap_count: defs 1
bitmap_scan: defs 1
bitmap_line: defs 128
mirror_updates: defs 1
