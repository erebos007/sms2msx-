; The SMS editor presents the 48 editable rows as two side-by-side panes.
EXTERN pl_frontend_192
SECTION CODE_14
PUBLIC pl_editor_run, pl_editor_poll, pl_editor_prepare, editor_erase_budget
EXTERN pl_editor_sram_available, pl_editor_sram_slot
EXTERN pl_editor_sram_load, pl_editor_sram_save
EXTERN banked_call, campaign_unpack, campaign_codes
EXTERN _level_world, pl_campaign_spawns, pl_campaign_bonuses, pl_campaign_anim
EXTERN wait_vblank, pl_read_jump_live, pl_frontend_unpack, title_rect, pl_psg_reset
EXTERN _sms2msx_vdp_set_palette, _sms2msx_vdp_blank, _sms2msx_vdp_unblank
EXTERN pl_editor_palette, pl_editor_tiles, pl_editor_cursor_tiles, pl_editor_toolbar
EXTERN pl_editor_digit_tiles
EXTERN sms2msx_vdp_write_address_regs, _sms2msx_vdp_set_vram_read_address
EXTERN pl_editor_menu_tiles, pl_editor_menu_cursor, pl_editor_menu_addresses

defc EDITOR_DRAFT = _level_world+3080
defc EDITOR_SLOT_VRAM = 85c0h
defc EDITOR_SLOT_SIZE = 448
defc EDITOR_SLOTS = 15

pl_editor_run:
    call pl_psg_reset
    ld a,5
    call 005fh
    di
    call _sms2msx_vdp_blank
    call banked_call
    defw pl_frontend_192,8
    ld hl,editor_registers
    ld bc,0899h
    otir
    ld hl,pl_editor_palette
    push hl
    ld hl,16
    push hl
    call _sms2msx_vdp_set_palette
    pop hl
    pop hl
    ld hl,pl_editor_toolbar
    ld de,192*128
    call pl_frontend_unpack
    call editor_init_map
    ld a,(editor_last_slot)
    call editor_restore_slot
    ld a,1
    ld (editor_save_slot),a
    ld (editor_load_slot),a
    xor a
    ld (editor_y),a
    ld (editor_menu),a
    ld (editor_previous_dir),a
    ld (editor_delay),a
    ld (editor_brush),a
    inc a
    ld (editor_x),a
    ld (editor_previous_b2),a
    call editor_draw_grid
    call editor_draw_cursor
    call editor_draw_counter
    call editor_draw_slots
    call _sms2msx_vdp_unblank
    ei
editor_release:
    call wait_vblank
    call pl_read_jump_live
    ld a,l
    or a
    jr nz,editor_release

pl_editor_poll:
    call wait_vblank
    call editor_b2_edge
    jp c,editor_toggle
    ld a,(editor_menu)
    or a
    jp nz,editor_menu_step
    call editor_direction
    call editor_repeat
    call nz,editor_move
    call pl_read_jump_live
    ld a,l
    or a
    call nz,editor_paint
    jr pl_editor_poll

editor_move:
    ld hl,(editor_x)
    push hl
    cp 1
    jr z,editor_up
    cp 5
    jr z,editor_down
    cp 7
    jr z,editor_left
    ld a,l
    and 15
    cp 14
    jr z,editor_move_done
    inc l
    jr editor_move_done
editor_left:
    ld a,l
    and 15
    cp 1
    jr z,editor_move_done
    dec l
    jr editor_move_done
editor_up:
    ld a,h
    or a
    jr z,editor_previous_pane
    dec h
    jr editor_move_done
editor_previous_pane:
    bit 4,l
    jr z,editor_move_done
    res 4,l
    ld h,23
    jr editor_move_done
editor_down:
    ld a,h
    cp 23
    jr z,editor_next_pane
    inc h
    jr editor_move_done
editor_next_pane:
    bit 4,l
    jr nz,editor_move_done
    set 4,l
    ld h,0
editor_move_done:
    pop de
    ld a,h
    cp d
    jr nz,editor_move_publish
    ld a,l
    cp e
    ret z
editor_move_publish:
    di
    ld (editor_next_xy),hl
    ex de,hl
    call editor_draw_cell
    ld hl,(editor_next_xy)
    ld (editor_x),hl
    call editor_draw_cursor
    ei
    ret

