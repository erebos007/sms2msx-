; Called by JMP in the resident stream worker. Do not write a row whose
; source has not completed; the VDP may be consuming later rows in parallel.
org $ffe0
    call $fee1
    ld a,($e7a3)
    or a
    jr z,allow
    ld a,($e769)
    rept 5
    rlca
    endr
    ld hl,$e7a1
    cp (hl)
    jr z,allow
    ret nc
allow:
    jp $fe2f
