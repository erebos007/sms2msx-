; GNG13E: one preflight + contiguous LDIR runs for unchanged HUD/no actors.
; Fixed GNG11B painter addresses; bank33, upper window. 8-byte stack list,
; saved IX. At most six removable HUD cells; otherwise fall back untouched.
org $a900
entry:
    ld a,($e790)
    or a
    jp nz,miss
    ld a,($e791)
    or a
    jp z,miss
    ld a,($e7a5)
    or a
    jp z,miss
    ld a,($e761)
    ld b,a
    ld a,($e7a4)
    cp b
    jp nz,miss
IFDEF BUSY_ONLY
    call $ff45
    jp z,miss
ENDIF
    push ix
    ld hl,-8
    add hl,sp
    ld sp,hl
    push hl
    pop ix
    ex de,hl
    ld hl,$c200
scan:
    ld a,(hl)
    cp $d0
    jp z,hit
    cp 177
    jr nc,next
    ld c,a
    inc hl
    inc hl
    ld a,(hl)
    dec hl
    dec hl
    cp $2c
    jr c,next
    cp $3c
    jr c,hud
    cp $78
    jr c,next
    cp $f8
    jr nc,next
    ld b,a
    ld a,($c06b)
    or a
    jr z,miss_stack
    ld a,b
    cp 210
    jr c,miss_stack
    jr next
hud:
    ld b,a
    inc hl
    ld a,(hl)
    dec hl
    cp 24
    jr z,bar
    cp 248
    jr nz,next
    ld a,5
    jr check_id
bar:
    ld a,c
    rrca
    rrca
    rrca
    rrca
    and 15
    cp 5
    jr nc,next
check_id:
    push hl
    add a,$a8
    ld l,a
    ld h,$e7
    ld a,(hl)
    pop hl
    cp b
    jr nz,miss_stack
    ld a,e
    sub ixl
    cp 6
    jr nc,miss_stack
    ld a,l
    ld (de),a
    inc de
next:
    inc hl
    inc hl
    inc hl
    ld a,l
    cp $c0
    jr c,scan
miss_stack:
    ld hl,8
    add hl,sp
    ld sp,hl
    pop ix
miss:
    call $a469
    jp $a4b9
hit:
    ; No bitmap work. Record endpoint and compact only if any HUD cells.
    ld a,e
    cp ixl
    jr z,finish
    ld a,l
    ld (de),a
    inc de
    ld a,$ff
    ld (de),a
    ld hl,$c200
    ld de,$c200
run:
    ld a,(ix+0)
    sub l
    ld c,a
    ld b,0
    ld a,(ix+1)
    cp $ff
    jr z,last
    ld a,c
    or a
    jr z,skip
    ; Don't copy an initial identical source/destination segment.
    ld a,l
    cp e
    jr nz,move
    add hl,bc
    ex de,hl
    add hl,bc
    ex de,hl
    jr skip
move:
    ldir
skip:
    inc hl
    inc hl
    inc hl
    inc ix
    jr run
last:
    inc c
    ldir
finish:
    ld a,2
    ld ($e7a7),a
    ld hl,8
    add hl,sp
    ld sp,hl
    pop ix
    ret
