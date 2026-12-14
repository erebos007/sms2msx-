; The two 192-byte gaps follow the red/blue and green lookup tables.
org $f740
layer_start:
    ld hl,($c136)
    ld de,$4000
    or a
    sbc hl,de
    jp nz,other_transfer
    ld a,($c02f)
    and $1f
    call switch
    ld hl,($c138)
    cp 6
    jr z,packed
    cp 10
    jr nz,bank7
    ld a,h
    cp $92
    jr c,packed
    jp raw_transfer
bank7:
    cp 7
    jp nz,raw_transfer
    ld a,h
    cp $82
    jp c,raw_transfer
    cp $a6
    jp nc,raw_transfer
packed:
    ld bc,($c13a)
    srl b
    rr c
    srl b
    rr c
    ; Two orientations are already stored in the SMS pose's byte budget.
    xor a
    out ($99),a
    ld a,$78
    out ($99),a
    ld a,($c02f)
    bit 5,a
    jr z,base_left
    add hl,bc
base_left:
    push bc
    ld b,c
    ld c,$98
    otir
    pop bc
    ld a,($c02f)
    bit 5,a
    jr nz,colour
    add hl,bc
colour:
    ld de,$ef00
    ldir
    ld a,e
    cp 129
    jr c,fit_inks
    ld e,128
fit_inks:
    ; Slots 44..59 are available once the HUD lives in the bitmap.
    ld a,($e760)
    or a
    jp z,large_pose
    ld a,e
    ld b,a
    ld ($e783),a
    ld a,96
    out ($99),a
    ld a,$79
    out ($99),a
    ld c,$98
    ld a,($c02f)
    bit 5,a
    jr nz,mirror_rim
    otir
    jr ready
mirror_rim:
    ld d,(hl)
    inc hl
    ld e,8
reverse_one:
    rr d
    rla
    dec e
    jr nz,reverse_one
    out ($98),a
    djnz mirror_rim
ready:
    xor a
    ld ($c135),a
    ret
; Track the source's cyclic colour on 15 without rewriting the other 15.
flash:
    ld a,15
    out ($99),a
    ld a,$90
    out ($99),a
    ld a,(hl)
    ld (de),a
    ld hl,$e782
    inc (hl)
    jp emit
emit:
    and $3f
    ld e,a
    ld d,$f7
    ld a,(de)
    out ($9a),a
    inc d
    ld a,(de)
    out ($9a),a
    ret
    defs 256-($-layer_start)
    jp insert
    jp palette
    jp round_screen
    jp chest
insert:
    ld a,e
    or a
    ret z
    ld a,($e707)
    push af
    ld a,17
    call switch
    call $8500
    pop af
    jp switch
palette:
    ld hl,$c2c0
    ld de,$e750
    ld b,16
compare:
    ld a,(de)
    cp (hl)
    jr nz,changed
    inc hl
    inc de
    djnz compare
    ret
changed:
    ld a,b
    dec a
    jp z,flash
    ld hl,$c2c0
    ld de,$e750
    ld bc,16
    ldir
    ld hl,$c2c0
    ld b,16
    xor a
    out ($99),a
    ld a,$90
    out ($99),a
loop:
    ld a,(hl)
    inc hl
    call emit
    djnz loop
    ld a,($e760)
    or a
    jp nz,$fc0c
    ret

large_pose:
    ; Outside bitmap gameplay only the base layer is uploaded. Remove the
    ; accent nibble before it can set EC, CC or IC on the hardware sprite.
    ld b,e
base_only:
    dec e
    ld a,(de)
    and 15
    ld (de),a
    djnz base_only
    xor a
    ld ($e783),a
    jp ready
raw_transfer:
    xor a
    ld ($e783),a
other_transfer:
    ld a,($c02f)
    jp unpacked

; The same second font is also used in shops and pause. Only rasterize
; a completed ROUND name table. Other menus must retain the FC00 worker.
round_screen:
    bit 6,a
    ret z
    push af
    ld a,($e784)
    or a
    jr nz,not_round
    ld a,($e049)
    cp $1d
    jr nz,not_round
    ld a,($e1cb)
    cp $1c
    jr nz,not_round
    ld a,($e30d)
    cp $1c
    jr nz,not_round
    push hl
    push de
    push bc
    ld a,($e707)
    push af
    ld a,30
    call switch
    call $a300
    pop af
    call switch
    pop bc
    pop de
    pop hl
not_round:
    pop af
    ret
chest:
    ld a,($e760)
    or a
    ret z
    ld a,($e707)
    push af
    ld a,17
    call switch
    call $9d00
    pop af
    jp switch
