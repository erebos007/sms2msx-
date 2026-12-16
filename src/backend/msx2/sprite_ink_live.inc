; SMS2MSX reusable V9938 sprite-mode-2 line-colour writer.
; Compile-time configuration (both arrays must stay within one 256B page):
;   SMS2MSX_LIVE_CRAM_HI: page of the live 16-byte SMS CRAM array
;   SMS2MSX_LIVE_CRAM_LO: low address of CRAM[0] (<= $f0)
;   SMS2MSX_LIVE_INK_HI:  page of the 64-byte CRAM-to-V9938 lookup
;   SMS2MSX_LIVE_INK_LO: low address of lookup[0] (<= $c0)
; Entry: HL = one-byte source pixel-index per line; B = line count
; (B=0 means 256 lines, like DJNZ). VDP already set to write SCT.
; Out: one byte/line at VDP data port $98; HL += B_initial; B=0.
; Clobbers A/flags; preserves DE and C. Index 0 on empty lines still
; emits an ink; the corresponding zero mask makes that line transparent.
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
