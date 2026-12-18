; GNG13J: narrow HMMM to the bounding dirty columns when the hidden
; page is a clean previous neighbour. Experimental static zone-1 plan.
org $aa00
defc enabled_plan=$e7a3
defc part=$e769
defc front=$e761
defc origin=$e762
defc target=$e764
defc edge=$e768
defc cached=$e778
defc command=$ff15
defc ce_status=$ff45
defc issue=$ff5c
IFDEF DIRTY_SUFFIX
defc GENERAL_X=1
defc SUFFIX=1
defc used=$e790
defc cmd=$e792
defc owner=$e7a4
defc init=$a45d
defc erase=$a469
defc wait_ce=$a406
defc send=$a41b
ENDIF

entry:
    ld a,($c06b)
IFDEF BANKED_TABLES
    or a
    jr nz,check_zone_one
    ; Be conservative after the first terrain mutation. The hook also
    ; cancels this worker's active plan when the mutation happens mid-copy.
    ld a,($e7ae)
    or a
    jr z,zone_one
    jr original
check_zone_one:
ENDIF
    cp 1
    jr z,zone_one
original:
    ld a,(part)
    jp $a803
zone_one:
    ld a,(part)
    or a
    jr nz,continue_copy
    ; A completed previous page has an origin exactly 16 pixels behind
    ; the front in the new scroll direction. Partial work invalidates cached.
    ld a,(origin)
    ld b,a
    ld a,(edge)
    or a
    ld a,b
    jr z,expect_right
    sub 16
    jr previous
expect_right:
    add a,16
previous:
    ld b,a
    ld a,(cached)
    or a
    jr z,disable_plan
    cp b
    jr nz,disable_plan
IFDEF BANKED_TABLES
    ld a,($c06b)
    or a
    jr nz,check_zone_one_limit
    ld hl,(target)
    ld de,8
    or a
    sbc hl,de
    jr c,disable_plan
    ld de,2033
    jr check_limit
check_zone_one_limit:
ENDIF
    ld hl,(target)
    ld de,2312
    or a
    sbc hl,de
    jr c,disable_plan
    ld de,1265
IFDEF BANKED_TABLES
check_limit:
ENDIF
    sbc hl,de
    jr nc,disable_plan
    ld a,1
    jr set_plan
disable_plan:
    xor a
set_plan:
    ld (enabled_plan),a
    xor a
    ld (cached),a
    ld (command+2),a
    ld (command+6),a
    ld a,(front)
    ld (command+3),a
    xor 1
    ld (command+7),a
    ld a,1
    ld (part),a
continue_copy:
    ld a,(command+2)
    cp 192
    ret nc
    call ce_status
    ret nz
    ld a,(origin)
    ld b,a
    ld a,($c05e)
    sub b
    jp p,positive
    neg
positive:
    cp 6
    ld b,16
    jr c,chosen
    ld b,48
chosen:
    ld a,(command+2)
    ld c,a
    ld a,192
    sub c
    cp b
    jr c,tail
    ld a,b
tail:
    ld (command+10),a
    ld a,(enabled_plan)
    or a
    jr z,copy_decision
    call dirty_bounds
    ld a,d
    cp $ff
    jr nz,narrow
    xor a
    ld (command+8),a
    jr copy_decision
narrow:
    ld a,e
    sub d
    inc a
    rlca
    rlca
    rlca
    rlca
    ld (command+8),a
    ld a,d
    rlca
    rlca
    rlca
    rlca
    ld b,a
    ld a,(command)
    add a,b
    ld (command),a
    ld a,(command+4)
    add a,b
    ld (command+4),a
copy_decision:
    ld a,(command+8)
    or a
    jr z,skip_copy
IFDEF DIRTY_SUFFIX
    call selective_erase
ELSE
    ld a,(part)
    push af
    ld a,8
    ld (part),a
    call $e7d8
    pop af
    ld (part),a
ENDIF
    call $fee1
    ld hl,command
    call issue
    jr advance
skip_copy:
    call $fee1
advance:
    ; Reset geometry shared with the existing scrolling worker after each
    ; submission. The VDP has already latched the narrowed rectangle.
    ld a,(edge)
    or a
    ld a,16
    jr nz,reset_x
    xor a
