; Bank 32, first ASCII8 window. The second window selects one of the
; two packed 256-tile sets for the zone. Interrupts are already disabled.
org $8000
defc dirty=$e704
defc oldx=$e705
defc oldy=$e706
defc zone=$e74b
defc page=$e74c
defc target=$e74d
defc left=$e74f
defc dx=$e761
defc dy=$e762
defc row=$e763
defc column=$e764
defc force=$e765
defc xedge=$e766
defc yedge=$e767
defc lastbank=$e768
defc source=$e769
defc command=$e790

    ld a,(zone)
    or a
    jp z,legacy
    ld a,($c03b)
    and 7
    out ($99),a
    ld a,$97
    out ($99),a
    ld a,($c037)
    and 7
    ld ($e777),a
    out ($99),a
    ld a,$92
    out ($99),a
    ld a,($c037)
    and $f8
    ld b,a
    ld a,(oldx)
    ld c,a
    ld a,b
    ld (oldx),a
    sub c
    ld (dx),a
    ld a,($c03b)
    and $f8
    cp 224
    jr c,normalized
    sub 224
normalized:
    ld b,a
    ld a,(oldy)
    ld c,a
    ld a,b
    ld (oldy),a
    sub c
    cp 216
    jr nz,not_up
    ld a,-8
not_up:
    cp 40
    jr nz,vertical
    ld a,b
    or a
    ld a,40
    jr nz,vertical
    ld a,8
vertical:
    ld (dy),a
    ld c,a
    ld a,(dx)
    or c
    ld c,a
    ld a,(page)
    or a
    jr z,first
    ld (target),a
    ld a,c
    or a
    jr nz,scroll
    ld a,(dirty)
    or a
    ret z
    ld a,255
    ld (xedge),a
    ld (yedge),a
    xor a
    ld (force),a
    jr render
first:
    ; Select 64K DRAM chips before uploading the first hidden page.
    ; R8.VR=0 aliases the bitmap with the SAT and sprite patterns.
    ld a,$28
    out ($99),a
    ld a,$88
    out ($99),a
    ld a,2
    ld (target),a
redraw:
    ld a,1
    ld (force),a
    jr render
scroll:
    ld a,(page)
    xor 1
    ld (target),a
    call overlap
    jr c,redraw
    xor a
    ld (force),a
render:
    xor a
    ld (dirty),a
    ld (row),a
    ld (lastbank),a
    ld a,(zone)
    add a,a
    add a,64
    ld (source),a
    ld a,(oldx)
    rrca
    rrca
    rrca
    ld (left),a
    ld a,(oldy)
    ld l,a
    ld h,0
    add hl,hl
    add hl,hl
    add hl,hl
    ld a,h
    add a,$e0
    ld h,a
    ld a,(left)
    or l
    ld l,a
next_row:
    push hl
    ld a,(target)
    add a,a
    ld b,a
    ld a,(row)
    rlca
    and 1
    or b
    call set14
    xor a
    ld (column),a
    ld a,(row)
    ld b,a
    ld a,(yedge)
    cp b
    jr z,all
    ld a,(force)
    or a
    jr nz,all
    ld a,(xedge)
    jr walk
all:
    ld a,254
walk:
    ld c,a
    ld b,32
next_tile:
    set 5,l
    ld a,(hl)
    bit 7,a
    jr nz,paint
    bit 0,c
    jr nz,skip
    ld a,c
    cp 254
    jr z,paint
    ld a,(column)
    cp c
    jr nz,skip
paint:
    res 7,(hl)
    ld a,(hl)
    res 5,l
    push hl
    push bc
    call tile
    pop bc
    pop hl
skip:
    res 5,l
    inc l
    res 5,l
    ld a,(column)
    add a,8
    ld (column),a
    djnz next_tile
    pop hl
    ld a,l
    add a,64
    ld l,a
    jr nc,no_wrap
    inc h
    ld a,h
    cp $e7
    jr c,no_wrap
    ld h,$e0
no_wrap:
    ld a,(row)
    add a,8
    ld (row),a
    cp 200
    jr nz,next_row
    xor a
    call set14
    ld a,(page)
    or a
    jr nz,flip
    ld a,6
    out ($99),a
    ld a,$80
    out ($99),a
flip:
    ld a,(target)
    ld (page),a
    rrca
    rrca
    rrca
    or 31
    out ($99),a
    ld a,$82
    out ($99),a
    ret
set14:
    out ($99),a
    ld a,$8e
    out ($99),a
    ret
tile:
    ld c,a
    and 1
    ld b,a
    ld a,(source)
    or b
    ld b,a
    ld a,(lastbank)
    cp b
    jr z,mapped
    ld a,b
    ld ($7800),a
    ld (lastbank),a
