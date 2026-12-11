; V9938 port primitives for the playable cartridge. The caller owns
; interrupt exclusion for multi-byte control-port transactions.
SECTION code_compiler
PUBLIC _sms2msx_vdp_write_register, _sms2msx_vdp_read_status
PUBLIC _sms2msx_vdp_set_vram_write_address, _sms2msx_vdp_set_vram_read_address
PUBLIC _sms2msx_vdp_write_vram_byte, _sms2msx_vdp_read_vram_byte
PUBLIC _sms2msx_vdp_blank, _sms2msx_vdp_unblank, _sms2msx_vdp_set_palette
PUBLIC sms2msx_vdp_write_address_regs

_sms2msx_vdp_write_register:
    ld hl,2
    add hl,sp
    ld a,(hl)
    out (99h),a
    inc hl
    inc hl
    ld a,(hl)
    and 3fh
    or 80h
    out (99h),a
    ret

_sms2msx_vdp_read_status:
    ld hl,2
    add hl,sp
    ld a,(hl)
    and 0fh
    out (99h),a
    ld a,8fh
    out (99h),a
    in a,(99h)
    ld l,a
    ld h,0
    ret

_sms2msx_vdp_set_vram_write_address:
    ld c,40h
    jr vram_address
_sms2msx_vdp_set_vram_read_address:
    ld c,0
vram_address:
    ld hl,2
    add hl,sp
    ld e,(hl)
    inc hl
    ld d,(hl)
    inc hl
    ld a,(hl)
    jr vram_address_regs

; A = high address byte, DE = low word. Use write mode.
sms2msx_vdp_write_address_regs:
    ld c,40h
vram_address_regs:
    and 1
    rlca
    rlca
    ld b,a
    ld a,d
    rlca
    rlca
    and 3
    or b
    out (99h),a
    ld a,8eh
    out (99h),a
    ld a,e
    out (99h),a
    ld a,d
    and 3fh
    or c
    out (99h),a
    ret

_sms2msx_vdp_write_vram_byte:
    ld hl,2
    add hl,sp
    ld a,(hl)
    out (98h),a
    ret

_sms2msx_vdp_read_vram_byte:
    in a,(98h)
    ld l,a
    ld h,0
    ret

_sms2msx_vdp_blank:
    ld a,0a0h
    jr display_register
_sms2msx_vdp_unblank:
    ld a,0e0h
display_register:
    out (99h),a
    ld a,81h
    out (99h),a
    ret

_sms2msx_vdp_set_palette:
    ld hl,2
    add hl,sp
    ld a,(hl)
    or a
    ret z
    cp 17
    jr c,palette_count
    ld a,16
palette_count:
    ld b,a
    inc hl
    inc hl
    ld e,(hl)
    inc hl
    ld d,(hl)
    ex de,hl
    ld c,0
palette_entry:
    ld a,c
    out (99h),a
    ld a,90h
    out (99h),a
    ld a,(hl)
    inc hl
    out (9ah),a
    ld a,(hl)
    inc hl
    out (9ah),a
    inc c
    djnz palette_entry
    ret

PUBLIC sms2msx_vdp_wait_command, sms2msx_vdp_submit_command
; The caller holds DI. Leave status register 0 selected for the BIOS.
sms2msx_vdp_wait_command:
    ld a,2
    out (99h),a
    ld a,8fh
    out (99h),a
vdp_command_busy:
    in a,(99h)
    rrca
    jr c,vdp_command_busy
    xor a
    out (99h),a
    ld a,8fh
    out (99h),a
    ret

sms2msx_vdp_submit_command:
    call sms2msx_vdp_wait_command
    ld a,32
    out (99h),a
    ld a,91h
    out (99h),a
    ld bc,0f9bh
    otir
    ret

PUBLIC sms2msx_vdp_unpack_rle, sms2msx_vdp_unpack_rle_high
; HL = packed source, DE = VRAM offset. High entry also takes A = address bit 16.
; Caller owns the VDP transaction. A zero tag ends the stream.
sms2msx_vdp_unpack_rle:
    xor a
sms2msx_vdp_unpack_rle_high:
    call sms2msx_vdp_write_address_regs
    ld c,98h
rle_next_run:
    ld a,(hl)
    inc hl
    or a
    ret z
    jp m,rle_repeat
    ld b,a
    otir
    jr rle_next_run
rle_repeat:
    and 7fh
    ld b,a
    ld a,(hl)
    inc hl
rle_repeat_byte:
    out (98h),a
    djnz rle_repeat_byte
    jr rle_next_run
