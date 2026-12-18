org $bec0
; A packed pose writes the base masks/inks at 0 and the rim at 352.
; Raw transfers at 4000 write only the base. Both preserve object IDs
; 28..43 and 60..255 if the computed byte count is 1..224.
; Other raw transfers are classified by their exact converted byte span.
    ld a,($e7a1)
    or a
    ret z
    push bc
    push de
    ld hl,($c136)
    bit 5,h
    jr nz,unchanged
    ld bc,($c13a)
    srl b
    rr c
    srl b
    rr c
    ld a,b
    or c
    jr z,invalidate_all
    ld a,h
    and $1f
    ld h,a
    srl h
    rr l
    srl h
    rr l
    ; HL=start, BC=length, test exclusive end in the same range.
    ld a,h
    or a
    jr nz,try_rim
    ld a,l
    cp 224
    jr nc,try_rim
    add hl,bc
    ld de,225
    or a
    sbc hl,de
    jr c,invalidate_player
    jr invalidate_all
try_rim:
    ld de,352
    or a
    sbc hl,de
    jr c,invalidate_all
    add hl,bc
    ld de,129
    or a
    sbc hl,de
    jr nc,invalidate_all
invalidate_player:
    ld a,($e7a1)
    and 2
    jr write_valid
invalidate_all:
    xor a
write_valid:
    ld ($e7a1),a
unchanged:
    pop de
    pop bc
    ret
