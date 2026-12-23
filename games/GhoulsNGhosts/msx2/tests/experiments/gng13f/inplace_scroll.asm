; GNG14A experiment: a valid clean previous hidden page can supply 224
; pixels in place. Copy the remaining 16 pixels from the front only once.
; E7A3 mode: 0 original, 1 in-place overlap, 2 narrow front copy issued.
; E7A1 counts rows whose in-place source has definitely completed.
org $b9e0
defc inplace=$e7a3
defc safe_rows=$e7a1
defc used=$e790
defc owner=$e7a4
defc front=$e761
defc origin=$e762
defc edge=$e768
defc part=$e769
defc cached=$e778
defc command=$ff15
defc ce_status=$ff45
defc issue=$ff5c
defc GENERAL_X=1
IFDEF INPLACE_DIRTY
defc BANKED_TABLES=1
defc target=$e764
ENDIF

entry:
    ld a,(part)
    or a
    jr z,new_request
    ld a,(inplace)
    cp 1
    jr z,copy_overlap
    cp 2
    ret z
original:
    ld a,(part)
    jp $a803
new_request:
    xor a
    ld (inplace),a
    ld (safe_rows),a
    ld a,($c06b)
    cp 1
    jr nz,original
    ld a,(cached)
    or a
    jr z,original
    ld b,a
    ld a,(edge)
    or a
    ld a,(origin)
    jr z,expect_right
    sub 16
    jr previous
expect_right:
    add a,16
previous:
    cp b
    jr nz,original
    ; The previous page is known clean, and is two 16-pixel steps away
    ; from the next target. Invalidate it before the first destructive copy.
    ld a,1
    ld (inplace),a
    ld (part),a
    xor a
    ld (cached),a
    ld (command+2),a
    ld (command+6),a
    ld a,(front)
    xor 1
    ld (command+3),a
    ld (command+7),a
    ld a,224
    ld (command+8),a
    ld a,(edge)
    or a
    jr z,shift_right
    ld a,32
    ld (command),a
    xor a
    ld (command+4),a
    ld (command+13),a
    jr copy_overlap
shift_right:
    ld a,222
    ld (command),a
    ld a,254
    ld (command+4),a
    ld a,4                 ; DIX=1, copy from right to left
    ld (command+13),a
copy_overlap:
    call ce_status
    ret nz
    ld a,(command+2)
    ld (safe_rows),a
    cp 192
    jp z,copy_narrow
    call $fee1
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
IFDEF INPLACE_DIRTY
    call dirty_bounds
    ld a,d
    cp $ff
    jr nz,dirty_extent
    xor a
    ld (command+8),a
    jr dirty_decision
dirty_extent:
    ld a,e
    sub d
    inc a
    rlca
    rlca
    rlca
    rlca
    ld (command+8),a
    ld a,(edge)
    or a
    jr z,dirty_right
    ld a,d
    rlca
    rlca
    rlca
    rlca
    ld (command+4),a
    add a,32
    ld (command),a
    jr dirty_decision
dirty_right:
    ld a,e
    inc a
    rlca
    rlca
    rlca
    rlca
    sub 2
    ld (command),a
    add a,32
    ld (command+4),a
dirty_decision:
    ld a,(command+8)
    or a
    jr z,dirty_empty
ENDIF
    ld hl,command
    call issue
IFDEF INPLACE_DIRTY
    jr advance
dirty_empty:
    ld a,(command+2)
    ld hl,command+10
    add a,(hl)
    ld (safe_rows),a
advance:
    ld a,(edge)
    or a
    jr z,restore_right
    ld a,32
    ld (command),a
    xor a
    ld (command+4),a
    jr restore_width
restore_right:
    ld a,222
    ld (command),a
    ld a,254
    ld (command+4),a
restore_width:
    ld a,224
    ld (command+8),a
ENDIF
    ld a,(command+10)
    ld hl,command+2
    add a,(hl)
    ld (command+2),a
    ld (command+6),a
    ret

copy_narrow:
    xor a
    ld (command+2),a
    ld (command+6),a
    ld (command+13),a
    ld a,(front)
    ld (command+3),a
    xor 1
    ld (command+7),a
    ld a,16
    ld (command+8),a
    ld a,192
    ld (command+10),a
    ld a,(edge)
    or a
    jr z,narrow_left
    ld a,240
    ld (command),a
    ld a,224
    ld (command+4),a
    jr narrow_prepare
narrow_left:
    xor a
    ld (command),a
    ld a,16
    ld (command+4),a
narrow_prepare:
    ; Only the small front-dependent strip may contain live bitmap actors.
    ; Preserve them if every backup rectangle misses this source rectangle.
    ld a,(used)
    or a
    jr z,hud_mark
    ld a,(front)
    ld hl,owner
    cp (hl)
    jr nz,erase_all
    call clean_prefix
    ld hl,used
    cp (hl)
    jr z,hud_mark
erase_all:
    call $a469
hud_mark:
    ld a,($e791)
    or a
    jr z,narrow_issue
    ld a,($e7a5)
    or a
    jr z,narrow_issue
    ld a,1
    ld ($e7a6),a
narrow_issue:
    call $fee1
    ld hl,command
    call issue
    ; The original commit checks the usual progress and CE conditions.
    ld a,2
    ld (inplace),a
    ld a,192
    ld (command+2),a
    ld (command+6),a
    ld a,240
    ld (command+8),a
    ld a,(edge)
    or a
    ld a,16
    jr nz,reset_x
    xor a
reset_x:
    ld (command),a
    xor 16
    ld (command+4),a
    ret
include "selective_prefix.inc"
IFDEF INPLACE_DIRTY
include "dirty_bounds.inc"
ENDIF
