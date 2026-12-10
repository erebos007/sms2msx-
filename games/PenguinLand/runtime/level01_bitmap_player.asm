; SCREEN 5 player on two display pages. Page 3 holds the clean ring.
SECTION code_compiler
PUBLIC pl_bitmap_actor_init, pl_bitmap_begin_frame, pl_bitmap_before_frame, pl_bitmap_offer_player
PUBLIC pl_bitmap_draw_clock, pl_bitmap_draw_player, pl_bitmap_next_page, pl_bitmap_commit_page, pl_bitmap_wait_command, pl_bitmap_clone_tiles
EXTERN banked_call, pl_bitmap_pose_rects, _penguin
EXTERN wanted, _pl_round_time_fp, _pl_ending_active
EXTERN pl_campaign_anim, pl_editor_active
EXTERN _pl_round_number, _pl_bg_anim_frame, pl_bitmap_anim_level1, pl_bitmap_anim_level2

; The caller holds DI. Leave status register 0 selected for the BIOS.
pl_bitmap_wait_command:
    ld a,2
    out (99h),a
    ld a,8fh
    out (99h),a
bitmap_busy:
    in a,(99h)
    rrca
    jr c,bitmap_busy
    xor a
    out (99h),a
    ld a,8fh
    out (99h),a
    ret

bitmap_command:
    call pl_bitmap_wait_command
    ld a,32
    out (99h),a
    ld a,91h
    out (99h),a
    ld bc,0f9bh
    otir
    ret

; A = tile count, DE = packed VRAM address on page 0.
; The CPU has already written the updated pixels to the clean ring.
pl_bitmap_clone_tiles:
    ld l,a
    ld h,0
    add hl,hl
    add hl,hl
    add hl,hl
    ld (tiles_w),hl
    ld a,e
    and 7fh
    add a,a
    ld (tiles_x),a
    ld (tiles_dx),a
    sla e
    rl d
    ld a,d
    ld (tiles_y),a
    ld (tiles_dy),a
    xor a
    ld (tiles_dy+1),a
    ld hl,tiles_x
    call bitmap_command
    ld a,2
    ld (tiles_dy+1),a
    ld hl,tiles_x
    jp bitmap_command

pl_bitmap_actor_init:
    xor a
    ld (clock_pages),a
    ld (clock_pages+2),a
    ld (bitmap_old),a
    ld (bitmap_old+5),a
    ld (bitmap_visible),a
    ld (bitmap_valid),a
    ld (bitmap_drawn),a
    inc a
    ld (bitmap_defer_draw),a
    ld hl,copy_to_clean
    call bitmap_command
    ld hl,copy_to_page2
    call bitmap_command
    call pl_bitmap_wait_command
    call banked_call
    defw bitmap_poses_upload,6
    ret

copy_to_clean:
    defw 0,0,0,768,256,256
    defb 0,0,0d0h
copy_to_page2:
    defw 0,0,0,512,256,256
    defb 0,0,0d0h

bitmap_record:
    ld hl,bitmap_old+5
    ld a,(bitmap_visible)
    or a
    ret z
    ld hl,bitmap_old
    ret

pl_bitmap_before_frame:
    ld (bitmap_defer_draw),a
    ret

pl_bitmap_begin_frame:
    call restore_clock
    xor a
    ld (bitmap_valid),a
    ld (bitmap_drawn),a
    call draw_animated_terrain
    call bitmap_record
    ld a,(hl)
    or a
    ret z
    inc hl
    ld a,(hl)
    ld (restore_x),a
    ld (restore_dx),a
    inc hl
    ld a,(hl)
    ld (restore_y),a
    ld (restore_dy),a
    inc hl
    ld a,(hl)
    ld (restore_w),a
    inc hl
    ld a,(hl)
    ld (restore_h),a
    ld a,(bitmap_visible)
    xor 2
    ld (restore_dy+1),a
    ld hl,restore_x
    di
    call bitmap_command
    ei
    ret

