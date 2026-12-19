; Standalone V9938 text display, including C-BIOS (no CHPUT dependency).
org $4800
    di
    ld a,15
    out ($99),a
    ld a,$90
    out ($99),a
    ld a,$77
    out ($9a),a
    ld a,7
    out ($9a),a
    ld a,1
    out ($99),a
    ld a,$90
    out ($99),a
    xor a
    out ($9a),a
    out ($9a),a
    ld hl,registers
    ld b,8
reg_loop:
    ld a,(hl)
    out ($99),a
    inc hl
    ld a,(hl)
    out ($99),a
    inc hl
    djnz reg_loop
    xor a
    out ($99),a
    ld a,$40
    out ($99),a
    ld hl,font
    ld bc,120
font_loop:
    ld a,(hl)
    out ($98),a
    inc hl
    dec bc
    ld a,b
    or c
    jr nz,font_loop
    xor a
    out ($99),a
    ld a,$58
    out ($99),a
    ld bc,960
blank:
    xor a
    out ($98),a
    dec bc
    ld a,b
    or c
    jr nz,blank
    ld a,$9d
    out ($99),a
    ld a,$59
    out ($99),a
    ld hl,line1
    ld b,14
    call text
    ld a,$ef
    out ($99),a
    ld a,$59
    out ($99),a
    ld hl,line2
    ld b,8
    call text
    ei
    ret
text:
    ld a,(hl)
    out ($98),a
    inc hl
    djnz text
    ret
registers:
    defb 0,$80,$70,$81,6,$82,0,$84,$f1,$87,8,$88,0,$89,0,$8e
font:
    defb 0,0,0,0,0,0,0,0
    defb 112,136,152,168,200,136,112,0
    defb 32,96,32,32,32,32,112,0
    defb 112,136,8,16,32,64,248,0
    defb 0,0,0,248,0,0,0,0
    defb 240,136,136,136,136,136,240,0
    defb 248,128,128,240,128,128,248,0
    defb 136,136,136,136,136,80,32,0
    defb 248,8,16,32,64,128,248,0
    defb 112,136,136,136,136,136,112,0
    defb 136,200,168,152,136,136,136,0
    defb 112,32,32,32,32,32,112,0
    defb 112,136,128,184,136,136,112,0
    defb 248,32,32,32,32,32,32,0
    defb 120,128,128,112,8,8,240,0
line1:
    defb 5,6,7,0,8,9,10,6,0,1,1,4,3,2
line2:
    defb 3,0,5,11,12,11,13,14
