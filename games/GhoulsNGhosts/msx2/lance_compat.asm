; Check the live right mask against both SCT ink streams before merging.
; All visible right-half pixels must keep their exact low-nibble colour.
; Caller owns the VDP (DI, R14=0). Preserve HL, DE, IX; return Z if safe.
org $9fc2
IFDEF GNG_LANCE_FAST
defc right_temp=$fb90
ELSE
defc right_temp=$fb80
ENDIF
    push hl
    push de
    push ix
    xor a
    out ($99),a
    ld a,$39
    out ($99),a
    ld hl,right_temp
    ld bc,$1098
    inir
    ld hl,$f000
    ld de,$eff0
    ld ix,right_temp
    ld b,16
check_row:
    ld a,(ix+0)
    or a
    jr z,next_row
    ld a,(de)
    xor (hl)
    and 15
    jr nz,done
next_row:
    inc ix
    inc hl
    inc de
    djnz check_row
    xor a
done:
    pop ix
    pop de
    pop hl
    ret
