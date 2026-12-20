; A=logical rectangle count 1..4; HL=6-byte records.
; Expands in layer order into 7-byte physical commands (x,y,wlo,whi,h,col,op).
; Max 10 physical commands: aligned background + three x (left, interior,right).
; All inputs clipped to screen and widths nonzero. IX/IY caller-save.
expand_cell:
IFNDEF ALL_LOGICAL
    ; Fast path: no copy of an entirely aligned logical recipe.
    push af
    push hl
    ld b,a
scan_alignment:
    ld a,(hl)
    inc hl
    inc hl
    or (hl)
    and 1
    jr nz,needs_expansion
    inc hl
    inc hl
    inc hl
    inc hl
    djnz scan_alignment
    xor a
    ld (RECIPE_FORMAT),a
    pop hl
    pop af
    ret
needs_expansion:
    pop hl
    pop af
ENDIF
    ld b,a
    ld a,1
    ld (RECIPE_FORMAT),a
    push hl
    pop ix
    ld iy,EXPBUF
    xor a
    ld (EXPCOUNT),a
expand_loop:
    ld e,(ix+0)
    ld l,(ix+2)
    ld h,(ix+3)
IFDEF ALL_LOGICAL
    ld c,$80
    call emit_piece
ELSE
IFDEF NARROW
    ; A narrow unaligned rectangle may be cheaper as one LMMV.
    ld a,e
    or l
    and 1
    jr z,normal_split
    ld a,h
    or a
    jr nz,normal_split
    ld a,l
    cp NARROW+1
    jr nc,normal_split
    ld c,$80
    call emit_piece
    jr expand_next
normal_split:
ENDIF
    bit 0,e
    jr z,expand_interior
    push hl
    ld hl,1
    ld c,$80
    call emit_piece
    pop hl
    inc e
    dec hl
expand_interior:
    ld a,l
    and 1
    ld d,a
    res 0,l
    ld a,h
    or l
    jr z,expand_right
    ld c,$c0
    call emit_piece
    ld a,e
    add a,l
    ld e,a
expand_right:
    ld a,d
    or a
    jr z,expand_next
    ld hl,1
    ld c,$80
    call emit_piece
ENDIF
expand_next:
    ld de,6
    add ix,de
    djnz expand_loop
    ld a,(EXPCOUNT)
    ld hl,EXPBUF
    ret
; E=x, HL=width, C=opcode, IX=original rectangle. Preserves BC/DE/HL.
emit_piece:
    ld a,e
IFDEF BAD_EDGE
    bit 6,c
    jr nz,emit_x
    xor 1
emit_x:
ENDIF
    ld (iy+0),a
    ld a,(ix+1)
    ld (iy+1),a
    ld (iy+2),l
    ld (iy+3),h
    ld a,(ix+4)
    ld (iy+4),a
    ld a,(ix+5)
    bit 6,c
    jr nz,emit_colour
    and 15
emit_colour:
    ld (iy+5),a
    ld (iy+6),c
    push de
    ld de,7
    add iy,de
    pop de
    ld a,(EXPCOUNT)
    inc a
    ld (EXPCOUNT),a
    ret
