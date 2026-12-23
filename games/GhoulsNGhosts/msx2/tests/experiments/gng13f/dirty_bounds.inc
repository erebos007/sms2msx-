; Table of 12 packed bounding-column pairs per target origin and direction.
; Return D=min/E=max over the 16-row groups of the requested stripe.
dirty_bounds:
    ld hl,(target)
IFDEF BANKED_TABLES
    ld a,($c06b)
    or a
    ld de,8
    jr z,relative_origin
ENDIF
    ld de,2312
IFDEF BANKED_TABLES
relative_origin:
ENDIF
    or a
    sbc hl,de
    rept 4
    srl h
    rr l
    endr
    ex de,hl
    ld h,d
    ld l,e
    add hl,hl
    add hl,de
    add hl,hl
    add hl,hl
IFDEF BANKED_TABLES
    ; Only the 8000-9FFF ASCII8 window changes. This worker and VDP code
    ; reside in A000-BFFF/RAM. Restore the bank before any other call.
    ld a,65
    ld ($7000),a
    ld a,($c06b)
    or a
    jr nz,table_zone_one
    ld a,(edge)
    or a
    ld de,$8000
    jr nz,table_address
    ld de,$8600
    jr table_address
table_zone_one:
    ld a,(edge)
    or a
    ld de,$8c00
    jr nz,table_address
    ld de,$8fc0
ELSE
    ld a,(edge)
    or a
    ld de,$ac00
    jr nz,table_address
    ld de,$bc00
ENDIF
table_address:
    add hl,de
    ld a,(command+2)
    rrca
    rrca
    rrca
    rrca
    ld e,a
    ld d,0
    add hl,de
    ld a,(command+10)
    rrca
    rrca
    rrca
    rrca
    ld b,a
IFDEF AREA_ADAPT
    ; Convert the original 240 x NY budget to 16x16 tile-block units.
    ; Admit further row groups while the union bounding rectangle fits.
    push ix
    ld c,a
    add a,a
    add a,a
    add a,a
    add a,a
    sub c
    ld ixl,a
    ld ixh,0
    ld a,(command+2)
    neg
    add a,192
    rrca
    rrca
    rrca
    rrca
    ld b,a
ENDIF
    ld de,$ff00
bounds_next:
IFDEF AREA_ADAPT
    push de
ENDIF
    ld a,(hl)
    inc hl
    cp $ff
    jr z,bounds_skip
    ld c,a
    and 15
    cp d
    jr nc,min_ok
    ld d,a
min_ok:
    ld a,c
    rrca
    rrca
    rrca
    rrca
    and 15
    cp e
    jr c,bounds_skip
    ld e,a
bounds_skip:
IFDEF AREA_ADAPT
    ld a,d
    cp $ff
    jr z,accept_row
    ld a,e
    sub d
    inc a
    ld c,a
    ld a,ixh
    inc a
    push bc
    ld b,a
    xor a
area_product:
    add a,c
    djnz area_product
    pop bc
    cp ixl
    jr c,accept_row
    jr z,accept_row
    pop de
    jr area_done
accept_row:
    pop af
    inc ixh
ENDIF
    djnz bounds_next
IFDEF AREA_ADAPT
area_done:
    ld a,ixh
    rlca
    rlca
    rlca
    rlca
    ld (command+10),a
    pop ix
ENDIF
IFDEF BANKED_TABLES
    ld a,66
    ld ($7000),a
ENDIF
    ret
