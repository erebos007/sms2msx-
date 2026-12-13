; Bank 17. All SAT entries arrive in pairs. Never displace a base sprite.
org $8500
    ld a,($e783)
    or a
    ret z
    ld hl,$fb02
find_player:
    ld a,(hl)
    cp 2
    jr z,player
    ld a,l
    add a,8
    ld l,a
    cp e
    jr c,find_player
    jr objects
player:
    ld a,20
    call insert
    jr c,objects
    ld hl,$e781
    inc (hl)
objects:
    ld a,e
    cp 128
    ret nc
    ld a,22
    ld ($e788),a
    ld hl,$fb02
scan:
    ld a,(hl)
    cp 28
    jr c,next
    ld c,a
    push hl
    ld l,c
    ld a,($c06b)
    and 1
    add a,$88
    ld h,a
    ld c,(hl)
    inc l
    ld b,(hl)
    pop hl
    ld a,b
    or a
    jr z,next
    push bc
    ld a,($e788)
    call insert
    pop bc
    jr c,next
    push hl
    push de
    ld a,($e788)
    rlca
    rlca
    rlca
    out ($99),a
    ld e,a
    ld d,$ef
    ld a,$78
    out ($99),a
    ld h,b
    ld l,c
    ld bc,$1098
    otir
    ld bc,16
    ldir
    ld hl,$e789
    inc (hl)
    pop de
    pop hl
    ld a,e
    cp 128
    ret nc
    ld a,($e788)
    add a,2
    cp 28
    ret nc
    ld ($e788),a
    ld a,l
    add a,8
    ld l,a
next:
    ld a,l
    add a,8
    ld l,a
    cp e
    jr c,scan
    ret

; HL points to the pattern byte. Reject any possible ninth sprite along
; the entire 16-line cell, including sprites crossing the Y wrap.
insert:
    push hl
    push af
    dec l
    dec l
    ld b,(hl)
    ld l,0
    ld c,8
check:
    ld a,(hl)
    sub b
    add a,15
    cp 31
    jr nc,advance
    dec c
    jr z,full
advance:
    ld a,l
    add a,8
    ld l,a
    cp e
    jr c,check
    pop af
    pop hl
    push hl
    push af
    dec l
    dec l
    ld a,e
    sub l
    ld c,a
    ld b,0
    ex de,hl
    dec hl
    ld d,h
    ld a,l
    add a,8
    ld e,a
    push de
    lddr
    pop de
    inc de
    pop af
    pop hl
    ld (hl),a
    inc a
    inc l
    inc l
    inc l
    inc l
    ld (hl),a
    dec l
    dec l
    dec l
    dec l
    or a
    ret
full:
    pop af
    pop hl
    scf
    ret
