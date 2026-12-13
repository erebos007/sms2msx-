; Zones 0 and 1, fixed Y. Code replaces the unused mirror LUT for this zone.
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
defc direction=$e775
defc last_x=$e776
defc cached=$e778
defc correction=$e777
defc backlog=$e76d
enter5:
    ld a,$ff
    ld ($e750),a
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
    ld (correction),a
    ld (cached),a
    inc a
    ld (direction),a
    dec a
    inc a
    ld (enabled),a
    ld ($e76f),a
    inc a
    ld (front),a
    ld hl,($e779)
    ld (last_x),hl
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
    ld a,($e77d)
    call switch
    ld hl,$8000
    ld d,64
    call send_image
    ld a,($e77d)
    inc a
    call switch
    ld hl,$8000
    ld d,32
    call send_image
    xor a
    call set14
    ld hl,seed
    call issue
    ; Only at level load, with display blanked.
seed_wait:
    call ce_status
    jr nz,seed_wait
    xor a
    ld (pending),a
    ld ($e780),a
    ld ($e781),a
    ld ($e782),a
    ld ($e783),a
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
    ld (pending),a
    out ($99),a
    ld a,$ae
    out ($99),a
    xor a
    ld (enabled),a
    ld a,$ff
    ld ($e750),a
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
    ; Predict one adjacent page. Keep direction through stationary ticks.
    ld a,(last_x)
    ld b,a
    ld a,($c05e)
    ld (last_x),a
    sub b
    jr z,same_direction
    ld (direction),a
same_direction:
    ld hl,calls
    inc (hl)
    ld a,(part)
    or a
    jp z,request
    cp 7
    jp c,stream
    call ce_status
    jr z,swap
    ld hl,busy
    inc (hl)
    jp adjust
swap:
    ld a,(pending)
    or a
    jp nz,cache_copy
    ; Hold a predicted page until R18 can absorb the 16-pixel transition.
    ld hl,($c05e)
    ld de,(origin)
    or a
    sbc hl,de
    ld a,(edge)
    or a
    jr z,check_left
    ld a,(direction)
    bit 7,a
    jr nz,reverse
    bit 7,h
    jp nz,adjust
    ld a,l
    cp 8
    jp c,adjust
    jr commit_page
check_left:
    ld a,(direction)
    bit 7,a
    jr z,reverse
    bit 7,h
    jp z,adjust
    ld a,l
    cp $f8
    jp nc,adjust
    jr commit_page
reverse:
    xor a
    ld (part),a
    jr request
commit_page:
    ld a,(origin)
    ld (cached),a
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
    ld a,(direction)
    bit 7,a
    jr nz,leftward
    ; Keep the previous page available for an immediate reversal.
    bit 7,h
    jr z,advance_right
    ld a,l
    cp $fc
    jp c,adjust
advance_right:
    ld hl,($e77b)
    or a
    sbc hl,de
    jp z,adjust
    jp c,adjust
    ld hl,16
    add hl,de
    ld (target_x),hl
    ld hl,256
    add hl,de
    ld (column),hl
    ld a,240
    ld (edge),a
    ld a,16
    ld (command),a
    xor a
    ld (command+4),a
    jr copy
leftward:
    bit 7,h
    jr nz,advance_left
    ld a,l
    cp 5
    jp nc,adjust
advance_left:
    ld hl,($e779)
    or a
    sbc hl,de
    jp nc,adjust
    ld hl,-16
    add hl,de
    jp nc,adjust
    ld (target_x),hl
    ld (column),hl
    xor a
    ld (edge),a
    ld (command),a
    ld a,16
    ld (command+4),a
copy:
    ; Neighbour origins differ by 32 so their low bytes distinguish them.
    ; Zero is invalid because the strip grid starts at 8 mod 16.
    ld a,(cached)
    ld b,a
    ld a,(target_x)
    cp b
    jr nz,copy_new
    ld a,7
    ld (part),a
    jp adjust
copy_new:
    xor a
    ld (cached),a
    ld a,(front)
    ld (command+3),a
    xor 1
    ld (command+7),a
    ld hl,command
    call issue
    ld a,1
    ld (part),a
stream:
    ; The VDP copies 240 pixels across. CPU fills a disjoint 16x32 edge.
    ld a,(current)
    push af
    ; Bank 33, B000 + 16 * strip + 2 * part. Each entry supplies
    ; the bank and high address byte of a complete 16x32 block.
    ld a,33
    call switch
    ld hl,(column)
    ld a,h
    or $b0
    ld h,a
    ld a,l
    and $f0
    ld l,a
    ld a,(part)
    dec a
    jr nz,select_part
    ; A hit replaces one to five CPU transfers. Defer the second VDP command
    ; until the 240-pixel overlap copy has completed.
    push hl
    set 3,l
    set 2,l
    ld a,(hl)
    ld (hit),a
    inc hl
    ld a,(hl)
    pop hl
    or a
    jr z,select_part
    ld (pending),a
    ld b,a
    rrca
    rrca
    rrca
    ld (hit+10),a
    ld a,b
    inc a
    ld (part),a
    dec a
select_part:
    ld b,a
    add a,a
    or l
    ld l,a
    ld a,(hl)
    inc hl
    ld h,(hl)
    ld l,0
    push bc
    call switch
    pop bc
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
    ld bc,$0098
edge_row:
    ld a,e
    out ($99),a
    ld a,d
    out ($99),a
    rept 8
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
    ld (correction),a
    and 15
    out ($99),a
    ld a,$92
    out ($99),a
    ret
command:
    defw 16,512,0,768,240,192
    defb 0,0,$d0

resume5:
    ld a,$ff
    ld ($e750),a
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


ce_status:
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
    ret
issue:
    ld a,32
    out ($99),a
    ld a,$91
    out ($99),a
    ld bc,$0f9b
    otir
    ret
seed:
    defw 0,512,0,256,256,160
    defb 0,0,$d0
hit:
    defw 0,256,0,768,16,64
    defb 0,0,$d0
pending: defb 0
cache_copy:
    xor a
    ld (pending),a
    ld hl,$e780
    inc (hl)
    ld a,(edge)
    ld (hit+4),a
    ld a,(front)
    xor 1
    ld (hit+7),a
    ld hl,hit
    call issue
    jp adjust

sprite_inks:
    ld a,2
    out ($99),a
    ld a,$90
    out ($99),a
    ld a,($c2c3)
    call emit_ink
    ld a,($c2d6)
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
