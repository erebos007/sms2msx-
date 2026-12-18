; All remaining overlays before the first intersection are independent of
; the source stripe. Backup rectangles are even-aligned, 10x16 pixels.
clean_prefix:
IFDEF GENERAL_X
    push ix
    ld ix,command
ENDIF
    ld a,(used)
    ld b,a
    ld hl,$e7b0
    ld a,(command)
    ld c,a
    ld a,(command+2)
    ld d,a
    ld a,(command+10)
    add a,d
    ld e,a
prefix_next:
    ld a,(hl)
    and $fe
    inc hl
IFDEF GENERAL_X
    sub c
    jr nc,right_edge
    neg
    cp 10
    jr nc,prefix_skip
    jr check_y
right_edge:
    cp (ix+8)
    jr nc,prefix_skip
ELSE
    bit 4,c
    jr z,right_edge
    cp 8
    jr c,prefix_skip
    jr check_y
right_edge:
    cp 240
    jr nc,prefix_skip
ENDIF
check_y:
    ld a,(hl)
    cp e
    jr nc,prefix_skip
    add a,16
    cp d
    jr z,prefix_skip
    jr nc,prefix_found
prefix_skip:
    inc hl
    djnz prefix_next
prefix_found:
    ld a,(used)
    sub b
IFDEF GENERAL_X
    pop ix
ENDIF
    ret

IFDEF SUFFIX
; A = count to keep. Preserve the prefix, restore exactly its suffix.
; Later normal painting still sees an ordinary, valid live overlay list.
erase_suffix:
    push af
    call init
    pop af
    ld c,a
    ld a,(used)
    ld b,a
    ld a,c
    ld (used),a
    ld a,b
    add a,a
    add a,$ae
    ld l,a
    ld h,$e7
restore_next:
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
    ld a,(front)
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
    dec b
    ld a,b
    cp c
    jr nz,restore_next
    jp wait_ce
ENDIF
