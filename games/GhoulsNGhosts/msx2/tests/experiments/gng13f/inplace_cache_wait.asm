; Entered with bank17 selected, directory pointer HL and the previous
; bank saved on the stack. A cache hit skips N edge blocks. Wait until
; the source rows of the following CPU block are also safe.
org $9ba0
    ld a,($e7a3)
    or a
    jr z,original
    push hl
    set 3,l
    set 4,l
    inc hl
    ld a,(hl)
    pop hl
    inc a
    rrca
    rrca
    rrca
    ld b,a
    ld a,($e7a1)
    cp b
    jr nc,original
    pop hl                 ; discard return into the streaming worker
    pop af                 ; restore its saved mapper bank
    jp $e872
original:
    ld a,($e760)
    ret
