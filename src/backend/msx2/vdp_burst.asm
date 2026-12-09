SECTION code_compiler
EXTERN sms2msx_vdp_write_address_regs
PUBLIC _sms2msx_vdp_upload_ram_prepared, _sms2msx_vdp_upload_ram_atomic
PUBLIC _sms2msx_vdp_upload8_ram_prepared, _sms2msx_vdp_upload_page_prepared
PUBLIC sms2msx_vdp_upload_page_regs

_sms2msx_vdp_upload_ram_prepared:
    xor a
    jr ram_upload
_sms2msx_vdp_upload_ram_atomic:
    ld a,1
ram_upload:
    ld hl,2
    add hl,sp
    ld b,(hl)
    inc hl
    inc hl
    ld e,(hl)
    inc hl
    ld d,(hl)
    inc hl
    ld c,a
    ld a,b
    or a
    ret z
    ld a,d
    or e
    ret z
    ld a,c
    or a
    jr z,ram_upload_begin
    di
ram_upload_begin:
    push af
    push bc
    push de
    call set_write_address
    pop hl
    pop bc
    ld c,98h
    otir
    pop af
    ret z
    ei
    ret

; HL points to the 32-bit address on input.
set_write_address:
    ld e,(hl)
    inc hl
    ld d,(hl)
    inc hl
    ld a,(hl)
    jp sms2msx_vdp_write_address_regs

_sms2msx_vdp_upload8_ram_prepared:
    ld hl,2
    add hl,sp
    ld e,(hl)
    inc hl
    ld d,(hl)
    inc hl
    ld a,d
    or e
    ret z
    push de
    call set_write_address
    pop hl
    ld bc,0898h
    outi
    outi
    outi
    outi
    outi
    outi
    outi
    outi
    ret

; R#14 is already set. Preserve the existing eight-OUTI path and its
; short tail for the caller's VBlank transaction.
_sms2msx_vdp_upload_page_prepared:
    ld hl,2
    add hl,sp
    ld b,(hl)
    ld a,b
    or a
    ret z
    inc hl
    inc hl
    ld e,(hl)
    inc hl
    ld d,(hl)
    inc hl
    ld a,(hl)
    inc hl
    ld h,(hl)
    ld l,a
    ex de,hl
    ld a,b
; A=byte count, DE=VRAM offset within R#14 page, HL=RAM source.
sms2msx_vdp_upload_page_regs:
    or a
    ret z
    ld b,a
    ld a,e
    out (99h),a
    ld a,d
    and 3fh
    or 40h
    out (99h),a
    ld c,98h
    ld a,b
    and 7
    jr z,page_blocks
    ld d,a
page_tail:
    outi
    dec d
    jr nz,page_tail
    ld a,b
    or a
    ret z
page_blocks:
    outi
    outi
    outi
    outi
    outi
    outi
    outi
    outi
    jp nz,page_blocks
    ret
