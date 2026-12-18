org $eeec
asset_dirty:
    xor a
    ld ($e7a1),a
    ld a,l
    rlca
    rlca
    ret
; C02F was stored by the original dynamic entry. Preserve caller HL and
; switch through paint_bank, which restores the logical mapper bank.
dynamic_range:
    push hl
    ld hl,$bec0
    call $e7e5
    pop hl
    jp $f740
