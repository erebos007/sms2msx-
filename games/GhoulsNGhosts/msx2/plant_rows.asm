; Zone 0: exact SMS plant name row, 2 or 4 tiles with attribute 01.
; Bank33 B500, data B700. Called via paint_bank, VDP owned by IRQ.
; GNG13G: clip individual 8x8 tiles against each physical page.
; Resolve the circular PNT X against the tile-aligned logical camera,
; not against the independently lagging displayed origin.
; Requires page origins on the 8px grid; no mutation journal here.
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
    ld bc,($e762)
    ld a,($e761)
    call page
    ; The prepared origin is a full word. A cached origin stores only
    ; its low byte, but is exactly one adjacent 16-pixel strip away.
    ld a,($e769)
    or a
    jr z,previous
    ld bc,($e764)
    jr back_page
previous:
    ld a,($e778)
    or a
    jr z,finished
    ld hl,($e762)
    sub l
    cp 16
    jr z,adjacent
    cp $f0
    jr nz,finished
adjacent:
    ld e,a
    rlca
    sbc a,a
    ld d,a
    add hl,de
    ld b,h
    ld c,l
back_page:
    ld a,($e761)
    xor 1
    call page
finished:
    pop ix
    ret
page:
    push af
    ; A circular PNT tile column refers to the 256px tile-aligned
    ; logical viewport. Compute its world position before subtracting
    ; this page's full origin. Signed HL avoids accidental X wrap.
    ld hl,($c05e)
    ld a,l
    and $f8
    ld l,a
    ld a,($e78c)
    sub l
    ld e,a
    ld d,0
    add hl,de
    or a
    sbc hl,bc
    ld a,l
    and 7
    jr nz,outside
    pop af
    add a,a
    ld c,a
    ld a,($e78b)
    rlca
    and 1
    or c
    out ($99),a
    ld a,$8e
    out ($99),a
    ld ix,$c804
    ld a,($c803)
    srl a
    ld b,a
tile:
    ; Aligned 8px cells are either wholly inside [0,256) or outside.
    ; Retain signed X through each write and advance even on a miss.
    ld a,h
    or a
    jr nz,skip_tile
    push bc
    push hl
    ld a,l
    srl a
    ld e,a
    ld a,($e78b)
    and 127
    srl a
    or $40
    ld d,a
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
    pop hl
    pop bc
skip_tile:
    ld de,8
    add hl,de
    inc ix
    inc ix
    djnz tile
    xor a
    out ($99),a
    ld a,$8e
    out ($99),a
    ret
outside:
    pop af
    ret
