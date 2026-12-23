; GNG13I conservative overlap preparation. Retain the longest prefix
; of live saved overlays whose backup rectangles miss the source stripe.
; Erase the suffix in reverse order before issuing the usual HMMM.
org $aa00
defc used=$e790
defc cmd=$e792
defc owner=$e7a4
defc front=$e761
defc part=$e769
defc command=$ff15
defc ce_status=$ff45
defc issue=$ff5c
defc init=$a45d
defc erase=$a469
defc wait_ce=$a406
defc send=$a41b

entry:
    ld a,(part)
    or a
    jr nz,continue_copy
    ld ($e778),a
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
    ; Same adaptive stripe geometry as GNG13H.
    ld a,($e762)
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
IFDEF SUFFIX
    or a
    jr z,erase_all
    call erase_suffix
    jr mark_hud
ENDIF
erase_all:
    call erase
mark_hud:
    ld a,($e791)
    or a
    jr z,adjust
    ld a,($e7a5)
    or a
    jr z,adjust
    ld a,1
    ld ($e7a6),a
adjust:
    call $fee1
    ld hl,command
    call issue
    ld a,(command+10)
    ld hl,command+2
    add a,(hl)
    ld (command+2),a
    ld (command+6),a
    ret

include "selective_prefix.inc"
