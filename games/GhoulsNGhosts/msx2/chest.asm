; Called after the original horizontal SMS name transfer. Bank 17.
; Both the HMMM source and its destination must reflect the change.
org $9d00
IFDEF WIDE
    ; Both bitmap corridors use background name rows for plants.
    ld a,($c06b)
    cp 2
    jr nc,old_chest
    ld a,($c804)
    sub $93
    cp $17
    jr c,plant_row
    ld a,($c804)
    sub $30
    cp 4
    jr c,plant_row
    sub 9
    cp 3
    jr nc,old_chest
plant_row:
    ld hl,$b500
    jp $e7e5
old_chest:
ENDIF
    ld a,($c803)
    cp 4
    ret nz
    ld a,($c06b)
    or a
    ret nz
    ld a,($c805)
    cp 9
    jr nz,restore
    ld a,($c804)
    sub $aa
    cp 8
    ret nc
    and 1
    ret nz
    ld a,($c804)
    sub $aa
    rrca
    rrca
    rrca
    ld h,$9f
    jr selected
restore:
    ; 561C emits the two names from the original terrain (5F74/5F77).
    cp 1
    ret nz
    ld a,($c807)
    cp 1
    ret nz
    ld a,($c804)
    ld hl,$c806
    cp (hl)
    ret nz
    ld h,$9e
    or a
    jr z,selected
    cp $11
    jr nz,grass
    ld a,64
    jr selected
grass:
    cp $38
    ret nz
    ld a,128
selected:
    ld l,a
    ld ($e78b),hl
    ld a,($c801)
    and $3e
    add a,a
    add a,a
    ld b,a
    ld a,($e762)
    ld c,a
    ld a,($e761)
    push bc
    call paint
    pop bc
    ld a,($e769)
    or a
    ld a,($e778)
    jr z,previous
    ld a,($e764)
previous:
    or a
    ret z
    ld c,a
    ld a,($e761)
    xor 1
paint:
    add a,a
    ld d,a
    ld hl,($c801)
    ld a,h
    sub $78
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
    ret nc
    bit 7,a
    jr z,lower
    inc d
lower:
    and 127
    srl a
    or $40
    ld h,a
    ld a,b
    sub c
    srl a
    ld l,a
    ld a,d
    out ($99),a
    ld a,$8e
    out ($99),a
    ex de,hl
    ld hl,($e78b)
    ld c,$98
    ld b,8
line:
    ld a,e
    out ($99),a
    ld a,d
    out ($99),a
    push bc
    ld b,8
    otir
    pop bc
    ld a,e
    add a,128
    ld e,a
    jr nc,more
    inc d
more:
    djnz line
    xor a
    out ($99),a
    ld a,$8e
    out ($99),a
    ret
