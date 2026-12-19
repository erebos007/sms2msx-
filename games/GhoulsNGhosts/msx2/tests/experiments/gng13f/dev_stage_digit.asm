; ROM padding, used only before native boot. MSX keyboard rows 0/1.
org $479f
    di
poll:
    in a,($aa)
    and $f0
    out ($aa),a
    in a,($a9)
    cpl
    ld b,0
    or a
    jr nz,decode
    in a,($aa)
    and $f0
    or 1
    out ($aa),a
    in a,($a9)
    cpl
    and 3
    ld b,8
    jr z,poll
decode:
    rrca
    jr c,release
    inc b
    jr decode
release:
    in a,($a9)
    cp $ff
    jr nz,release
    ld a,b
    ei
    ret
