; Synthetic 32KiB ASCII8 MSX2 fixture exercising six spells.
org $4000
rom_start:
    defb 'A','B'
    defw entry
    defs 12
entry:
    di
    ld sp,$f000
    call sms2msx_native_slots
    ld a,2
    ld ($7000),a
    ld hl,cram
    ld de,$c2d0
    ld bc,16
    ldir
    xor a
    ld ($c102),a
    ld a,75
    ld hl,fire_lines
    call render
    ld a,76
    ld hl,live_lines
    call render
    ld a,77
    ld hl,live_lines
    call render
    ld a,78
    ld hl,static_lines
    call render
    ld a,79
    ld hl,live_lines
    call render
    ld a,80
    ld hl,live_lines
    call render
    ld a,63
    ld ($c2d1),a
    ld a,76
    ld hl,live_lines
    call render
    ld a,$a5
    ld ($c100),a
halted:
    jr halted
render:
    ld ($c317),a
    xor a
    out ($99),a
    ld a,$8e
    out ($99),a
    ld a,($c102)
    out ($99),a
    ld a,$5c
    out ($99),a
    ld b,16
    push hl
    call $9f00
    pop hl
    ld a,($c102)
    add a,16
    ld ($c102),a
    ret
cram:
    defb 0,3,63,0,0,0,0,0,0,0,0,0,15,0,0,0,0
live_lines:
    rept 8
    defb 1,2
    endr
static_lines:
    rept 8
    defb 2,3
    endr
fire_lines:
    rept 4
    defb 5,6,8,7
    endr
include "src/backend/msx2/native_slot.asm"
    defs $2000-($-rom_start),$ff
