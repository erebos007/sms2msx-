; Zone 0, fixed Y. Code replaces the unused mirror LUT for this zone.
org $fc00
    jp enter5
    jp present5
    jp leave5
    jp resume5
    jp sprite_inks
defc enabled=$e760
defc front=$e761
defc origin=$e762
defc target_x=$e764
defc column=$e766
defc edge=$e768
defc part=$e769
defc flips=$e76a
defc busy=$e76b
defc calls=$e76c
defc backlog=$e76d
enter5:
    ld a,$28
    out ($99),a
    ld a,$88
    out ($99),a
    xor a
    ld (part),a
    ld (flips),a
    ld (busy),a
    ld (calls),a
    ld (backlog),a
    inc a
    ld (enabled),a
    ld ($e76f),a
    inc a
    ld (front),a
    ld hl,8
    ld (origin),hl
    ld a,6
    out ($99),a
    ld a,$80
    out ($99),a
    ld a,$5f
    out ($99),a
    ld a,$82
    out ($99),a
    ld a,4
    call set14
    xor a
    out ($99),a
    ld a,$40
    out ($99),a
    ld a,32
    call switch
    ld hl,$8000
    ld d,64
    call send_image
    ld a,33
    call switch
    ld hl,$8000
    ld d,32
    call send_image
    xor a
    call set14
    ld a,31
    jp switch
send_image:
    ld bc,$0098
upload:
    otir
    dec d
    jr nz,upload
    ret
set14:
    out ($99),a
    ld a,$8e
    out ($99),a
    ret
leave5:
    ; Discard an unfinished back page before a menu changes the VDP mode.
    xor a
    ld (part),a
    out ($99),a
    ld a,$ae
    out ($99),a
    xor a
    ld (enabled),a
    ld a,4
    out ($99),a
    ld a,$80
    out ($99),a
    ld a,6
    out ($99),a
    ld a,$82
    out ($99),a
    ret
; One bounded step per IRQ. Never wait for CE, never replay a stale camera queue.
present5:
    ld hl,calls
    inc (hl)
    ld a,(part)
    or a
    jp z,request
    cp 7
    jp c,stream
    ld a,2
    out ($99),a
    ld a,$8f
    out ($99),a
    in a,($99)
    and 1
    ld b,a
    xor a
    out ($99),a
    ld a,$8f
    out ($99),a
    ld a,b
    or a
    jr z,swap
    ld hl,busy
    inc (hl)
    jp adjust
swap:
    ld hl,(target_x)
    ld (origin),hl
    ld a,(front)
    xor 1
    ld (front),a
    rrca
    rrca
    rrca
    or $1f
    out ($99),a
    ld a,$82
    out ($99),a
    ld hl,flips
    inc (hl)
    xor a
    ld (part),a
request:
    ld hl,($c05e)
    ld de,(origin)
    or a
    sbc hl,de
    bit 7,h
    jr nz,leftward
    ld a,l
    or h
    jp z,adjust
    ld a,h
    or a
    jr nz,rightward
    ld a,l
    cp 4
    jp c,adjust
rightward:
    ld a,l
    cp 7
    ld hl,8
    jr c,narrow
    ld l,16
narrow:
    ld a,l
    ld (command),a
    neg
    ld (edge),a
    ld (command+8),a
    add hl,de
    ld (target_x),hl
    ld hl,256
    add hl,de
    ld (column),hl
    xor a
    ld (command+4),a
    jr copy
leftward:
    ld a,h
    cp $ff
    jr nz,go_left
    ld a,l
    cp $fc
    jp nc,adjust
go_left:
    ld a,248
    ld (command+8),a
    ld hl,-8
    add hl,de
    ld (target_x),hl
    ld (column),hl
    xor a
    ld (edge),a
    ld (command),a
    ld a,8
    ld (command+4),a
copy:
    ld a,(front)
    ld (command+3),a
    xor 1
    ld (command+7),a
    ld a,32
    out ($99),a
    ld a,$91
    out ($99),a
    ld hl,command
    ld bc,$0f9b
    otir
    ld a,1
    ld (part),a
stream:
    ; The VDP copies 240 or 248 pixels across. CPU fills a disjoint 8x32 edge.
    ld a,(current)
    push af
    ld hl,(column)
    add hl,hl
    ld a,h
    add a,34
    call switch
    ld a,l
    rrca
    rrca
    and $3c
    or $80
    ld h,a
    ld l,0
    ld a,(part)
    dec a
    ld b,a
    rrca
    and 3
    ld l,0
    add a,h
    ld h,a
    bit 0,b
    jr z,even_part
    ld l,128
even_part:
    ld a,(front)
    xor 1
    add a,a
    bit 2,b
    jr z,lower
    inc a
lower:
    call set14
    ld a,b
    and 3
    rlca
    rlca
    rlca
    rlca
    or $40
    ld d,a
    ld a,(edge)
    srl a
    ld e,a
    ld bc,$8098
edge_row:
    ld a,e
    out ($99),a
    ld a,d
    out ($99),a
    rept 4
    outi
    endr
    ld a,e
    add a,128
    ld e,a
    jr nc,no_carry
    inc d
no_carry:
    ld a,b
    or a
    jr nz,edge_row
    xor a
    call set14
    pop af
    call switch
    ld hl,part
    inc (hl)
    ld a,(hl)
    cp 7
    jr nz,adjust
    ld a,(edge)
    cp 240
    jr nz,adjust
    ld (hl),1
    ld a,248
    ld (edge),a
    ld hl,(column)
    ld de,8
    add hl,de
    ld (column),hl
adjust:
    ld a,(origin)
    ld b,a
    ld a,($c05e)
    sub b
    cp 8
    jr c,adjust_ok
    cp $f8
    jr nc,adjust_ok
    ld hl,backlog
    inc (hl)
    rlca
    sbc a,a
    xor 7
adjust_ok:
    and 15
    out ($99),a
    ld a,$92
    out ($99),a
    ret
command:
    defw 8,512,0,768,248,192
    defb 0,0,$d0

resume5:
    ld a,1
    ld (enabled),a
    ld a,6
    out ($99),a
    ld a,$80
    out ($99),a
    ld a,(front)
    rrca
    rrca
    rrca
    or $1f
    out ($99),a
    ld a,$82
    out ($99),a
    ret

; The two reclaimed entries follow the SMS sprite palette through fades.
sprite_inks:
    ld a,2
    out ($99),a
    ld a,$90
    out ($99),a
    ld a,($c2d6)
    call emit_ink
    ld a,15
    out ($99),a
    ld a,$90
    out ($99),a
    ld a,($c2d5)
emit_ink:
    and $3f
    ld e,a
    ld d,$f7
    ld a,(de)
    out ($9a),a
    inc d
    ld a,(de)
    out ($9a),a
    ret
