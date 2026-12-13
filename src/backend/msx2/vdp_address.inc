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
