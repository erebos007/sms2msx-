; Standalone SCREEN5 fixture, no game code or assets.
org $4000
start:
    defb 'A','B'
    defw entry
    defs 12
entry:
    di
    ld sp,$dfef
    ld hl,registers
    ld b,registers_end-registers
    ld c,$99
    otir
    xor a
    out ($99),a
    ld a,$90
    out ($99),a
    ld hl,palette
    ld bc,$209a
    otir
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
    ld a,$22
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
    out ($99),a
    ld a,$5e
    out ($99),a
    ld a,$d8
    out ($98),a
    ld a,$62
    out ($99),a
    ld a,$81
    out ($99),a
    ld a,$a5
    ld ($c100),a
hold:
    jr hold
registers:
    defb 6,$80,$20,$81,$5f,$82,$ff,$83,3,$84,$3f,$85,8,$86,0,$87
    defb $28,$88,0,$89,0,$8a,0,$8b,0,$8e,0,$8f,0,$92,0,$97
registers_end:
; 0 black; 2 green; 6 red; 12 opaque black.
palette:
    defb 0,0,0,0,0,7,0,0,0,0,0,0,$70,0,0,0
    defb 0,0,0,0,0,0,0,0,0,0,0,0,$77,7,0,0
    defs $4000-($-start),$ff
