; Runs in bank 31 after the terrain decoder. No game RAM is rewritten.
org $8000
IFDEF BITMAP
    ld a,($c06b)
    or a
    jr nz,normal_mirrors
    ld hl,$a000
    ld de,$fc00
    ld bc,$300
    ldir
    jp $fc00
normal_mirrors:
    xor a
    ld ($e76f),a
ENDIF
    ld hl,$fc00
    ld de,$fc01
    ld bc,$02ff
    ld (hl),0
    ldir
    ld a,($c06b)
    cp 22
    ret nc
    add a,a
    ld l,a
    ld h,$81
    ld e,(hl)
    inc hl
    ld d,(hl)
    ex de,hl
    ld a,(hl)
    or a
    ret z
    ld b,a
    inc hl
    ld c,192
mirror_tile:
    push bc
    ld e,(hl)
    inc hl
    ld d,(hl)
    inc hl
    ld a,c
    ld (de),a
    ld d,0
    ld e,c
    ex de,hl
    add hl,hl
    add hl,hl
    add hl,hl
    ex de,hl
    ld b,3
mirror_third:
    push bc
    push hl
    push de
    call write8
    set 5,d
    call write8
    pop de
    pop hl
    ld a,d
    add a,8
    ld d,a
    pop bc
    djnz mirror_third
    ld de,16
    add hl,de
    pop bc
    inc c
    djnz mirror_tile
    ret
