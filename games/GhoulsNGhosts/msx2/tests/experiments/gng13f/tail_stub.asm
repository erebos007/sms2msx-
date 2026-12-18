org $eeec
    call $ec1c
    ld a,($e7a3)
    or a
    ret z
    ld hl,TAIL_ADDR
    jp $e7e5
