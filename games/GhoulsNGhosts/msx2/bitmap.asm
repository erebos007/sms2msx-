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
defc visual=$e786
defc correction=$e777
defc backlog=$e76d
enter5:
    xor a
    ld ($e790),a
    ld ($e791),a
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
    ld (enabled),a
    inc a
    ld ($e76f),a
    ld hl,($e779)
    ld (visual),hl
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
    ; Reuse the edge uploader to reconstruct page 2 while blanked.
    ; Cache references become valid only after the seed copy finishes.
    ld hl,(origin)
    ld (column),hl
    ld a,3
    ld (front),a
    xor a
initial_column:
    ld (edge),a
    ld a,1
    ld (part),a
initial_part:
    call stream
    ld a,(part)
    cp 7
    jr c,initial_part
    ld hl,(column)
    ld de,16
    add hl,de
    ld (column),hl
    ld a,(edge)
    add a,16
    jr nz,initial_column
    ld (part),a
    ld (backlog),a
    ld a,2
    ld (front),a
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
    inc a
    ld (enabled),a
    ld a,31
    jp switch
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
    call $fba0
    or a
    jr z,same_direction
    ld (direction),a
same_direction:
    ld hl,calls
    inc (hl)
    ld a,(part)
    or a
    jp z,request
IFDEF GNG_SCROLL_OVERLAP
    call stripe_dispatch
    ld a,(part)
ELSE
IFDEF GNG_SCROLL_STRIPE
    jp m,stripe_dispatch
ENDIF
ENDIF
    cp 7
    jp c,stream
IFDEF GNG_SCROLL_OVERLAP
    ld a,(command+2)
    cp 192
    jp c,adjust
ENDIF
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
    ld hl,(visual)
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
    call $e7d8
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
    call adjust
    call $fbc9
    ld hl,flips
    inc (hl)
    xor a
    ld (part),a
    ret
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
    scf
    sbc hl,de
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
IFDEF GNG_SCROLL_OVERLAP
    call stripe_dispatch
    jr stream
stripe_dispatch:
    ld hl,$a800
    jp paint_bank
ELSE
IFDEF GNG_SCROLL_STRIPE
stripe_dispatch:
    ld a,(current)
    push af
    ld a,33
    call switch
    call $a800
    pop af
    call switch
    jp adjust
ELSE
    call $e7d8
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
ENDIF
ENDIF
stream:
    ; Publish R18 before the 256-byte transfer can cross a frame boundary.
    call adjust
    ; The VDP copies 240 pixels across. CPU fills a disjoint 16x32 edge.
    ld a,(current)
    push af
    ; 32-byte records at A000 in bank 17, indexed by world X / 16.
    ld a,17
    call switch
    ld hl,(column)
    ld a,l
    and $f0
    ld l,a
    add hl,hl
    ld a,h
    or $a0
    ld h,a
    ld a,(part)
    dec a
    jr nz,select_part
    ld a,(enabled)
    or a
    jr z,select_part
    ; A hit replaces one to five CPU transfers. Defer the second VDP command
    ; until the 240-pixel overlap copy has completed.
    push hl
    set 3,l
    set 4,l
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
    add a,a
    or l
    ld l,a
    ld e,(hl)
    inc hl
    ld d,(hl)
    inc hl
    ld c,(hl)
    inc hl
    ld h,(hl)
    ld l,c
    push hl
    push de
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
    pop hl
    call send_tile
    pop hl
    call send_tile
    xor a
    call set14
    pop af
    call switch
    ld hl,part
    inc (hl)
    ret
send_tile:
    ; L = bank, H = slot in 128-byte units. DE advances by 16 rows.
    ld a,l
    call switch
    ld l,0
    scf
    rr h
    rr l
    ld bc,$8098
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
    ret
adjust:
    ; R18 must never change while a VDP command is active.
    ; Keep the published correction (and its sprite transform) on a miss.
    call ce_status
    ret nz
    ld a,(origin)
    ld b,a
    ld a,(visual)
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
    ; Feed saturation back only into the display cursor.
    ld e,a
    rlca
    sbc a,a
    ld d,a
    ld hl,(origin)
    add hl,de
    ld (visual),hl
    ld a,e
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
    call adjust
    ld hl,hit
    jp issue

sprite_inks:
    ld a,2
    out ($99),a
    ld a,$90
    out ($99),a
    ld a,($c2c3)
    call emit_ink
    ; Silver armour frees index 3 for the SMS dark blue.
    ld a,($c2d8)
    call emit_ink
    ld a,$47
    out ($9a),a
    ld a,4
    out ($9a),a
    ld a,12
    out ($99),a
    ld a,$90
    out ($99),a
    xor a
    call emit_ink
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
