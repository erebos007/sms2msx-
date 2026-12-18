; Native 48K Z80 layout. Call from cartridge page 1, interrupts disabled.
; Enable the cartridge on page 2 through BIOS and mirror RAM slot 3 onto
; page 0. Keep distinct RAM mapper segments. BIOS is no longer callable.
sms2msx_native_slots:
    in a,($a8)
    rrca
    rrca
    and 3
    ld c,a
    ld b,0
    ld hl,$fcc1
    add hl,bc
    ld a,(hl)
    and $80
    or c
    ld c,a
    ld de,4
    add hl,de
    ld a,(hl)
    and 12
    or c
    ld h,$80
    call $0024
    di
    in a,($a8)
    ld b,a
    rlca
    rlca
    and 3
    ld c,a
    ld a,b
    and $fc
    or c
    ld b,a
    ld a,($ffff)
    cpl
    ld c,a
    rlca
    rlca
    and 3
    ld d,a
    ld a,c
    and $fc
    or d
    ld ($ffff),a
    ld a,b
    out ($a8),a
    ret
