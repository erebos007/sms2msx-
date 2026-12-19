org 0
    jp start
    defs $100-$,0
start:
    di
    ld sp,$dff0
    xor a
    ld ($c000),a
    ld a,2
    ld ($ffff),a
    call $8000
    ld ($c010),a
    ld a,1
    ld ($c000),a
    call $8000
    ld ($c011),a
    ld a,3
    ld ($ffff),a
    call $8000
    ld ($c012),a
stop:
    jr stop
    defs $7ff0-$,0
    defm "TMR SEGA"
    defs 7,0
    defb $4e
    defs $8000-$,0
bank2:
    ld a,($c000)
    or a
    jr z,zero
    ld a,$33
    ret
zero:
    ld a,$22
    ret
    defs $c000-$,0
bank3:
    ld a,$44
    ret
    defs $10000-$,0
