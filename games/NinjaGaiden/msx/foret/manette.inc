; Manette 1 du code SMS : fleches, Espace et N du clavier, M pour les deux boutons a la fois, joystick du port 1. Rend A comme le port $DC (0 = appuye).
; Preserve BC, DE et HL. Le PSG est aussi ecrit par la musique, sous interruption : ses acces sont proteges.
manette:
        push de
        ld e,$FF
        in a,($AA)
        and $F0
        or $08
        out ($AA),a
        in a,($A9)
        ld d,a
        bit 5,d
        jr nz,rp1
        res 0,e
rp1:
        bit 6,d
        jr nz,rp2
        res 1,e
rp2:
        bit 4,d
        jr nz,rp3
        res 2,e
rp3:
        bit 7,d
        jr nz,rp4
        res 3,e
rp4:
        bit 0,d
        jr nz,rp5
        res 4,e
rp5:
        in a,($AA)
        and $F0
        or $04
        out ($AA),a
        in a,($A9)
        ld d,a
        bit 3,d
        jr nz,rp6
        res 5,e
rp6:
        bit 2,d
        jr nz,rp6m
        res 4,e
        res 5,e
rp6m:
        di
        ld a,$0F
        out ($A0),a
        in a,($A2)
        and $BF
        out ($A1),a
        ld a,$0E
        out ($A0),a
        in a,($A2)
        ei
        ld d,a
        bit 0,d
        jr nz,rp7
        res 0,e
rp7:
        bit 1,d
        jr nz,rp8
        res 1,e
rp8:
        bit 2,d
        jr nz,rp9
        res 2,e
rp9:
        bit 3,d
        jr nz,rp10
        res 3,e
rp10:
        bit 4,d
        jr nz,rp11
        res 4,e
rp11:
        bit 5,d
        jr nz,rp12
        res 5,e
rp12:   ld   a,e
        pop  de
        ret
