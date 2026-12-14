; Bank 17. All SAT entries arrive in pairs. Never displace a base sprite.
org $8500
    ld a,e
    cp 128
    jp z,overflow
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

; The original orders Arthur first and cycles the actor groups. When
; capacity is exhausted share the remaining entries with the SMS tail.
overflow:
    ld a,($c230)
    cp $d0
    ret z
    ; Repack the complete HUD tail when the last entries overflow.
    ld hl,$c202
hud_search:
    dec l
    ld a,(hl)
    inc l
    cp 248
    jr z,hud_id
    cp 24
    jr nz,hud_next
hud_id:
    ld a,(hl)
    cp $2c
    jr c,hud_next
    cp $3c
    jr c,hud_tail
hud_next:
    inc l
    ld a,l
    cp 192
    jr nc,no_hud
    ld a,(hl)
    cp $d0
    jr z,no_hud
    inc l
    inc l
    jr hud_search
hud_tail:
    dec hl
    dec hl
    ld b,6
    jp copy_tail
no_hud:
    ld hl,$e78a
    inc (hl)
    bit 0,(hl)
    ret z
    ld hl,$fb02
keep_player:
    ld a,(hl)
    cp 28
    jr nc,room
    ld a,l
    add a,8
    ld l,a
    cp 128
    jr c,keep_player
    ret
room:
    ld a,130
    sub l
    rrca
    rrca
    rrca
    ld b,a
    ; Alternate between the first and last overflow block.
    ld hl,$c230
    ld a,($e78a)
    bit 1,a
    jr z,copy_tail
    ld c,0
count_tail:
    ld a,(hl)
    cp $d0
    jr z,back
    inc c
    inc l
    inc l
    inc l
    ld a,l
    cp 192
    jr c,count_tail
back:
    ld a,b
    cp c
    jr c,rewind
    ld hl,$c230
    jr copy_tail
rewind:
    add a,b
    add a,b
    ld c,a
    ld a,l
    sub c
    ld l,a
copy_tail:
    ld de,$fb78
tail_cell:
    ld a,(hl)
    cp $d0
    jr z,end_tail
    ld (de),a
    ld c,a
    inc e
    inc l
    ; VDP SMS R0 = 2Eh in play. Bit 3 shifts all sprites left.
    ld a,($e777)
    sub 8
    add a,(hl)
    push af
    inc l
    pop af
    ld (de),a
    push af
    inc e
    ld a,(hl)
    and $fe
    ld (de),a
    inc e
    inc e
    ld a,c
    add a,8
    ld (de),a
    inc e
    pop af
    ld (de),a
    inc e
    ld a,(hl)
    or 1
    ld (de),a
    inc l
    ld a,e
    sub 14
    ld e,a
    djnz tail_cell
end_tail:
    ld de,$fb80
    ret