mapped:
    ld a,(hl)
    rrca
    rrca
    rrca
    ld h,a
    and $e0
    ld l,a
    ld a,h
    and 31
    or $a0
    ld h,a
    ld a,(column)
    rrca
    ld e,a
    ld a,(row)
    rrca
    and $3f
    or $40
    ld d,a
    ld a,c
    and 14
    jr nz,special
    ld bc,$2098
fast_line:
    ld a,e
    out ($99),a
    ld a,d
    out ($99),a
    rept 4
    outi
    endr
    ld a,e
    xor $80
    ld e,a
    bit 7,e
    jr nz,fast_line
    inc d
    ld a,b
    or a
    jr nz,fast_line
    ret
special:
    ld b,8
    bit 2,c
    jr z,slow_line
    ld a,l
    add a,28
    ld l,a
slow_line:
    ld a,e
    out ($99),a
    ld a,d
    out ($99),a
    push bc
    push de
    push hl
    ld a,(zone)
    add a,$60
    ld e,a
    ld d,$87
    ld a,(de)
    bit 3,c
    jr nz,alt
    ld a,$90
alt:
    ld d,a
    ld b,4
    bit 1,c
    jr z,forward
    inc l
    inc l
    inc l
backward:
    ld a,(hl)
    rlca
    rlca
    rlca
    rlca
    ld e,a
    ld a,(de)
    out ($98),a
    dec l
    djnz backward
    jr finish_line
forward:
    ld e,(hl)
    ld a,(de)
    out ($98),a
    inc l
    djnz forward
finish_line:
    pop hl
    pop de
    pop bc
    ld a,4
    bit 2,c
    jr z,down
    neg
down:
    add a,l
    ld l,a
    ld a,e
    add a,128
    ld e,a
    jr nc,same
    inc d
same:
    djnz slow_line
    ret

; Shift the overlapping rectangle to the hidden page. Only the newly
; exposed strip(s) and SMS writes need CPU transfers on the next pass.
overlap:
    ld hl,params
    ld de,command
    ld bc,15
    ldir
    ld a,(page)
    ld (command+3),a
    xor 1
    ld (command+7),a
    ld a,255
    ld (xedge),a
    ld (yedge),a
    ld a,(dx)
    or a
    jr z,vertical_move
    ld hl,248
    ld (command+8),hl
    cp 8
    jr nz,right
    ld (command),a
    ld a,248
    ld (xedge),a
    jr vertical_move
right:
    cp -8
    jr nz,large_move
    ld a,8
    ld (command+4),a
    xor a
    ld (xedge),a
vertical_move:
    ld a,(dy)
    or a
    jr z,copy
    ld hl,192
    ld (command+10),hl
    cp 8
    jr nz,up
    ld (command+2),a
    ld a,192
    ld (yedge),a
    jr copy
up:
    cp -8
    jr nz,large_move
    ld a,8
    ld (command+6),a
    xor a
    ld (yedge),a
copy:
    ld a,32
    out ($99),a
    ld a,$91
    out ($99),a
    ld hl,command
    ld bc,$0f9b
    otir
    ld a,2
    out ($99),a
    ld a,$8f
    out ($99),a
wait_ce:
    in a,($99)
    rra
    jr c,wait_ce
    xor a
    out ($99),a
    ld a,$8f
    out ($99),a
    ret
large_move:
    scf
    ret
params:
    defw 0,0,0,0,256,200
    defb 0,0,$d0
legacy:
    ld a,($c03b)
    and 7
    out ($99),a
    ld a,$97
    out ($99),a
    ld a,($c037)
    and 7

    ld ($e777),a

    out ($99),a
    ld a,$92
    out ($99),a
    ld a,($c037)
    rrca
    rrca
    rrca
    and 31
    ld c,a
    ld hl,oldx
    cp (hl)
    ld (hl),a
    jr nz,refresh
    ld a,($c03b)
    and $f8
    ld hl,oldy
    cp (hl)
    jr nz,refresh
    ld a,(dirty)
    or a
    ret z
refresh:
    xor a
    ld (dirty),a
    ld a,($c03b)
    and $f8
    ld (oldy),a
    ld l,a
    ld h,0
    add hl,hl
    add hl,hl
    add hl,hl
    ld b,$e0
    add hl,bc
    ld a,h
    cp $e7
    jr c,row_ok
    sub 7
    ld h,a
row_ok:
    xor a
    out ($99),a
    ld a,$58
    out ($99),a
    ld a,25
    ld de,32
    ld c,$98
pntrow:
    rept 32
    outi
    endr
    add hl,de
    bit 2,h
    jr z,rownext
    push af
    ld a,h
    cp $e7
    jr c,nowrap
    sub 7
    ld h,a
nowrap:
    pop af
rownext:
    dec a
    jr nz,pntrow
    ret
