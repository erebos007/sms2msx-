org $a400
    jp hud_scroll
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
IFDEF WIDE
    jr nc,ready
    ; A busy overlap transfer must not force a full SMS SAT into 16 cells.
    ld a,($c230)
    cp $d0
    jp z,filter_only
    call wait_ce
ready:
ELSE
    jp c,filter_only
ENDIF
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
IFDEF WIDE
    ld hl,$8000
    ld a,($c06b)
    or a
    jr z,upload_start
    ld hl,$9200
upload_start:
ELSE
    ld hl,$a800
ENDIF
    ld c,$98
IFDEF WIDE
    ld d,16
ELSE
    ld d,8
ENDIF
    ld b,0
upload:
    otir
    dec d
    jr nz,upload
IFDEF WIDE
    ld de,$7010
ELSE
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
    ld de,$6810
ENDIF
upload_hud:
    ld a,e
    out ($99),a
    ld a,d
    out ($99),a
    ld b,32
    otir
    ld a,e
    xor $80
    ld e,a
IFNDEF WIDE
    jr nz,upload_hud_next
upload_hud_next:
ENDIF
    bit 7,e
    jr nz,upload_hud
    inc d
    ld a,d
IFDEF WIDE
    cp $78
ELSE
    cp $70
ENDIF
    jr c,upload_hud
    xor a
    ld (hud_live),a
    ld (copied),a
    xor a
    out ($99),a
    ld a,$8e
    out ($99),a
    ld a,1
    ld (loaded),a
start:
    call hud_prepare
IFDEF WIDE
    call $b000 ; hardware-only when conservative admission proves safe
ELSE
    ld a,($c06b)
ENDIF
    ld (fallback),a
    jr scan_all
filter_only:
    ld a,2
    ld (fallback),a
scan_all:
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
    cp $2c
    jp c,keep
    cp $3c
    jp c,hud_cell
    cp $78
    jp c,keep
IFDEF WIDE
    cp $f8
ELSE
    cp $c0
ENDIF
    jp nc,keep
IFDEF WIDE
    ld b,a
    ld a,($c06b)
    or a
    ld a,b
    jr z,first_zone
    cp 210
    jp nc,keep
first_zone:
ENDIF
    ld b,a
    ld a,(fallback)
    or a
    jp nz,keep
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

defc hud_live=$e7a5
defc copied=$e7a6
defc fallback=$e7a7
defc hud_ids=$e7a8
; Blank page 0 below the sprite tables. Back up the two vertical strips.
hud_prepare:
    ld a,(hud_live)
    or a
    ret nz
    call init
    ld hl,hud_ids
    ld b,6
clear_ids:
    ld (hl),0
    inc hl
    djnz clear_ids
    ld a,($e761)
prepare_page:
    ld (cmd+3),a
    ld a,1
    ld (hud_live),a
    ld (cmd+2),a
    ld hl,160
    ld (cmd+6),hl
    ld a,16
    ld (cmd),a
    call backup_x
    ld (cmd+4),a
    ld a,80
    ld (cmd+10),a
    ld a,$d0
    call send
    ld a,65
    ld (cmd+2),a
    ld a,240
    ld (cmd),a
    call backup_x
    ld (cmd+4),a
    ld a,16
    ld (cmd+10),a
    ld a,$d0
    call send
    jp init
hud_scroll:
    call erase
    ld a,(loaded)
    or a
    ret z
    ld a,(hud_live)
    or a
    ret z
    ld a,($e769)
    cp 7
    jr z,commit_hud
    ld a,1
    ld (copied),a
    ret
backup_x:
    ld b,a
    ld a,(cmd+3)
    rrca
    and 128
    xor b
    ret
commit_hud:
    call init
    ld a,(copied)
    or a
    jr z,clean
    ld a,($e761)
    xor 1
    ld (cmd+7),a
    ld a,($e768)
    or a
    ld c,16
    jr z,to_back
    ld c,-16
to_back:
    call restore_strips
clean:
    xor a
    ld (copied),a
    call init
    ld a,($e761)
    xor 1
    ld (owner),a
    call prepare_page
    ld hl,hud_ids
    ld de,$0601
replay:
    ld b,(hl)
    inc hl
    ld a,b
    or a
    jr z,advance_hud
    push hl
    push de
    ld c,16
    ld a,d
    cp 1
    jr nz,charge
    ld c,240
    ld e,65
charge:
    ld a,e
    call draw_cell
    pop de
    pop hl
advance_hud:
    ld a,e
    add a,16
    ld e,a
    dec d
    jr nz,replay
    call init
    ld a,($e761)
    ld (cmd+7),a
    ld c,0
    call restore_strips
    jp wait_ce
restore_x:
    ld b,a
    ld a,($e761)
    rrca
    and 128
    xor b
    ld (cmd),a
    ld a,b
    ret
restore_strips:
    ld a,160
    ld (cmd+2),a
    ld a,1
    ld (cmd+6),a
    ld a,16
    call restore_x
    add a,c
    ld (cmd+4),a
    ld a,80
    ld (cmd+10),a
    push bc
    ld a,$d0
    call send
    pop bc
    ld a,240
    call restore_x
    add a,c
    ret z
    ld (cmd+4),a
    ld a,65
    ld (cmd+6),a
    ld a,16
    ld (cmd+10),a
    ld a,$d0
    jp send
hud_cell:
    ld b,a
    inc hl
    ld a,(hl)
    dec hl
    cp 24
    jr z,bar
    cp 248
    jp nz,keep
    ld c,240
    ld a,5
    jr got_id
bar:
    ld c,16
    ld a,(hl)
    rrca
    rrca
    rrca
    rrca
    and 15
    cp 5
    jp nc,keep
got_id:
    push hl
    ld l,a
    ld a,(fallback)
    cp 2
    jr z,unchanged
    ld a,l
    add a,$a8
    ld l,a
    ld h,$e7
    ld a,(hl)
    cp b
    jr z,unchanged
    ld (hl),b
    pop hl
    push hl
    push de
    ld a,(hl)
    inc a
    call draw_cell
    pop de
unchanged:
    pop hl
    jp hidden
draw_cell:
    ld (cmd+6),a
    ld a,(owner)
    ld (cmd+7),a
    ld a,c
    ld (cmd+4),a
IFDEF WIDE
    ld hl,992
ELSE
    ld hl,976
ENDIF
    ld (cmd+2),hl
    ld a,b
    sub $2c
    add a,a
    add a,a
    add a,32
    ld (cmd),a
    ld a,8
    ld (cmd+8),a
    ld a,$98
    jp send