editor_paint:
    ld hl,(editor_x)
    call editor_cell
    ld a,(editor_brush)
    cp 8
    jr nz,editor_brush_ready
    ld a,10
editor_brush_ready:
    cp c
    ret z
    ld d,a
    cp 10
    jr nz,editor_refill_check
    ld a,(editor_erase_budget)
    or a
    ret z
    dec a
    jr editor_budget_changed
editor_refill_check:
    ld a,c
    cp 10
    jr nz,editor_budget_same
    ld a,(editor_erase_budget)
    inc a
editor_budget_changed:
    ld (editor_erase_budget),a
editor_budget_same:
    ld c,d
    ld a,(hl)
    bit 0,b
    jr nz,editor_replace_low
    and 0fh
    rlc c
    rlc c
    rlc c
    rlc c
    jr editor_apply_brush
editor_replace_low:
    and 0f0h
editor_apply_brush:
    or c
    ld (hl),a
    di
    call editor_draw_cursor
    call editor_draw_counter
    ei
    ret

editor_toggle:
    ld a,(editor_menu)
    or a
    jr z,editor_open_menu
    ld a,(editor_choice)
    cp 9
    jr z,editor_save
    cp 10
    jr z,editor_load
    cp 11
    jp z,editor_exit
    ld (editor_brush),a
    jr editor_close_menu
editor_open_menu:
    xor a
    ld (editor_previous_dir),a
    ld a,1
    ld (editor_menu),a
    ld a,(editor_brush)
    ld (editor_choice),a
    di
    call editor_draw_menu_cursor
    ld a,32
    call editor_scroll
    ei
    jp pl_editor_poll
editor_close_menu:
    di
    ld a,(editor_choice)
    call editor_erase_menu_cursor
    xor a
    ld (editor_menu),a
    ld (editor_previous_dir),a
    call editor_scroll
    ei
    jp pl_editor_poll
editor_save:
    ld hl,EDITOR_DRAFT
    ld de,campaign_codes
    ld bc,440
    ldir
    ld a,(editor_save_slot)
    ld (editor_last_slot),a
    ld (pl_editor_sram_slot),a
    ld a,(pl_editor_sram_available)
    or a
    jr z,editor_save_vram
    call banked_call
    defw pl_editor_sram_save,15
    ret
editor_save_vram:
    ld a,(editor_last_slot)
    call editor_slot_address
    ld (hl),1
    di
    xor a
    call sms2msx_vdp_write_address_regs
    ld hl,campaign_codes
    ld bc,0098h
    otir
    ld b,184
    otir
    ld a,(editor_erase_budget)
    out (98h),a
    ei
    ld l,1
    ret
editor_load:
    ld a,(editor_load_slot)
    call editor_restore_slot
    di
    call _sms2msx_vdp_blank
    call editor_draw_grid
    call editor_draw_cursor
    call editor_draw_counter
    call _sms2msx_vdp_unblank
    jr editor_close_menu
editor_exit:
    ld l,0
    ret

editor_menu_step:
    call editor_direction
    ld b,a
    ld a,(editor_previous_dir)
    cp b
    ld a,b
    ld (editor_previous_dir),a
    jp z,pl_editor_poll
    ld c,a
    ld a,(editor_choice)
    ld b,a
    ld a,c
    cp 3
    jr z,editor_menu_right
    cp 7
    jr z,editor_menu_left
    jp editor_menu_slot
editor_menu_left:
    ld a,b
    dec a
    cp 0ffh
    jr nz,editor_menu_update
    ld a,11
    jr editor_menu_update
editor_menu_right:
    ld a,b
    inc a
    cp 12
    jr c,editor_menu_update
    xor a
editor_menu_update:
    push af
    di
    ld a,b
    call editor_erase_menu_cursor
    pop af
    ld (editor_choice),a
    call editor_draw_menu_cursor
    ei
    jp pl_editor_poll

editor_menu_slot:
    cp 1
    ld c,1
    jr z,editor_slot_button
    cp 5
    jp nz,pl_editor_poll
    ld c,255
editor_slot_button:
    ld a,b
    ld hl,editor_save_slot
    cp 9
    jr z,editor_slot_step
    ld hl,editor_load_slot
    cp 10
    jp nz,pl_editor_poll
editor_slot_step:
    ld a,(hl)
    add a,c
    jr nz,editor_slot_upper
    ld a,EDITOR_SLOTS
