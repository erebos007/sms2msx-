; Bank33, $B000. Conservative whole-list admission for corridor SAT.
; Only use hardware-only actor presentation when ALL cells fit. Counts
; every remaining source cell except exact bitmap HUD cells. Player bound
; generated from actual normal and alternate 16x16 pose records.
; FB00-FB7F scratch (SAT buffer) is overwritten by sprites16.
; Count pairs of raster lines conservatively; odd top spans nine pairs.
; Do not touch FB80-FBFF: live scratch and resident scrolling code.
; Caller owns VDP; no VDP accesses, no SMS state changes.
org $b000
    ld a,($e769)
    or a
    jp z,reject
    ld a,($c031)
    dec a
    jr nz,mode_ok
    ld a,($c317)
    and 127
    sub 75
    cp 6
    jp nc,reject
mode_ok:
    ld hl,$fb00
    ld de,$fb01
    ld (hl),0
    ld bc,127
    ldir
    ld a,($c317)
    ld l,a
    ld h,0
    add hl,hl
    add hl,hl
    ld de,$b100
    add hl,de
    ld a,(hl)
    or a
    jp z,reject
    ld b,a
    inc hl
    ld a,($c202)
    cp (hl)
    jr nz,reject
    inc hl
    ld d,(hl)
    inc hl
    ld a,8
    sub (hl)
    jr c,reject
    ld c,a
    ld hl,$c200
player_prefix:
    ld a,(hl)
    cp $d0
    jp z,reject
    inc hl
    inc hl
    ld a,(hl)
    cp 28
    jp nc,reject
    inc hl
    djnz player_prefix
remaining:
    ld a,l
    cp $c0
    jp nc,reject
    ld a,(hl)
    cp $d0
    jr z,accept
    ; Exact HUD filter in paint.asm: only cells that will be removed
    ; in fallback=1 can be omitted from this conservative count.
    cp 177
    jr nc,count_cell
    push hl
    inc hl
    inc hl
    ld a,(hl)
    cp $2c
    jr c,not_hud
    cp $3c
    jr nc,not_hud
    dec hl
    ld a,(hl)
    cp 248
    jr z,hud
    cp 24
    jr nz,not_hud
    dec hl
    ld a,(hl)
    cp 80
    jr nc,not_hud
hud:
    pop hl
    inc hl
    inc hl
    inc hl
    jr remaining
not_hud:
    pop hl
count_cell:
    inc d
    ld a,d
    cp 33
    jp nc,reject
    ld a,(hl)
    inc hl
    inc hl
    inc hl
    push hl
    inc a
    ld b,8
    srl a
    jr nc,even_top
    inc b
even_top:
    ld l,a
    ld h,$fb
row:
    inc (hl)
    ld a,c
    cp (hl)
    jr c,reject_row
    inc l
    res 7,l
    djnz row
    pop hl
    jr remaining
reject_row:
    pop hl
reject:
    xor a
    ret
accept:
    ld a,1
    ret
