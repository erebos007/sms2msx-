; Do not let a multi-part cache hit bypass the per-row source fence.
org $ec37
    ld a,($e7a3)
    or a
    jr z,original
    xor a
    ret
original:
    ld a,($e760)
    ret
