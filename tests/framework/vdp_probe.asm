; MSX2 V9938 probe. Poll S#1 with interrupts masked, no BIOS calls in the loop.
org $4000
defb "AB"
defw boot
defs 12
boot:
    di
    ld sp,$f000
    ld hl,regs
    ld bc,$2099
    otir
    ld hl,palette
    ld bc,$209a
    otir
    ; Red background on page 2 and a green 16x16 tile on hidden page 3.
    ld hl,fill
    call command
    ld hl,tile
    call command
cache_start:
    ld hl,copy
    call command
cpu_start:
    ; Same tile, 16 scanlines of eight packed bytes, CPU to page 2.
    ld a,4
    out ($99),a
    ld a,$8e
    out ($99),a
    ld de,$5020
    ld hl,pixels
    ld c,$98
cpu_row:
    ld a,e
    out ($99),a
    ld a,d
    out ($99),a
    ld b,8
    otir
    ld a,e
    add a,128
    ld e,a
    jr nc,cpu_row
    inc d
    ld a,d
    cp $58
    jr nz,cpu_row
cpu_done:
    xor a
    out ($99),a
    ld a,$8e
    out ($99),a
    ; Mode 2 sprite colours at 1C00 and attributes at 1E00.
    ld hl,$5c00
    call address
    ld a,4
    call colour
    ld a,$42
    call colour
    ld hl,$5e00
    call address
    ld hl,sat
    ld bc,$0998
    otir
    ld hl,$7800
    call address
    ld b,8
    ld a,$ff
pattern:
    out ($98),a
    djnz pattern
    ; Uniform SCREEN 4 tile and colour tables in page zero.
    ld hl,$4000
    call address
    ld d,27
    xor a
    call fill_bytes
    ld hl,$6000
    call address
    ld d,24
    ld a,$55
    call fill_bytes
    xor a
    ld ($c000),a
    ld ($c001),a
    ld a,$40
    out ($99),a
    ld a,$81
    out ($99),a
    ; Discard the vertical flag latched during initialization.
    xor a
    out ($99),a
    ld a,$8f
    out ($99),a
    in a,($99)
frame:
    xor a
    out ($99),a
    ld a,$8f
    out ($99),a
vertical:
    in a,($99)
    bit 7,a
    jr z,vertical
    ld a,$16
    out ($99),a
    ld a,$80
    out ($99),a
    ld a,$5f
    out ($99),a
    ld a,$82
    out ($99),a
    ld hl,$c000
    inc (hl)
    ; Rotate palette entries 1 and 2, no pixel transfers.
    ld hl,palette+2
    ld a,($c001)
    or a
    jr z,normal
    ld hl,swapped
normal:
    ld a,1
    out ($99),a
    ld a,$90
    out ($99),a
    ld bc,$049a
    otir
    ld a,1
    out ($99),a
    ld a,$8f
    out ($99),a
    in a,($99)
line:
    in a,($99)
    and 1
    jr z,line
    ld a,4
    out ($99),a
    ld a,$80
    out ($99),a
    ld a,6
    out ($99),a
    ld a,$82
    out ($99),a
    jr frame
address:
    ld a,l
    out ($99),a
    ld a,h
    out ($99),a
    ret
colour:
    ld b,16
colour_loop:
    out ($98),a
    djnz colour_loop
    ret
fill_bytes:
    ld b,0
fill_loop:
    out ($98),a
    djnz fill_loop
    dec d
    jr nz,fill_bytes
    ret
command:
    ld a,32
    out ($99),a
    ld a,$91
    out ($99),a
    ld bc,$0f9b
    otir
    ld a,2
    out ($99),a
    ld a,$8f
    out ($99),a
wait_ce:
    in a,($99)
    and 1
    jr nz,wait_ce
    ret
regs:
    defb $16,$80,0,$81,$5f,$82,$ff,$83,3,$84,$3f,$85,7,$86,0,$87
    defb $28,$88,0,$89,0,$8a,0,$8b,0,$8e,0,$90,95,$93,0,$97
palette:
    defb 0,0,$70,0,0,7,0,0,7,0,$77,7,$77,0,0,0
    defs 16
swapped:
    defb 0,7,$70,0
sat:
    defb 39,80,0,0,39,84,0,0,216
fill:
    defw 0,0,0,512,256,192
    defb $11,0,$c0
tile:
    defw 0,0,0,768,16,16
    defb $22,0,$c0
copy:
    defw 0,768,32,544,16,16
    defb 0,0,$d0
pixels:
    defs 128,$22
defs $8000-$
