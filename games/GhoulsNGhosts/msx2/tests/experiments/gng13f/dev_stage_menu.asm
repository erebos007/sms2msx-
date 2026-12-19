org $53a0
    ei
retry:
    call $4800
    call $479f
    cp 3
    jr nc,retry
    ld b,a
    add a,a
    add a,a
    add a,b
    add a,a
    ld ($e7cf),a
    call $479f
    ld hl,$e7cf
    add a,(hl)
    cp 22
    jr nc,retry
    ld (hl),a
    jp $4010
