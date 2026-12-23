; Synthetic live-cell SAT worker fixture, no private ROM data.
org $4000
rom_start:
    defb 'A','B'
    defw entry
    defs 12
entry:
    di
    ld sp,$dfef
    call sms2msx_native_slots
    ld a,64
    ld ($7000),a
    ld a,1
    ld ($e760),a
    ld a,8
    ld ($e777),a
    xor a
    ld ($e78f),a
    ld ($c031),a
    ld ($c317),a
    ld ($c03b),a
    ld ($e731),a
    out ($99),a
    ld a,$8e
    out ($99),a
    ld hl,$5f80
    ld a,(hl)
    ld ($c041),a
    inc hl
    ld de,$c200
    ld bc,7
    ldir
    ld de,$eff0
    ld bc,32
    ldir
    ld a,$f0
    out ($99),a
    ld a,$78
    out ($99),a
    ld bc,$2098
    otir
    call $8400
    ld a,$a5
    ld ($c100),a
halted:
    jr halted
include "src/backend/msx2/native_slot.asm"
    defs $2000-($-rom_start),$ff
