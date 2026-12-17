org $8381
; Default lance: source patterns 32 and 30 share a row ink wherever both
; masks are nonzero. Right-first SMS order -> one 16x16 slot, left=30.
; All other patterns, weapons, zones, and non-adjacent cells use the old path.
; Fixed entry in bank32. HL points to next SMS triplet, DE to SAT pattern.
merge_lance:
    cp 32
    jr nz,single_cell
    ld a,($e760)
    or a
    jr z,restore_cell
    ld a,($c041)
    or a
    jr nz,restore_cell
    ld a,(hl)
    cp $d0
    jr z,restore_cell
    push hl
    dec hl
    dec hl
    dec hl
    cp (hl)
    inc hl
    ld c,(hl)
    pop hl
    jr nz,restore_cell
    inc hl
    ld a,(hl)
    add a,8
    inc hl
    cp c
    jr nz,rewind_cell
    ld a,(hl)
    cp 30
    jr nz,rewind_cell
    call $9fc2
    jr nz,rewind_cell
    dec e
    ld a,(de)
    sub 8
    jr c,wrap_cell
    ld (de),a
    dec e
    inc hl
    push hl
    ld a,30
    call $85ab
    ; Cell uploaded left mask, zero right half and line inks of 30.
    ; Copy the live source 32 mask to its right half.
    xor a
    out ($99),a
    ld a,$39
    out ($99),a
    ld hl,$fb80
    ld bc,$1098
    inir
    call $85a2
    ld l,e
    ld h,0
    add hl,hl
    add hl,hl
    add hl,hl
    ld a,l
    add a,16
    out ($99),a
    ld a,h
    or $40
    out ($99),a
    ld hl,$fb80
    ld b,16
    otir
    xor a
    call $85a4
    pop hl
    ret
wrap_cell:
    inc e
rewind_cell:
    dec hl
    dec hl
restore_cell:
    ld a,32
single_cell:
    push hl
    dec e
    dec e
    call $85ab
    pop hl
    ret
