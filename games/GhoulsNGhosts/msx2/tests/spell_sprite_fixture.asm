; Synthetic SCREEN 5 ASCII8 software-ownership/dispatch fixture.
org $4000
rom_start:
    defb 'A','B'
    defw entry
    defs 12
entry:
    di
    ld sp,$f000
    call sms2msx_native_slots
    ld a,64
    ld ($7000),a
    ld hl,cram
    ld de,$c2d0
    ld bc,16
    ldir
    ld a,1
    ld ($e760),a
    ld ($c031),a
    ld a,8
    ld ($e777),a
    xor a
    ld ($e78f),a
    ld a,$40
    ld ($c200),a
    ld a,$20
    ld ($c201),a
    ld a,4
    ld ($c202),a
    ld a,$d0
    ld ($c203),a
    ld hl,$c120
    ld a,75
pose_loop:
    ld ($c317),a
    push af
    push hl
    call $8400
    pop hl
    ld a,($e78e)
    ld (hl),a
    inc hl
    pop af
    inc a
    cp 81
    jr nz,pose_loop
    ; A second call with unchanged pose must refresh animated inks.
    ld a,76
    ld ($c317),a
    call $8400
    ld a,63
    ld ($c2d1),a
    call $8400
    ld a,$a5
    ld ($c100),a
halted:
    jr halted
cram:
    defb 0,3,63,0,0,0,0,0,0,0,0,15,0,0,0,0
include "src/backend/msx2/native_slot.asm"
    defs $2000-($-rom_start),$ff
