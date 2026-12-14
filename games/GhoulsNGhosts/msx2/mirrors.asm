; Runs in bank 31 after the terrain decoder. No game RAM is rewritten.
org $8000
IFDEF BITMAP
    ld a,($c06b)
    cp 2
    jr nc,normal_mirrors
    ld hl,8
    ld de,2040
    or a
    jr z,select_world
    ld hl,2312
    ld de,3576
select_world:
    ld ($e779),hl
    ld ($e77b),de
    ld hl,$a000
    ld de,$fc00
    ld bc,$3e0
    ldir
    ld hl,helpers
    ld de,$fba0
    ld bc,helpers_end-helpers
    ldir
    jp $fc00
normal_mirrors:
IFDEF WIDE
    cp 22
    jr nc,no_world
    ld ($e74b),a
    ld ($e76f),a
    xor a
    ld ($e74c),a
    ret
no_world:
ENDIF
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

IFDEF BITMAP
; After SAT and colour ID shadow. Limit displayed travel to
; two pixels per refresh. Game simulation and page prediction stay independent.
helpers:
    ; Smooth 1..3 px of camera error. Catch up at 2 px beyond that.
    ; Rebase follows at FBC9. Neither routine writes SMS world coordinates.
    phase $fba0
    push af
    ld hl,($e786)
    ld a,($c05e)
    sub l
    cp 4
    jr c,slow
    cp $fd
    jr c,fast
slow:
    or a
    jr z,step
    rlca
    sbc a,a
    or 1
    jr step
fast:
    rlca
    sbc a,a
    and $fc
    add a,2
step:
    ld e,a
    rlca
    sbc a,a
    ld d,a
    add hl,de
    ld ($e786),hl
    pop af
    ret
    defs 41-($-$fba0)
; Rebase even a queued SAT. Its full upload can fall after the page change.
    ld a,($e736)
    or a
    ret z
    ld c,a
    rrca
    rrca
    ld b,a
    ld a,($e764)
    ld e,a
    ld a,($e778)
    sub e
    ld e,a
    ld hl,$fb01
shift_x:
    ld a,(hl)
    add a,e
    ld (hl),a
    inc l
    inc l
    inc l
    inc l
    djnz shift_x
    xor a
    out ($99),a
    ld a,$5e
    out ($99),a
    ld b,c
    ld c,$98
    ld l,0
; Entries are always pairs of 4-byte attributes.
sat_burst:
    rept 4
    outi
    endr
    jr nz,sat_burst
    ret
    dephase
helpers_end:
    assert helpers_end-helpers <= 96
ENDIF
