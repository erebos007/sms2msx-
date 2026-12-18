org $eeec
asset_dirty:
    push af
    xor a
    ld ($e7a1),a
    pop af
    ld a,l
    rlca
    rlca
    ret
dynamic_dirty:
    ld ($c02f),a
    push af
    xor a
    ld ($e7a1),a
    pop af
    ret
