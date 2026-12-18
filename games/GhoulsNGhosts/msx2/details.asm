; Bank 17. All SAT entries arrive in pairs. Never displace a base sprite.
org $8500
    ld a,($e783)
    cp 2
    jr c,inks_ready
    push de
    ld b,a
    ld hl,$ef00
    ld de,$f060
unpack_inks:
    ld a,(hl)
    and 15
    ld c,a
    ld a,(hl)
    ld (hl),c
    rrca
    rrca
    rrca
    rrca
    and 15
    ld (de),a
    inc hl
    inc de
    djnz unpack_inks
    pop de
    ld a,1
    ld ($e783),a
    ld a,($e78f)
    or a
    call nz,restore_blue
    call reset_inks
    jr inks_ready
reset_inks:
    ; A new pose reuses pattern IDs with different line colours.
    push de
    ld hl,$fb80
    ld de,$fb81
    ld (hl),$ff
    ld bc,31
    ldir
    pop de
    ret
inks_ready:
    ld a,($c031)
    dec a
    call z,cast_inks
    ld a,e
    cp 128
    jp z,overflow
    ld a,($e783)
    or a
    ret z
    ld hl,$fb02
rim_loop:
    ld a,e
    cp 128
    ret nc
    ld a,(hl)
    cp 16
    jr nc,rim_next  ; Large effects start with high IDs in reverse SAT order.
    add a,44
    call insert
    jr c,rim_next
    ld a,l
    add a,8
    ld l,a
rim_next:
    ld a,l
    add a,8
    ld l,a
    cp e
    jr c,rim_loop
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
    cp 44
    jr c,lookup_static
    cp 60
    jr c,next
lookup_static:
    ld c,a
    push hl
    ld a,($c06b)
    and 1
    ; Two 128-entry tables, one slot per even pattern number.
    rrca
    srl c
    or c
    ld l,a
    ld h,$88
    ld a,(hl)
    or a
    pop hl
    jr z,next
    dec a
    rrca
    rrca
    rrca
    ld b,a
    and $e0
    ld c,a
    ld a,b
    and 31
    add a,$8a
    ld b,a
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
    ld a,e
    cp 64
    jr c,free_pair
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
free_pair:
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
shift_pair:
    rept 8
    ldd
    endr
    jp pe,shift_pair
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

; The SMS rotates CRAM while the player pose stays fixed. Use local inks
; except for blue. The starting spell uses 5, 6 and 8 for its highlight.
cast_inks:
    call reset_inks
    ld a,($c135)
    or a
    ret nz
    ld a,($c316)
    and 127
    ld c,160
    cp 75
    jp z,fire_wave
    ld hl,$83a0
    cp 76
    jr z,spell
    ld hl,$8900
    cp 80
    jr z,cool_spell
    ld c,192
    ld hl,$8440
    cp 77
    jr z,cool_spell
    ld hl,$9c40
    cp 79
    ret nz
    jr spell
; Both corridor bitmaps leave ink 3 free. Mutate it only for the two
; cyan spells. The first subsequent player upload restores SMS blue.
cool_spell:
    ld a,1
    ld ($e78f),a
    ld a,3
    out ($99),a
    ld a,$90
    out ($99),a
    ld a,7
    out ($9a),a
    out ($9a),a
    jr spell
restore_blue:
    xor a
    ld ($e78f),a
    ld a,3
    out ($99),a
    ld a,$90
    out ($99),a
    ld a,5
    out ($9a),a
    xor a
    out ($9a),a
    ret
spell:
    ; The SAT cache is invalid during a cast. Borrow its first 16 bytes
    ; to translate the live SMS palette once, then invalidate it again.
    push de
    push hl
    ld de,$fb80
    xor a
    ld (de),a
    inc e
    ld hl,$c2d1
    ld b,15
spell_palette:
    push hl
    ld a,(hl)
    or $c0
    ld l,a
    ld h,$89
    ld a,(hl)
    ld (de),a
    inc e
    pop hl
    inc l
    djnz spell_palette
    pop hl
    push hl
    ld de,$ef00
    ld b,c
    ld c,$fb
spell_base:
    ld a,(hl)
    and 15
    or $80
    push bc
    ld b,c
    ld c,a
    ld a,(bc)
    pop bc
    ld (de),a
    inc hl
    inc e
    djnz spell_base
    pop hl
    ld de,$f060
    ld b,128
spell_detail:
    ld a,(hl)
    rrca
    rrca
    rrca
    rrca
    and 15
    or $80
    push bc
    ld b,c
    ld c,a
    ld a,(bc)
    pop bc
    ld (de),a
    inc hl
    inc e
    djnz spell_detail
    pop de
    jp reset_inks
fire_wave:
    ld a,($c2db)
    cp 15
    jr z,hot
    cp 3
    jr z,dim
    jr warm
dim:
    ld a,8
    jr tint
warm:
    ld a,6
    jr tint
hot:
    ld a,5
tint:
    push de
    ld d,a
    ld b,c
    ld hl,$ef00
    call tint_rows
    ld hl,$f060
    ld b,128
    call tint_rows
    pop de
    ret
tint_rows:
    ld a,(hl)
    cp 5
    jr z,highlight
    cp 6
    jr z,highlight
    cp 8
    jr nz,keep_ink
highlight:
    ld (hl),d
keep_ink:
    inc hl
    djnz tint_rows
    ret
