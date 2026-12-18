; Bitmap corridors: exact SMS plant name row, 2 or 4 tiles with attribute 01.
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
    call tile_index
    ret c
    inc hl
    ld a,(hl)
    and $fd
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
    cp 192
    jr c,visible_y
    cp 217
    ret c
visible_y:
    ld ($e78b),a
    ld a,($c801)
    and $3e
    add a,a
    add a,a
    ld ($e78c),a
    ; Never update under a still-running HMMM or a saved bitmap overlay.
    push ix
    push iy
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
    pop iy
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
    jp nz,outside
    pop af
    add a,a
    ld iyl,a
    ld ix,$c804
    ld a,($c803)
    srl a
    ld b,a
tile:
    ; Aligned 8px cells are either wholly inside [0,256) or outside.
    ; Retain signed X through each write and advance even on a miss.
    ld a,h
    or a
    jp nz,skip_tile
    push bc
    push hl
    ld a,l
    srl a
    ld e,a
    ld a,($e78b)
    cp 192
    jr c,start_y
    xor a
start_y:
    ld d,a
    rlca
    and 1
    or iyl
    out ($99),a
    ld a,$8e
    out ($99),a
    ld a,d
    and 127
    srl a
    jr nc,even_y
    set 7,e
even_y:
    or $40
    ld d,a
    ld a,(ix+0)
    call tile_index
    ld l,a
    ld h,0
    rept 5
    add hl,hl
    endr
    ld bc,$b700
    ld a,($c06b)
    or a
    jr z,plant_palette
    ld bc,$bb00
plant_palette:
    add hl,bc
    ld bc,$0898
    ld a,($e78b)
    cp 185
    jr c,row
    cp 192
    jr nc,top_clip
    neg
    add a,192
    ld b,a
    jr row
top_clip:
    sub 216
    ld b,a
    ld a,8
    sub b
    add a,a
    add a,a
    push de
    ld e,a
    ld d,0
    add hl,de
    pop de
row:
    ld a,e
    out ($99),a
    ld a,d
    out ($99),a
    push bc
    bit 1,(ix+1)
    jr nz,flipped_row
    ld b,4
    otir
    jr row_sent
flipped_row:
    inc hl
    inc hl
    inc hl
    ld b,4
flip_byte:
    ld a,(hl)
    rept 4
    rlca
    endr
    out ($98),a
    dec hl
    djnz flip_byte
    ld bc,5
    add hl,bc
row_sent:
    pop bc
    ld a,e
    add a,128
    ld e,a
    jr nc,next_row
    inc d
    ld a,d
    cp $80
    jr nz,next_row
    ld d,$40
    ld a,iyl
    inc a
    out ($99),a
    ld a,$8e
    out ($99),a
next_row:
    djnz row
    pop hl
    pop bc
skip_tile:
    ld de,8
    add hl,de
    inc ix
    inc ix
    dec b
    jp nz,tile
    xor a
    out ($99),a
    ld a,$8e
    out ($99),a
    ret
outside:
    pop af
    ret

; Dense atlas: standing plant names 93..A9, then the seven terrain/death
; names 30..33 and 39..3B emitted by the original type 0B handler.
tile_index:
    sub $93
    cp $17
    jr c,valid_index
    add a,$63
    cp 4
    jr c,death_index
    sub 9
    cp 3
    jr nc,invalid_index
    add a,4
death_index:
    add a,$17
valid_index:
    or a
    ret
invalid_index:
    scf
    ret