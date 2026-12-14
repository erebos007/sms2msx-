org $a400
    jp erase
    jp draw
defc used=$e790
defc loaded=$e791
defc cmd=$e792
defc records=$e7b0
defc next=$e7a2
defc owner=$e7a4
wait_ce:
    ld a,2
    out ($99),a
    ld a,$8f
    out ($99),a
busy:
    in a,($99)
    rra
    jr c,busy
    xor a
    out ($99),a
    ld a,$8f
    out ($99),a
    ret
send:
    ld (cmd+14),a
    call wait_ce
    ld a,32
    out ($99),a
    ld a,$91
    out ($99),a
    ld hl,cmd
    ld bc,$0f9b
    rept 15
    outi
    endr
    ret
blank:
    defw 0,0,0,0,8,16
    defb 0,0,$90
init:
    ld hl,blank
    ld de,cmd
    ld bc,15
    ldir
    ret
erase:
    ld a,(used)
    or a
    ret z
    ld b,a
    xor a
    ld (used),a
    ld a,($e761)
    ld hl,owner
    cp (hl)
    ret nz
    ld a,b
    add a,a
    add a,$ae
    ld l,a
    ld h,$e7
back:
    push bc
    ld a,(hl)
    ld (cmd+4),a
    inc hl
    ld a,(hl)
    ld (cmd+6),a
    dec hl
    dec hl
    dec hl
    push hl
    ld a,($e761)
    ld (cmd+7),a
    ld hl,1008
    ld (cmd+2),hl
    ld a,b
    dec a
    add a,a
    add a,a
    add a,a
    add a,a
    ld (cmd),a
    ld a,10
    ld (cmd+8),a
    ld a,$d0
    call send
    pop hl
    pop bc
    djnz back
    jp wait_ce
draw:
    ld a,($c06b)
    or a
    ret nz
    call erase
    ld a,2
    out ($99),a
    ld a,$8f
    out ($99),a
    in a,($99)
    rra
    ld a,0
    out ($99),a
    ld a,$8f
    out ($99),a
    ret c
    ld a,(loaded)
    or a
    jr nz,start
    call wait_ce
    call init
    ld a,7
    out ($99),a
    ld a,$8e
    out ($99),a
    xor a
    out ($99),a
    ld a,$60
    out ($99),a
    ld hl,$a680
    ld c,$98
    ld d,8
    ld b,0
upload:
    otir
    dec d
    jr nz,upload
    ld de,$6800
extra_row:
    ld a,e
    out ($99),a
    ld a,d
    out ($99),a
    ld b,16
    otir
    ld a,e
    xor $80
    ld e,a
    jr nz,extra_row
    inc d
    ld a,d
    cp $70
    jr c,extra_row
    xor a
    out ($99),a
    ld a,$8e
    out ($99),a
    ld a,1
    ld (loaded),a
start:
    ld a,($e761)
    ld (owner),a
    ld hl,$c200
    ld de,$c200
loop:
    ld a,(hl)
    cp $d0
    jp z,done
    cp 177
    jp nc,keep
    inc hl
    ld a,($e777)
    sub 8
    add a,(hl)
    ld c,a
    inc hl
    ld a,(hl)
    dec hl
    dec hl
    cp $78
    jp c,keep
    cp $c0
    jp nc,keep
    ld b,a
    ; R18 compensation can move the leftmost cell to a negative X.
    ; Clip the source pixels, never wrap a new enemy to the right edge.
    xor a
    ld (next),a
    ld a,c
    cp 247
    jr c,visible
    inc hl
    ld a,(hl)
    dec hl
    cp 16
    jp nc,keep
    ld a,c
    neg
    cp 8
    jp nc,hidden
    ld (next),a
    ld c,0
visible:
    ld a,(used)
    cp 16
    jp nc,keep
    push de
    push hl
    ld a,(hl)
    inc a
    ld (cmd+2),a
    ld a,c
    ld (cmd),a
    ld a,(owner)
    ld (cmd+3),a
    ld a,(used)
    inc a
    ld (used),a
    add a,a
    add a,$ae
    ld l,a
    ld h,$e7
    ld (hl),c
    inc l
    ld a,(cmd+2)
    ld (hl),a
    ld a,(used)
    dec a
    add a,a
    add a,a
    add a,a
    add a,a
    ld (cmd+4),a
    ld hl,1008
    ld (cmd+6),hl
    push bc
    ld a,10
    ld (cmd+8),a
    ld a,$d0
    call send
    ld hl,(cmd)
    ld (cmd+4),hl
    ld hl,(cmd+2)
    ld (cmd+6),hl
    pop bc
    ld a,b
    sub $78
    and $fe
    add a,a
    add a,a
    ld (cmd),a
    ld hl,960
    jr nc,row_ok
    ld l,$d0
row_ok:
    ld (cmd+2),hl
    ld a,(next)
    ld hl,cmd
    add a,(hl)
    ld (hl),a
    ld a,(next)
    neg
    add a,8
    ld (cmd+8),a
    ld a,$98
    call send
    pop hl
    pop de
hidden:
    inc hl
    inc hl
    inc hl
    jr advance
keep:
    ldi
    ldi
    ldi
advance:
    ld a,l
    cp $c0
    jp c,loop
done:
    ld a,$d0
    ld (de),a
    ret