; A = pose index. Carry means the bitmap renderer owns this pose.
pl_bitmap_offer_player:
    ld l,a
    ld h,0
    add hl,hl
    add hl,hl
    ld bc,pl_bitmap_pose_rects
    add hl,bc
    ld b,a
    and 7
    rrca
    rrca
    rrca
    add a,(hl)
    ld (draw_x),a
    ld a,(_penguin+1)
    add a,(hl)
    jr c,bitmap_fallback
    sub 4
    jr c,bitmap_fallback
    ld (draw_dx),a
    inc hl
    ld a,b
    and 38h
    add a,a
    add a,a
    ld e,a
    ld d,0
    ld a,(hl)
    add a,e
    ld e,a
    ex de,hl
    ld bc,352
    add hl,bc
    ld (draw_y),hl
    ex de,hl
    ld a,(_penguin+5)
    add a,(hl)
    sub 8
    ld (draw_dy),a
    inc hl
    ld a,(hl)
    ld (draw_w),a
    ld e,a
    ld a,(draw_dx)
    add a,e
    jr c,bitmap_fallback
    cp 255
    jr nc,bitmap_fallback
    inc hl
    ld a,(hl)
    ld (draw_h),a
    ld e,a
    ld a,(draw_dy)
    add a,e
    jr c,bitmap_fallback
    ld a,1
    ld (bitmap_valid),a
    ; With no terrain to upload, overlap LMMM with the remaining SAT work.
    ld a,(bitmap_defer_draw)
    or a
    call z,pl_bitmap_draw_player
    scf
    ret
bitmap_fallback:
    or a
    ret

pl_bitmap_draw_player:
    ld a,(bitmap_drawn)
    or a
    ret nz
    inc a
    ld (bitmap_drawn),a
    call draw_animated_terrain
    call bitmap_record
    ld a,(bitmap_valid)
    ld (hl),a
    or a
    ret z
    inc hl
    ld a,(draw_dx)
    and 0feh
    ld (hl),a
    inc hl
    ld a,(draw_dy)
    ld (hl),a
    inc hl
    ld a,(draw_dx)
    and 1
    ld b,a
    ld a,(draw_w)
    add a,b
    inc a
    and 0feh
    ld (hl),a
    inc hl
    ld a,(draw_h)
    ld (hl),a
    ld a,(bitmap_visible)
    xor 2
    ld (draw_dy+1),a
    ld hl,draw_x
    di
    call bitmap_command
    ei
    ret

; Paint the visible part of each animated macrocell onto the hidden page
; after terrain transfers and before the player blit. The clean ring remains
; the source for restores; every exposed animated pixel is repainted here.
draw_animated_terrain:
    ld a,(_pl_ending_active)
    or a
    ret nz
    push ix
    ld ix,pl_campaign_anim
    ld a,(pl_editor_active)
    or a
    jr nz,anim_positions
    ld a,(_pl_round_number)
    cp 2
    ld ix,pl_bitmap_anim_level1
    jr c,anim_positions
    ld ix,pl_bitmap_anim_level2
    jr z,anim_positions
    ld ix,pl_campaign_anim
anim_positions:
    ld b,(ix+0)
    inc ix
    ld a,b
    or a
    jr z,anim_done
    ld a,(_pl_bg_anim_frame)
    rlca
    rlca
    rlca
    rlca
    add a,128
    ld (anim_sx),a
    ld a,(bitmap_visible)
    xor 2
    ld (anim_dy+1),a
anim_next:
    push bc
    ld l,(ix+0)
    ld h,(ix+1)
    ld de,(wanted)
    or a
    sbc hl,de
    ld a,h
    or a
    jr z,anim_from_top
    inc a
    jr nz,anim_skip
    ld a,l
    cp 241
    jr c,anim_skip
    neg
    ld c,a
    ld a,(wanted)
    ld (anim_dy),a
    ld a,16
    sub c
    jr anim_blit
anim_from_top:
    ld a,l
    cp 192
    jr nc,anim_skip
    ld a,(ix+0)
    ld (anim_dy),a
    ld c,0
    ld a,192
    sub l
    cp 16
    jr c,anim_blit
    ld a,16
anim_blit:
    ld (anim_h),a
    ld a,c
    add a,240
    ld (anim_sy),a
    ld a,(ix+2)
    ld (anim_dx),a
    ld hl,anim_sx
    di
    call bitmap_command
    ei
anim_skip:
    inc ix
    inc ix
    inc ix
    pop bc
    djnz anim_next
anim_done:
    pop ix
    ret

