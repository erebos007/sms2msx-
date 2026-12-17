; Select an offline-rendered charge flash pose. No shared palette mutation.
; A = directory/cache key; preserve BC, DE, HL. SMS source pose stays intact.
org $87c0
    ld a,($e760)
    or a
    jr z,normal
    ld a,($c031)
    or a
    jr nz,normal
    ld a,($c048)
    cp 63
    jr c,normal
    ld a,($c2d6)
    cp $3f
    jr nz,normal
    ld a,($c2d7)
    cp $3f
    jr nz,normal
    ld a,($c317)
    and 127
    cp 22
    jr c,armour
    cp 81
    jr nz,normal
    ld a,($c317)
    add a,23
    ret
armour:
    ld a,($c317)
    add a,82
    ret
normal:
    ld a,($c317)
    ret
