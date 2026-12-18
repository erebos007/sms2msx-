org $b9e0
    ld a,($e736)
    or a
    ret z
    ld c,a
    rrca
    rrca
    ld b,a
    ld a,($e764)
    ld e,a
    ld a,($e778)
    sub e
    ld e,a
    ld hl,$fb01
shift_x:
    ld a,(hl)
    add a,e
    ld (hl),a
    inc l
    inc l
    inc l
    inc l
    djnz shift_x
    ld a,($e7a1)
    and 1
    jr z,select_page
    ld a,3
select_page:
    out ($99),a
    ld a,$8e
    out ($99),a
    xor a
    out ($99),a
    ld a,$5e
    out ($99),a
    ld b,c
    ld c,$98
    ld l,0
sat_burst:
    rept 4
    outi
    endr
    jr nz,sat_burst
    xor a
    out ($99),a
    ld a,$8e
    out ($99),a
    ret