editor_slot_upper:
    cp EDITOR_SLOTS+1
    jr c,editor_slot_commit
    ld a,1
editor_slot_commit:
    ld (hl),a
    di
    call editor_draw_slots
    ei
    jp pl_editor_poll

editor_erase_menu_cursor:
    ld hl,pl_editor_menu_tiles
    jr editor_menu_tile
editor_draw_menu_cursor:
    ld a,(editor_choice)
    ld hl,pl_editor_menu_cursor
editor_menu_tile:
    push af
    call editor_tile_address
    pop af
    push hl
    add a,a
    ld e,a
    ld d,0
    ld hl,pl_editor_menu_addresses
    add hl,de
    ld e,(hl)
    inc hl
    ld d,(hl)
    pop hl
    ld bc,0804h
    jp title_rect

editor_draw_grid:
    ld hl,0
editor_draw_row:
    push hl
    ld l,0
editor_draw_column:
    push hl
    call editor_draw_cell
    pop hl
    inc l
    ld a,l
    cp 32
    jr nz,editor_draw_column
    pop hl
    inc h
    ld a,h
    cp 24
    jr nz,editor_draw_row
    ret

editor_draw_cursor:
    ld hl,(editor_x)
    ld de,pl_editor_cursor_tiles
    jr editor_tile
editor_draw_cell:
    ld de,pl_editor_tiles
editor_tile:
    push de
    push hl
    call editor_cell
    ld a,c
    pop de
    pop hl
    push de
    call editor_tile_address
    pop de
    ld a,d
    add a,a
    add a,a
    ld d,a
    ld a,e
    add a,a
    add a,a
    ld e,a
    ld bc,0804h
    jp title_rect

editor_tile_address:
    ld e,a
    ld d,0
    sla e
    sla e
    sla e
    sla e
    rl d
    sla e
    rl d
    add hl,de
    ret

; H = display row, L = display column. Output packed byte address in HL,
; selected nibble in C, and column parity in B.
editor_cell:
    ld a,l
    and 15
    ld b,a
    bit 4,l
    ld a,h
    jr z,editor_cell_row
    add a,24
editor_cell_row:
    add a,6
    ld l,a
    ld h,0
    add hl,hl
    add hl,hl
    add hl,hl
    ld a,b
    srl a
    ld e,a
    ld d,0
    add hl,de
    ld de,EDITOR_DRAFT
    add hl,de
    ld a,(hl)
    bit 0,b
    jr nz,editor_cell_low
    rrca
    rrca
    rrca
    rrca
editor_cell_low:
    and 15
    ld c,a
    ret

editor_init_map:
    ld a,5
    ld (editor_erase_budget),a
    ld hl,EDITOR_DRAFT
    ld b,55
editor_init_row:
    ld a,10h
    ld (hl),a
    inc hl
    ld c,6
    xor a
editor_init_interior:
    ld (hl),a
    inc hl
    dec c
    jr nz,editor_init_interior
    ld (hl),1
    inc hl
    djnz editor_init_row
    ld hl,EDITOR_DRAFT+40
    call editor_fill_floor
    ld hl,EDITOR_DRAFT+432
editor_fill_floor:
    ld b,8
editor_floor_cell:
    ld (hl),11h
    inc hl
    djnz editor_floor_cell
    ret

editor_restore_slot:
    or a
    ret z
    ld (pl_editor_sram_slot),a
    ld a,(pl_editor_sram_available)
    or a
    jr z,editor_restore_vram
    call banked_call
    defw pl_editor_sram_load,15
    di
    ld a,l
    or a
    ret z
    ld a,(pl_editor_sram_slot)
    ld (editor_last_slot),a
    ret
editor_restore_vram:
    ld a,(pl_editor_sram_slot)
    push af
    call editor_slot_address
    ld a,(hl)
    or a
    jr z,editor_empty_slot
    pop af
    ld (editor_last_slot),a
    di
    ld hl,0
    push hl
    push de
    call _sms2msx_vdp_set_vram_read_address
    pop hl
    pop hl
    ld hl,EDITOR_DRAFT
    ld bc,0098h
    inir
    ld b,184
    inir
    in a,(98h)
    ld (editor_erase_budget),a
    ret
editor_empty_slot:
    pop af
    ret