; SMS raw SAT Y is 183. The pixels start at screen Y=184.
pl_bitmap_draw_clock:
    ld a,(_pl_ending_active)
    or a
    ret nz
    push ix
    call clock_page_record
    ld (hl),1
    inc hl
    ld a,(wanted)
    add a,184
    ld (hl),a
    ld ix,clock_draw
    ld (ix+6),a
    ld (ix+7),b
    ld (ix+0),128
    ld (ix+4),176
    ld (ix+8),32
    di
    call clock_ring_blit
    ld (ix+8),8
    ld a,(_pl_round_time_fp+1)
    cp 100
    jr c,clock_decimal
    ld a,99
clock_decimal:
    ld b,0
clock_tens:
    cp 10
    jr c,clock_digits
    sub 10
    inc b
    jr clock_tens
clock_digits:
    push af
    ld a,b
    ld (ix+4),216
    call clock_digit
    pop af
    ld (ix+4),224
    call clock_digit
    ei
    pop ix
    ret

clock_digit:
    add a,a
    add a,a
    add a,a
    add a,160
    ld (ix+0),a
    jr clock_ring_blit

restore_clock:
    call clock_page_record
    ld a,(hl)
    or a
    ret z
    ld (hl),0
    inc hl
    ld a,(hl)
    push ix
    ld ix,clock_restore
    ld (ix+2),a
    ld (ix+6),a
    ld (ix+7),b
    di
    call clock_ring_blit
    ei
    pop ix
    ret

clock_page_record:
    ld a,(bitmap_visible)
    xor 2
    ld b,a
    ld hl,clock_pages
    or a
    ret z
    inc hl
    inc hl
    ret

; Preserve the packet's rows across glyphs. Split at the circular page edge.
clock_ring_blit:
    ld (ix+10),8
    ld a,(ix+6)
    cp 249
    jr c,clock_send
    neg
    ld (ix+10),a
    ld d,(ix+2)
    ld e,(ix+6)
    push de
    push af
    call clock_send
    pop af
    add a,(ix+2)
    ld (ix+2),a
    ld (ix+6),0
    ld a,8
    sub (ix+10)
    ld (ix+10),a
    call clock_send
    pop de
    ld (ix+2),d
    ld (ix+6),e
    ret

clock_send:
    push ix
    pop hl
    jp bitmap_command

; E = R#2 value for the hidden bitmap page.
pl_bitmap_next_page:
    ld a,(bitmap_visible)
    xor 2
    rrca
    rrca
    rrca
    or 1fh
    ld e,a
    ret

pl_bitmap_commit_page:
    ld a,(bitmap_visible)
    xor 2
    ld (bitmap_visible),a
    ret
SECTION data_compiler
anim_sx: defw 128
anim_sy: defw 496
anim_dx: defw 0
anim_dy: defw 0
    defw 16
anim_h: defw 16
    defb 0,0,0d0h

clock_draw:
    defw 128,480,176,0,32,8
    defb 0,0,98h
clock_restore:
    defw 176,768,176,0,56,8
    defb 0,0,0d0h
tiles_x: defw 0
tiles_y: defw 768
tiles_dx: defw 0
tiles_dy: defw 0
tiles_w: defw 0
    defw 8
    defb 0,0,0d0h
restore_x: defw 0
restore_y: defw 768
restore_dx: defw 0
restore_dy: defw 0
restore_w: defw 0
restore_h: defw 0
    defb 0,0,0d0h
draw_x: defw 0
draw_y: defw 0
draw_dx: defw 0
draw_dy: defw 0
draw_w: defw 0
draw_h: defw 0
    defb 0,0,98h

SECTION bss_compiler
clock_pages: defs 4
bitmap_old: defs 10
bitmap_visible: defs 1
bitmap_valid: defs 1
bitmap_drawn: defs 1
bitmap_defer_draw: defs 1

SECTION CODE_6
EXTERN sms2msx_vdp_write_address_regs, pl_bitmap_pose_stream

bitmap_poses_upload:
    xor a
    ld de,0b000h
    call sms2msx_vdp_write_address_regs
    ld hl,pl_bitmap_pose_stream
    ld c,98h
pose_run:
    ld a,(hl)
    inc hl
    or a
    ret z
    ld b,a
    jp m,pose_zero_run
    otir
    jr pose_run
pose_zero_run:
    res 7,b
    xor a
pose_zero:
    out (98h),a
    djnz pose_zero
    jr pose_run