reset_x:
    ld (command),a
    xor 16
    ld (command+4),a
    ld a,240
    ld (command+8),a
    ld a,(command+10)
    ld hl,command+2
    add a,(hl)
    ld (command+2),a
    ld (command+6),a
    ret

IFDEF DIRTY_SUFFIX
selective_erase:
    ld a,(used)
    or a
    jr z,mark_hud
    ld a,(front)
    ld hl,owner
    cp (hl)
    jr nz,erase_all
    call clean_prefix
    ld hl,used
    cp (hl)
    jr z,mark_hud
    or a
    jr z,erase_all
    call erase_suffix
    jr mark_hud
erase_all:
    call erase
mark_hud:
    ld a,($e791)
    or a
    ret z
    ld a,($e7a5)
    or a
    ret z
    ld a,1
    ld ($e7a6),a
    ret
include "selective_prefix.inc"
ENDIF

; Table of 12 packed bounding-column pairs per target origin and direction.
; Return D=min/E=max over the 16-row groups of the requested stripe.
dirty_bounds:
    ld hl,(target)
IFDEF BANKED_TABLES
    ld a,($c06b)
    or a
    ld de,8
    jr z,relative_origin
ENDIF
    ld de,2312
IFDEF BANKED_TABLES
relative_origin:
ENDIF
    or a
    sbc hl,de
    rept 4
    srl h
    rr l
    endr
    ex de,hl
    ld h,d
    ld l,e
    add hl,hl
    add hl,de
    add hl,hl
    add hl,hl
IFDEF BANKED_TABLES
    ; Only the 8000-9FFF ASCII8 window changes. This worker and VDP code
    ; reside in A000-BFFF/RAM. Restore the bank before any other call.
    ld a,65
    ld ($7000),a
    ld a,($c06b)
    or a
    jr nz,table_zone_one
    ld a,(edge)
    or a
    ld de,$8000
    jr nz,table_address
    ld de,$8600
    jr table_address
table_zone_one:
    ld a,(edge)
    or a
    ld de,$8c00
    jr nz,table_address
    ld de,$8fc0
ELSE
    ld a,(edge)
    or a
    ld de,$ac00
    jr nz,table_address
    ld de,$bc00
ENDIF
table_address:
    add hl,de
    ld a,(command+2)
    rrca
    rrca
    rrca
    rrca
    ld e,a
    ld d,0
    add hl,de
    ld a,(command+10)
    rrca
    rrca
    rrca
    rrca
    ld b,a
IFDEF AREA_ADAPT
    ; Convert the original 240 x NY budget to 16x16 tile-block units.
    ; Admit further row groups while the union bounding rectangle fits.
    push ix
    ld c,a
    add a,a
    add a,a
    add a,a
    add a,a
    sub c
    ld ixl,a
    ld ixh,0
    ld a,(command+2)
    neg
    add a,192
    rrca
    rrca
    rrca
    rrca
    ld b,a
ENDIF
    ld de,$ff00
bounds_next:
IFDEF AREA_ADAPT
    push de
ENDIF
    ld a,(hl)
    inc hl
    cp $ff
    jr z,bounds_skip
    ld c,a
    and 15
    cp d
    jr nc,min_ok
    ld d,a
min_ok:
    ld a,c
    rrca
    rrca
    rrca
    rrca
    and 15
    cp e
    jr c,bounds_skip
    ld e,a
bounds_skip:
IFDEF AREA_ADAPT
    ld a,d
    cp $ff
    jr z,accept_row
    ld a,e
    sub d
    inc a
    ld c,a
    ld a,ixh
    inc a
    push bc
    ld b,a
    xor a
area_product:
    add a,c
    djnz area_product
    pop bc
    cp ixl
    jr c,accept_row
    jr z,accept_row
    pop de
    jr area_done
accept_row:
    pop af
    inc ixh
ENDIF
    djnz bounds_next
IFDEF AREA_ADAPT
area_done:
    ld a,ixh
    rlca
    rlca
    rlca
    rlca
    ld (command+10),a
    pop ix
ENDIF
IFDEF BANKED_TABLES
    ld a,66
    ld ($7000),a
ENDIF
    ret
