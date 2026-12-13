; The two 192-byte gaps follow the red/blue and green lookup tables.
org $f740
layer_start:
    ld hl,($c136)
    ld de,$4000
    or a
    sbc hl,de
    ret nz
    xor a
    ld ($e783),a
    ld hl,($c13a)
    ld a,h
    cp 3
    ret nc
    ld de,96
    sbc hl,de
    ret c
    ; Zero-based tile 2 of the pose. Preserve the normal version for crowded lines.
    ld hl,($c138)
    ld de,65
    add hl,de
    ld de,$e790
    ld b,8
mask_row:
    ld a,(hl)
    inc hl
    ld c,a
    and (hl)
    ld (de),a
    ld a,c
    or (hl)
    inc hl
    or (hl)
    inc hl
    inc hl
    ld c,a
    ld a,($c02f)
    bit 5,a
    jr z,plain
    push hl
    ld h,1
    ld l,c
    ld c,(hl)
    ld a,(de)
    ld l,a
    ld a,(hl)
    ld (de),a
    pop hl
plain:
    set 3,e
    ld a,c
    ld (de),a
    res 3,e
    inc e
    djnz mask_row
    ld a,160
    out ($99),a
    ld a,$78
    out ($99),a
    ld hl,$e798
    ld bc,$0898
    otir
    ld hl,$e790
    ld b,8
    otir
    ld hl,$efa0
    ld b,8
white:
    ld (hl),1
    inc hl
    djnz white
    ld b,8
combine:
    ld (hl),$42
    inc hl
    djnz combine
    ld a,1
    ld ($e783),a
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
insert:
    ld a,($e783)
    or a
    ret z
    ld a,e
    or a
    ret z
    cp 128
    ret nc
    ld hl,$fb02
find:
    ld a,(hl)
    cp 2
    jr z,found
    ld a,l
    add a,8
    ld l,a
    cp e
    jr c,find
    ret
found:
    dec l
    dec l
    ld b,(hl)
    push hl
    ld l,0
    ld c,8
check:
    ld a,(hl)
    sub b
    ; A 16-line cell can touch the candidate eight lines at -15..+7.
    add a,15
    cp 23
    jr nc,next
    dec c
    jr z,full
next:
    ld a,l
    add a,8
    ld l,a
    cp e
    jr c,check
    pop hl
    push hl
    ld a,e
    sub l
    ld c,a
    ld b,0
    ex de,hl
    dec hl
    ld d,h
    ld a,l
    add a,4
    ld e,a
    push de
    lddr
    pop de
    inc de
    pop hl
    inc l
    inc l
    ; First the white base, then the CC shade at the same coordinates.
    ld (hl),20
    ld a,l
    add a,4
    ld l,a
    ld (hl),21
    ld hl,$e781
    inc (hl)
    ret
full:
    pop hl
    ret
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
