; A = AY register 0..13, E = value. Preserve BIOS ownership of I/O ports.
SECTION code_compiler
PUBLIC sms2msx_psg_write
defc WRTPSG = 0093h
defc RDPSG = 0096h

sms2msx_psg_write:
    cp 14
    ret nc
    cp 7
    jp nz,WRTPSG
    push de
    call RDPSG
    pop de
    and 0c0h
    ld d,a
    ld a,e
    and 3fh
    or d
    ld e,a
    ld a,7
    jp WRTPSG
