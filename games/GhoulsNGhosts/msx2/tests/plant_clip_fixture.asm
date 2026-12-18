; Standalone harness. Actual assembled plant_rows.asm linked at B500.
; A406/A469 are RET stubs: no preexisting command or overlay.
org $4000
    defb 'A','B'
    defw entry
    defs 12
entry:
    di
    ld sp,$dfef
    ; BIOS ENASLT: map the same cartridge slot on page 2.
    in a,($a8)
    rrca
    rrca
    and 3
    ld c,a
    ld b,0
    ld hl,$fcc1
    add hl,bc
    ld a,(hl)
    and $80
    or c
    ld c,a
    ld de,4
    add hl,de
    ld a,(hl)
    and 12
    or c
    ld h,$80
    call $0024
    di
    ld hl,registers
    ld b,registers_end-registers
    ld c,$99
    otir
    ld a,$a5
    ld ($c100),a
case_start:
    ld ix,$1234
    call $b500
case_done:
    jp case_start
registers:
    defb 6,$80,$62,$81,$5f,$82,$ff,$83,3,$84,$3f,$85,8,$86,0,$87
    defb $28,$88,0,$89,0,$8a,0,$8b,0,$8e,0,$8f,0,$92,0,$97
registers_end:
