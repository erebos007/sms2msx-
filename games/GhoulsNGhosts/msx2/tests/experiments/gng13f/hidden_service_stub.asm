; Existing DI boundary before 06A0. Service only pending cleanup, never
; launch a new stripe. Preserve the input ABI of original terrain service.
org $ec37
    push af
    push bc
    push de
    push hl
    ld hl,SERVICE_ADDR
    call $e7e5
    pop hl
    pop de
    pop bc
    pop af
    jp $06a0
