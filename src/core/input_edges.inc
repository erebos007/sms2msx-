    ld a,(input_previous)
    cpl
    and e
    ld b,a
    ld a,e
    ld (input_previous),a
    ret
