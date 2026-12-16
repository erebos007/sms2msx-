; SMS2MSX reusable V9938 sprite-mode-2 line-colour writer.
; Configure four constants before inclusion. Both arrays must remain
; within one 256-byte page, to avoid carry from their low-byte addresses.
; SMS2MSX_LIVE_CRAM_HI, SMS2MSX_LIVE_CRAM_LO: live SMS CRAM[16]
; SMS2MSX_LIVE_INK_HI, SMS2MSX_LIVE_INK_LO: CRAM[64] -> V9938 ink
; In: HL = SMS colour index per scanline; B = number of scanlines
; (0 = 256); VDP SCT write address already programmed.
; Out: one ink per scanline to port $98. HL advanced, B=0.
; Clobbers A/flags; preserves DE and C. Zero masks remain transparent.
sms2msx_sprite_ink_live_rows:
    ld a,(hl)
    inc hl
    and 15
    push hl
    add a,SMS2MSX_LIVE_CRAM_LO
    ld l,a
    ld h,SMS2MSX_LIVE_CRAM_HI
    ld a,(hl)
    and $3f
    add a,SMS2MSX_LIVE_INK_LO
    ld l,a
    ld h,SMS2MSX_LIVE_INK_HI
    ld a,(hl)
    pop hl
    out ($98),a
    djnz sms2msx_sprite_ink_live_rows
    ret
