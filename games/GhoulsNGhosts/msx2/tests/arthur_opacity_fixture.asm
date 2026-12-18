; Independently authored SCREEN 5 fixture. Use the actual GNG SAT worker.
org $4000
rom_start:
    defb 'A','B'
    defw entry
    defs 12
entry:
    di
    ld sp,$f000
    call sms2msx_native_slots
    ld a,64
    ld ($7000),a
    ; Display page 2; sprite tables in page 0, patterns in page 1.
    ld hl,registers
    ld bc,registers_end-registers
    ld b,c
    ld c,$99
    otir
    xor a
    out ($99),a
    ld a,$90
    out ($99),a
    ld hl,palette
    ld bc,$209a
    otir
    ; Fill page 2 with opaque red (ink 6).
    ld a,4
    out ($99),a
    ld a,$8e
    out ($99),a
    xor a
    out ($99),a
    ld a,$40
    out ($99),a
    ld c,96
fill_page:
    ld b,0
    ld a,$66
fill:
    out ($98),a
    djnz fill
    dec c
    jr nz,fill_page
    xor a
    out ($99),a
    ld a,$8e
    out ($99),a
    xor a
    ld ($c03b),a
    ld ($c031),a
    ld ($e78f),a
    ld ($c317),a
    ld ($c202),a
    ld a,1
    ld ($e760),a
    ld a,$ff
    ld ($e78d),a
    ld a,8
    ld ($e777),a
    ld a,$60
    ld ($e731),a
    ld a,$40
    ld ($c200),a
    ld a,$20
    ld ($c201),a
    ld a,$d0
    ld ($c203),a
    call $8400
    ld a,$a5
    ld ($c100),a
halted:
    jr halted
registers:
    defb 6,$80,$20,$81,$5f,$82,$ff,$83,3,$84,$3f,$85,8,$86,0,$87
    defb $28,$88,0,$89,0,$8a,0,$8b,0,$8e,0,$8f,0,$92,0,$97
registers_end:
; 0 transparent; 2 green; 6 red; 12 opaque black; 14 white.
palette:
    defb 0,0,0,0,0,7,0,0,0,0,0,0,$70,0,0,0
    defb 0,0,0,0,0,0,0,0,0,0,0,0,$77,7,0,0
include "src/backend/msx2/native_slot.asm"
    defs $2000-($-rom_start),$ff
