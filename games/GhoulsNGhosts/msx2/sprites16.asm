; Bank 32, lower window. R#1.SI applies to every entry in the SAT.
org $8400
defc active=$e78e
defc cached=$e78d
defc sat=$fb00
defc temp=$fb80
    ld a,($e760)
    or a
    jr z,check_zone
    ld a,($c031)
    dec a
    jr nz,normal_mode
    ld a,($c317)
    and 127
    sub 75
    cp 6
    jr nc,legacy_sat
normal_mode:
    call $9f80
    jr game_sat
check_zone:
    ld a,($e74b)
    or a
    jr nz,game_sat
legacy_sat:
    xor a
    ld (active),a
    dec a
    ld (cached),a
    ld a,7
    ld b,0
    jp mode
game_sat:
    ld a,1
    ld (active),a
    ld de,sat
    ld hl,$c200
    ld a,(hl)
    cp $d0
    jp z,finish
    call $87c0
    ld l,a
    ld h,0
    add hl,hl
    add hl,hl
    ld bc,$8800
    ld a,($e760)
    or a
    jr nz,dir_ready
    ld b,$8c
dir_ready:
    add hl,bc
    ld a,(hl)
    or a
    jr z,no_player
    ld ($7800),a
    inc hl
    ld a,(hl)
    inc hl
    ld c,(hl)
    inc hl
    ld b,(hl)
    ld h,c
    ld l,a
    ld a,($c202)
    cp (hl)
    jr nz,no_player
    push bc ; SMS descriptor cell count in B, saved across uploads
    inc hl
    ld b,(hl)
    inc hl
    ld a,($c03b)
    and 7
    ld c,a
    ld a,($c200)
    add a,c
    ld c,a
    ld a,b
    push af
    push bc
    ld a,($c201)
    call adjust
    pop bc
    ld b,a
coordinates:
    ld a,(hl)
    add a,c
    ld (de),a
    inc hl
    inc e
    ld a,(hl)
    add a,b
    ld (de),a
    inc hl
    inc e
    ld a,e
    and $fc
    ld (de),a
    inc e
    inc e
    pop af
    dec a
    push af
    jr nz,coordinates
    pop af
    call $87c0
    ld b,a
    ld a,(cached)
    cp b
    jr nz,refresh_player
    ld a,b
    and 127
    sub 75
    cp 6
    jr nc,player_ready
    ; Six spell poses share the cached pattern, but colours may animate.
    push de
    ld d,0
    ex de,hl
    add hl,hl
    add hl,hl
    add hl,hl
    add hl,de
    pop de
    call upload_colours
    jr player_ready
refresh_player:
    call upload
player_ready:
    pop bc
    ld hl,$c200
skip_player:
    ld a,(hl)
    cp $d0
    jr z,finish
    inc hl
    inc hl
    ld a,(hl)
    cp 28
    jr nc,first_object
    inc hl
    djnz skip_player
    jr objects
first_object:
    dec hl
    dec hl
    jr objects
no_player:
    ld hl,$c200
    ld a,$ff
    ld (cached),a
objects:
    ld a,(hl)
    cp $d0
    jr z,finish
    ld a,($c03b)
    and 7
    add a,(hl)
    ld (de),a
    inc hl
    inc e
    ld a,(hl)
    call adjust
    ld (de),a
    inc hl
    inc e
    ld a,e
    and $fc
    ld (de),a
    ld a,(hl)
    inc hl
    call $8381 ; compact compatible lance cells, otherwise ordinary live cell
    nop
    nop
    nop
    nop
    ld a,e
    add a,4
    ld e,a
    cp 128
    jr c,objects
finish:
    ld a,e
    ld ($e736),a
    ld b,a
    cp 128
    jr z,full
    ld a,$d8
    ld (de),a
    inc b
full:
    xor a
    out ($99),a
    ld a,$5e
    out ($99),a
    ld hl,sat
    ld c,$98
    otir
    ld a,8
    ld b,2
mode:
    out ($99),a
    ld a,$86
    out ($99),a
    ld a,($e731)
    or b
    out ($99),a
    ld a,$81
    out ($99),a
    ret
adjust:
    ld c,a
    ld a,($e760)
    or a
    ld a,($e777)
    jr z,add_x
    sub 8
add_x:
    add a,c
    ret
upload:
    ld a,b
    ld (cached),a
    call patterns
    xor a
    out ($99),a
    ld a,$40
    out ($99),a
    ld a,e
    ld c,$98
write_block:
    ld b,32
    otir
    sub 4
    jr nz,write_block
upload_colours:
    xor a
    call page
    xor a
    out ($99),a
    ld a,$5c
    out ($99),a
    ld a,e
    add a,a
    add a,a
    ld b,a
    ld a,($e760)
    or a
    jr z,zone_inks
    ld a,($c317)
    and 127
    sub 75
    cp 6
    jp c,$9f00
    otir
    ret
zone_inks:
    ; The second directory keeps SMS indices. Use this zone's sprite map.
    push de
    ld a,($e74b)
    ld e,a
    ld d,0
    ex de,hl
    add hl,hl
    add hl,hl
    add hl,hl
    add hl,hl
    ld a,h
    add a,$86
    ld h,a
    ex de,hl
    ld c,e
line_ink:
    ld a,(hl)
    inc hl
    or c
    ld e,a
    ld a,(de)
    out ($98),a
    djnz line_ink
    pop de
    ret
patterns:
    ld a,1
page:
    out ($99),a
    ld a,$8e
    out ($99),a
    ret
; Expand a live 8x16 SMS object into the left column of one slot.
cell:
    and $fe
    ld l,a
    ld h,0
    add hl,hl
    add hl,hl
    add hl,hl
    ld a,l
    out ($99),a
    ld a,h
    add a,$38
    out ($99),a
    ld bc,$ef00
    add hl,bc
    push hl
    ld hl,temp
    ld bc,$1098
    inir
    call patterns
    ld l,e
    ld h,0
    add hl,hl
    add hl,hl
    push hl
    add hl,hl
    ld a,l
    out ($99),a
    ld a,h
    or $40
    out ($99),a
    ld hl,temp
    ld b,16
    otir
    xor a
    ld b,16
blank:
    out ($98),a
    djnz blank
    call page
    pop hl
    ld a,l
    out ($99),a
    ld a,h
    add a,$5c
    out ($99),a
    pop hl
    ; A clipped player can use the live-cell fallback. Strip accent
    ; nibbles so they cannot enable EC or CC on the V9938.
    ld b,16
live_ink:
    ld a,(hl)
    inc hl
    and 15
    out ($98),a
    djnz live_ink
    ret
