; Ending_Sequence from SMS bank 1. Scene data comes from SMS bank 3.
SECTION code_compiler
PUBLIC pl_finale_start
EXTERN banked_call
pl_finale_start:
    call banked_call
    defw pl_finale_run,31
    ret

SECTION CODE_31
PUBLIC pl_finale_run, pl_finale_flight, pl_finale_last_screen
EXTERN pl_psg_reset, pl_psg_request, wait_vblank, title_rect
EXTERN _sms2msx_vdp_set_palette, _sms2msx_vdp_blank, _sms2msx_vdp_unblank
EXTERN sms2msx_vdp_write_address_regs
EXTERN pl_final_first, pl_final_palette, pl_final_patch_a, pl_final_patch_b
EXTERN pl_final_patterns, pl_final_colors, pl_final_sprite_count
EXTERN pl_final_last, pl_final_last_palette, pl_final_backdrop, pl_final_last_backdrop

pl_finale_run:
    call pl_psg_reset
    di
    call _sms2msx_vdp_blank
    ld hl,finale_registers
    ld bc,0c99h
    otir
    ld a,pl_final_backdrop
    ld hl,pl_final_palette
    call finale_set_palette
    ld hl,pl_final_first
    call finale_unpack
    ld hl,pl_final_patterns
    ld de,0a000h
    call finale_vram_address
    ld bc,(pl_final_sprite_count*8)*256+98h
    otir
    ld hl,pl_final_colors
    ld de,0a800h
    call finale_vram_address
    ld bc,(pl_final_sprite_count*16)*256+98h
    otir
    call finale_hide_sprite
    call wait_vblank
    di
    call _sms2msx_vdp_unblank
    ei
    ld b,32
    call finale_wait
    ld a,93h
    call pl_psg_request
    ld hl,0fcdch              ; raw SAT Y = -4, X = E0h - 4.
    ld (finale_position),hl
    ld b,64
pl_finale_flight:
    push bc
    di
    call finale_draw_sprite
    ei
    call wait_vblank
    ld hl,(finale_position)
    dec l
    dec l
    dec l
    inc h
    inc h
    ld (finale_position),hl
    pop bc
    djnz pl_finale_flight
    di
    call finale_hide_sprite
    ei
    ld b,32
    call finale_wait
    ld hl,pl_final_patch_a
    call finale_patch
    ld b,8
    call finale_wait
    ld hl,pl_final_patch_b
    call finale_patch
    ld b,128
    call finale_wait

pl_finale_last_screen:
    di
    call _sms2msx_vdp_blank
    call finale_load_last
    call wait_vblank
    di
    call _sms2msx_vdp_unblank
    ei
    ld b,192
    call finale_wait
    di
    call _sms2msx_vdp_blank
    ei
    ret

finale_wait:
    call wait_vblank
    djnz finale_wait
    ret

finale_patch:
    di
    ld de,104*128+80
    ld bc,2010h
    call title_rect
    ei
    ret

finale_draw_sprite:
    ld de,0ab80h
    call finale_vram_address
    ld hl,(finale_position)
    ld b,pl_final_sprite_count
    ld c,0
finale_sprite_layer:
    ld a,h
    out (98h),a
    ld a,l
    out (98h),a
    ld a,c
    out (98h),a
    xor a
    out (98h),a
    inc c
    djnz finale_sprite_layer
    jr finale_sprite_end

finale_hide_sprite:
    ld de,0ab80h
    call finale_vram_address
finale_sprite_end:
    ld a,0d8h
    out (98h),a
    ret

finale_registers:
    defb 1fh,82h,0,97h,57h,85h,14h,86h,1,8bh,28h,88h

finale_load_last:
    ld a,pl_final_last_backdrop
    ld hl,pl_final_last_palette
    call finale_set_palette
    ld hl,pl_final_last
    jp finale_unpack

finale_set_palette:
    out (99h),a
    ld a,87h
    out (99h),a
    push hl
    ld hl,16
    push hl
    call _sms2msx_vdp_set_palette
    pop hl
    pop hl
    ret

finale_unpack:
    ld de,0
    call finale_vram_address
    ld c,98h
finale_next_run:
    ld a,(hl)
    inc hl
    or a
    ret z
    jp m,finale_repeat
    ld b,a
    otir
    jr finale_next_run
finale_repeat:
    and 7fh
    ld b,a
    ld a,(hl)
    inc hl
finale_repeat_byte:
    out (98h),a
    djnz finale_repeat_byte
    jr finale_next_run

finale_vram_address:
    xor a
    jp sms2msx_vdp_write_address_regs

SECTION bss_compiler
finale_position: defw 0
