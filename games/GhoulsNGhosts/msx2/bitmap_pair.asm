; Optional GNG13K worker: combine adjacent right-to-left 8x16 bitmap cells.
; Two existing 16x16 slots reserve one 18x16 byte-aligned backup and
; one 16x16 transparent blit. Mark the *second* record in pair_mask.
IFDEF PAIR_ORIGIN
org PAIR_ORIGIN
ELSE
org $aa00
ENDIF
defc used=$e790
defc owner=$e7a4
defc clip=$e7a2
defc cmd=$e792
defc pair_mask=$e7ae
defc send=$a41b
defc wait_ce=$a406
defc init=$a45d

pair_entry:
    ld a,(used)
IFDEF PAIR_FAST
    or a
    jr nz,check_capacity
    ; A mode transition may reset used without calling erase. Clear the
    ; previous marker list before reserving the first cell of any generation.
    ld (pair_mask),a
    ld (pair_mask+1),a
check_capacity:
ENDIF
    cp 15
    jp nc,single
    ld a,(clip)
    or a
    jp nz,single
    ld a,c
    cp 8
    jp c,single
    ld a,b
    and $fe
    cp $7a
    jp c,single
    cp $b8                 ; left neighbour crosses atlas row
    jp z,single
    ld a,l
    cp $bb                 ; six bytes must remain in C200..C2BF
    jp nc,single
    push hl
    push de
    ld a,(hl)
    ld d,a
    inc hl
    inc hl
    inc hl
    ld a,(hl)
    cp d
    jp nz,not_pair
    inc hl
    ld a,($e777)
    sub 8
    add a,(hl)
    ld d,a
    ld a,c
    sub 8
    cp d
    jp nz,not_pair
    inc hl
    ld a,b
    sub 2
    cp (hl)
    jp nz,not_pair
    pop de
    pop hl
draw_pair:
    push de                ; compacted destination
    push hl                ; raw right cell
    ld a,(hl)
    inc a
    ld d,a                 ; Y
    ld e,c                 ; right X
    ld a,(used)
    ld c,a                 ; first slot
    add a,a
    add a,$b0
    ld l,a
    ld h,$e7
    ld (hl),e
    inc hl
    ld (hl),d
    inc hl
    ld a,e
    sub 8
    ld (hl),a              ; second record is the left cell
    inc hl
    ld (hl),d
    ; Reserve both slots and mark the second record.
    push bc
    push de
    ld a,c
    inc a
    add a,a
    ld l,a
    ld h,0
    ld de,pair_bits
    add hl,de
    ld de,(pair_mask)
    ld a,(hl)
    or e
    ld e,a
    inc hl
    ld a,(hl)
    or d
    ld d,a
    ld (pair_mask),de
    pop de
    pop bc
    ld a,c
    add a,2
    ld (used),a
    ; The union of the two original saved rectangles is 18x16.
    ld a,e
    sub 8
    ld (cmd),a
    ld a,d
    ld (cmd+2),a
    ld a,(owner)
    ld (cmd+3),a
    ld a,c
    rlca
    rlca
    rlca
    rlca
    ld (cmd+4),a
IFDEF PAIR_POOL_ADDR
    call PAIR_POOL_ADDR
ELSE
    ld hl,1008
ENDIF
    ld (cmd+6),hl
    ld a,18
    ld (cmd+8),a
    ld hl,16
    ld (cmd+10),hl
    push bc
    ld a,$d0
pair_backup:
    call send
    ld hl,(cmd)
    ld (cmd+4),hl
    ld hl,(cmd+2)
    ld (cmd+6),hl
    pop bc
    ; Contiguous source cells: start from their left atlas coordinate.
    ld a,b
    sub 2
    sub $78
    and $fe
    add a,a
    add a,a
    ld (cmd),a
    ld hl,960
    jr nc,pair_row
    ld l,$d0
pair_row:
    ld (cmd+2),hl
    ld a,16
    ld (cmd+8),a
    ld a,$98
pair_blit:
    call send
    pop hl
    pop de
    rept 6
    inc hl
    endr
    jp $a640
not_pair:
    pop de
    pop hl
single:
    ld a,(used)
    jp $a5b6

; Restore in reverse generation order. A marked second record consumes
; both reserved slots and restores their union from the first slot.
erase_entry:
IFDEF PAIR_FAST
    ld a,(used)
    or a
    ret z
    push af
    ld hl,(pair_mask)
    ld a,h
    or l
    jr z,erase_original
    pop af
ELSE
    ld hl,(pair_mask)
    ld a,h
    or l
    jr z,erase_original
    ld a,(used)
    or a
    jr z,clear_mask
ENDIF
    ld b,a
    xor a
    ld (used),a
    ld a,($e761)
    ld hl,owner
    cp (hl)
    jr nz,clear_mask
    push bc
    call init
    pop bc
IFDEF PAIR_FAST
    ; Align the last live record's marker to bit 15; consume one or two
    ; markers per restore. IX is saved over the whole operation.
    push ix
    ld ix,(pair_mask)
    ld a,16
    sub b
    jr z,restore_next
align_mask:
    add ix,ix
    dec a
    jr nz,align_mask
ENDIF
restore_next:
IFDEF PAIR_FAST
    add ix,ix
    ld c,1
    jr nc,restore_count
    inc c
    add ix,ix
ELSE
    ; Set C to the number of records restored by this command.
    push bc
    ld a,b
    dec a
    add a,a
    ld l,a
    ld h,0
    ld de,pair_bits
    add hl,de
    ld de,(pair_mask)
    ld a,(hl)
    and e
    ld c,a
    inc hl
    ld a,(hl)
    and d
    or c
    pop bc
    ld c,1
    jr z,restore_count
    inc c
ENDIF
restore_count:
    ld a,b
    add a,a
    add a,$ae
    ld l,a
    ld h,$e7
    ld a,(hl)
    ld (cmd+4),a
    inc hl
    ld a,(hl)
    ld (cmd+6),a
    ld a,($e761)
    ld (cmd+7),a
IFDEF PAIR_POOL_ADDR
    call PAIR_POOL_ADDR
ELSE
    ld hl,1008
ENDIF
    ld (cmd+2),hl
    ld a,b
    sub c
    rlca
    rlca
    rlca
    rlca
    ld (cmd),a
    ld a,c
    cp 2
    ld a,10
    jr nz,restore_width
    ld a,18
restore_width:
    ld (cmd+8),a
    push bc
    ld a,$d0
restore_issue:
    call send
    pop bc
    ld a,b
    sub c
    ld b,a
    jr nz,restore_next
IFDEF PAIR_FAST
    pop ix
ENDIF
    call wait_ce
clear_mask:
    xor a
    ld (pair_mask),a
    ld (pair_mask+1),a
    ret
erase_original:
IFDEF PAIR_FAST
    pop af
ELSE
    ld a,(used)
ENDIF
    jp $a46c

pair_bits:
    defw 1,2,4,8,16,32,64,128
    defw 256,512,1024,2048,4096,8192,16384,32768
