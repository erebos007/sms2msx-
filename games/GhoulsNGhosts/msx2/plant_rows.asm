; Zone 0: exact SMS plant name row, 2 or 4 tiles with attribute 01.
; Bank33 B500, data B700. Called via paint_bank, VDP owned by IRQ.
; Only rows contained in the active page and in the overlap are supported.
; The original name transfer has already updated the shadow PNT.
org $b500
    ld a,($c803)
    cp 4
    jr z,valid_length
    cp 8
    ret nz
valid_length:
    srl a
    ld b,a
    ld hl,$c804
check:
    ld a,(hl)
    sub $93
    cp $17
    ret nc
    inc hl
    ld a,(hl)
    cp 1
    ret nz
    inc hl
    djnz check
    ; SMS circular PNT row -> fixed-height SCREEN5 coordinates.
    ld hl,($c801)
    ld a,h
    sub $78
    cp 7
    ret nc
    rrca
    rrca
    rrca
    ld h,a
    ld a,l
    and $c0
    rrca
    rrca
    rrca
    or h
    ld hl,$c03b
    sub (hl)
    jr nc,positive
    sub 32
positive:
    cp 185
    ret nc
    bit 0,a
    ret nz
    bit 1,a
    ret nz
    bit 2,a
    ret nz
    ld ($e78b),a
    ld a,($c801)
    and $3e
    add a,a
    add a,a
    ld ($e78c),a
    ; Never update under a still-running HMMM or a saved bitmap overlay.
    push ix
    call $a406
    call $a469
    ld a,($e762)
    ld c,a
    ld a,($e761)
    call page
    ; For an adjacent prepared/cached page the same world row is needed.
    ld a,($e769)
    or a
    ld a,($e778)
    jr z,previous
    ld a,($e764)
previous:
    or a
    jr z,finished
    ld c,a
    ld a,($e761)
    xor 1
    call page
finished:
    pop ix
    ret
page:
    push af
    ld a,($e78c)
    sub c
    ld e,a
    ld a,($c803)
    add a,a
    add a,a
    add a,e
    jr nc,inside
    or a
    jr nz,outside
inside:
    srl e
    ld a,($e78b)
    and 127
    srl a
    or $40
    ld d,a
    pop af
    add a,a
    ld h,a
    ld a,($e78b)
    rlca
    and 1
    or h
    out ($99),a
    ld a,$8e
    out ($99),a
    ld ix,$c804
    ld a,($c803)
    srl a
    ld b,a
tile:
    push bc
    push de
    ld a,(ix+0)
    sub $93
    ld l,a
    ld h,0
    rept 5
    add hl,hl
    endr
    ld bc,$b700
    add hl,bc
    ld bc,$0898
row:
    ld a,e
    out ($99),a
    ld a,d
    out ($99),a
    push bc
    ld b,4
    otir
    pop bc
    ld a,e
    add a,128
    ld e,a
    jr nc,next_row
    inc d
next_row:
    djnz row
    pop de
    ld a,e
    add a,4
    ld e,a
    inc ix
    inc ix
    pop bc
    djnz tile
    xor a
    out ($99),a
    ld a,$8e
    out ($99),a
    ret
outside:
    pop af
    ret
