; Independent sprite staging in SCREEN5, while a hidden HMMM is active.
; Existing active tables: 1C00/1E00/4000. Staged: E000/E200/E800.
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
    ld ($c101),a
    ld a,$a5
    ld ($c100),a
ready:
    ld a,($c101)
    or a
    jr z,ready
    ; HMMM on hidden page 2. Displayed page 3 is untouched.
    ld a,32
    out ($99),a
    ld a,$91
    out ($99),a
    ld hl,command
    ld bc,$0f9b
    otir
    ld a,3
    out ($99),a
    ld a,$8e
    out ($99),a
    ; Pattern generator: 2048 bytes in the hidden sprite table.
    xor a
    out ($99),a
    ld a,$68
    out ($99),a
    ld hl,$c400
    ld d,8
pattern_block:
    ld bc,$0098
    otir
    dec d
    jr nz,pattern_block
pattern_done:
    xor a
    out ($99),a
    ld a,$60
    out ($99),a
    ld hl,$cc00
    ld bc,$0098
    otir
    ld b,0
    otir
colours_done:
    xor a
    out ($99),a
    ld a,$62
    out ($99),a
    ld hl,$ce00
    ld bc,$8098
    otir
stage_done:
    xor a
    out ($99),a
    ld a,$8e
    out ($99),a
    ld a,2
    out ($99),a
    ld a,$8f
    out ($99),a
wait_ce:
    in a,($99)
    and 1
    jr nz,wait_ce
    xor a
    out ($99),a
    ld a,$8f
    out ($99),a
    in a,($99)              ; discard previous VBlank flag
wait_vblank:
    in a,($99)
    and $80
    jr z,wait_vblank
publish:
    ld a,$c7
    out ($99),a
    ld a,$85
    out ($99),a
    ld a,1
    out ($99),a
    ld a,$8b
    out ($99),a
    ld a,$1d
    out ($99),a
    ld a,$86
    out ($99),a
hold:
    jr hold
registers:
    defb 6,$80,$62,$81,$7f,$82,$ff,$83,3,$84,$3f,$85,8,$86,0,$87
    defb $28,$88,0,$89,0,$8a,0,$8b,0,$8e,0,$8f,0,$92,0,$97
registers_end:
command: defw 16,512,0,512,240,192
         defb 0,0,$d0
    defs $4000-($-start),$ff
