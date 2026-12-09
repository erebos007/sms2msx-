; SMS background animation in the SCREEN 4 pattern and color planes.
SECTION CODE_6
PUBLIC _pl_bg_anim_init, _pl_bg_anim_tick, _pl_bg_anim_upload_vram
EXTERN _sms2msx_vdp_upload_ram_prepared

_pl_bg_anim_init:
    xor a
    ld (_pl_bg_anim_frame),a
    ld (bg_reverse),a
    ld (bg_delay),a
    ld (bg_upload_phase),a
    inc a
    ld (bg_counter),a
    ret

_pl_bg_anim_tick:
    ld hl,0
    ld a,(bg_delay)
    or a
    jr z,bg_tick_counter
    dec a
    ld (bg_delay),a
    ret
bg_tick_counter:
    ld de,bg_counter
    ld a,(de)
    dec a
    ld (de),a
    ret nz
    ld a,8
    ld (de),a
    ld hl,_pl_bg_anim_frame
    ld a,(bg_reverse)
    or a
    jr nz,bg_tick_reverse
    inc (hl)
    ld a,(hl)
    cp 5
    jr nz,bg_frame_changed
    ld a,1
    ld (bg_reverse),a
    ld (bg_delay),a
    jr bg_frame_changed
bg_tick_reverse:
    dec (hl)
    jr nz,bg_frame_changed
    xor a
    ld (bg_reverse),a
    ld a,18h
    ld (bg_delay),a
bg_frame_changed:
    ld hl,1
    ret

_pl_bg_anim_upload_vram:
    push ix
    push iy
    ld ix,6
    add ix,sp
    ld a,(bg_upload_phase)
    ld l,a
    ld h,0
    add hl,hl
    add hl,hl
    ld de,bg_upload_addresses
    add hl,de
    push hl
    pop iy
    bit 0,a
    jr nz,bg_colors
    ld e,(ix+2)
    ld d,(ix+3)
    jr bg_upload
bg_colors:
    ld e,(ix+0)
    ld d,(ix+1)
bg_upload:
    push de
    ld c,(iy+0)
    ld b,(iy+1)
    call bg_upload_32
    pop hl
    ld de,32
    add hl,de
    ex de,hl
    ld c,(iy+2)
    ld b,(iy+3)
    call bg_upload_32
    ld a,(bg_upload_phase)
    inc a
    cp 6
    jr c,bg_save_phase
    xor a
bg_save_phase:
    ld (bg_upload_phase),a
    pop iy
    pop ix
    ret
bg_upload_32:
    ld hl,0
    push hl
    push bc
    push de
    ld l,32
    push hl
    call _sms2msx_vdp_upload_ram_prepared
    pop de
    pop de
    pop de
    pop de
    ret

bg_upload_addresses:
    defw 2148h,22b0h,6148h,62b0h,2948h,2ab0h
    defw 6948h,6ab0h,3148h,32b0h,7148h,72b0h

SECTION bss_compiler
PUBLIC _pl_bg_anim_frame
_pl_bg_anim_frame: defb 0
bg_counter: defb 0
bg_reverse: defb 0
bg_delay: defb 0
bg_upload_phase: defb 0