; Externally visible slot numbers are 1..15. Each record is 440 map
; bytes plus the remaining erase budget. DE is VRAM, HL the validity flag.
editor_slot_address:
    dec a
    ld l,a
    ld h,0
    ld de,editor_slot_valid
    add hl,de
    push hl
    ld hl,EDITOR_SLOT_VRAM
    ld de,EDITOR_SLOT_SIZE
    or a
    jr z,editor_slot_address_ready
    ld b,a
editor_slot_address_next:
    add hl,de
    djnz editor_slot_address_next
editor_slot_address_ready:
    ex de,hl
    pop hl
    ret

editor_draw_slots:
    ld a,(editor_save_slot)
    ld de,216*128+40
    call editor_draw_slot_number
    ld a,(editor_load_slot)
    ld de,216*128+80
editor_draw_slot_number:
    ld b,0
    cp 10
    jr c,editor_draw_slot_digits
    sub 10
    inc b
editor_draw_slot_digits:
    push af
    push de
    ld a,b
    call editor_draw_digit
    pop de
    inc de
    inc de
    inc de
    inc de
    pop af
    jr editor_draw_digit

editor_draw_counter:
    ld a,(editor_erase_budget)
    ld de,208*128+116
editor_draw_digit:
    push de
    ld hl,pl_editor_digit_tiles
    call editor_tile_address
    pop de
    ld bc,0804h
    jp title_rect

editor_direction:
    xor a
    call 00d5h
    or a
    ret nz
    ld a,1
    jp 00d5h
editor_repeat:
    ld b,a
    ld a,(editor_previous_dir)
    cp b
    ld a,b
    ld (editor_previous_dir),a
    jr nz,editor_repeat_reset
    or a
    ret z
    ld hl,editor_delay
    dec (hl)
    jr z,editor_repeat_reset
    xor a
    ret
editor_repeat_reset:
    ld hl,editor_delay
    ld (hl),5
    and 7
    bit 0,a
    ret nz
    xor a
    ret

editor_b2_edge:
    ld a,4                    ; SNSMAT: N is row 4, bit 3.
    call 0141h
    bit 3,a
    jr z,editor_b2_down
    ld a,3
    call 00d8h
    or a
    jr nz,editor_b2_down
    ld a,4
    call 00d8h
    or a
    jr nz,editor_b2_down
    ld (editor_previous_b2),a
    ret
editor_b2_down:
    ld a,(editor_previous_b2)
    or a
    ret nz
    inc a
    ld (editor_previous_b2),a
    scf
    ret

editor_scroll:
    out (99h),a
    ld a,97h
    out (99h),a
    ret

pl_editor_prepare:
    ld a,0ffh
    ld (pl_campaign_spawns),a
    ld (pl_campaign_bonuses),a
    xor a
    ld (pl_campaign_anim),a
    call editor_anim_positions
    call banked_call
    defw campaign_unpack,3
    ret

; Brush 7 restores the same animated macrocell as native rounds.
editor_anim_positions:
    ld ix,campaign_codes
    ld iy,pl_campaign_anim+1
    ld hl,0
    ld b,55
editor_anim_row:
    push bc
    ld bc,0800h
editor_anim_pair:
    ld a,(ix+0)
    and 0f0h
    cp 70h
    call z,editor_anim_append
    ld a,c
    add a,16
    ld c,a
    ld a,(ix+0)
    inc ix
    and 0fh
    cp 7
    call z,editor_anim_append
    ld a,c
    add a,16
    ld c,a
    djnz editor_anim_pair
    ld de,16
    add hl,de
    pop bc
    djnz editor_anim_row
    ret

editor_anim_append:
    ld a,(pl_campaign_anim)
    cp 21
    ret nc
    inc a
    ld (pl_campaign_anim),a
    ld (iy+0),l
    ld (iy+1),h
    ld (iy+2),c
    inc iy
    inc iy
    inc iy
    ret

editor_registers:
    defb 1fh,82h,0,97h,0,87h,2ah,88h

SECTION bss_compiler
editor_x: defb 0
editor_y: defb 0
editor_next_xy: defw 0
editor_previous_dir: defb 0
editor_delay: defb 0
editor_previous_b2: defb 0
editor_menu: defb 0
editor_brush: defb 0
editor_choice: defb 0
editor_erase_budget: defb 0
editor_slot_valid: defs EDITOR_SLOTS
editor_save_slot: defb 0
editor_load_slot: defb 0
editor_last_slot: defb 0
