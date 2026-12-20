; Synthetic producer: no frame table in ROM. Invoked once per logical VBlank.
sim_init:
    ld hl,initial_objects
    ld de,LIVE
    ld bc,27
    ldir
    ld hl,0
    ld (SPRLIVE),hl
    ret
sim_step:
IFDEF EDGE
    ; Independent pathological boundary fixture, phase changes every 8 ticks.
    ld a,(FRAME)
    rrca
    rrca
    rrca
    and 3
    ld b,a
    ld hl,initial_objects
    or a
    jr z,edge_copy
    ld de,27
edge_stride:
    add hl,de
    djnz edge_stride
edge_copy:
    ld de,LIVE
    ld bc,27
    ldir
    jp sim_sprite
ENDIF
    ld a,(FRAME)
    and 32
    jr nz,reverse_motion
forward_motion:
IFDEF SPARSE
    ld de,6
    ld hl,(LIVE)
    add hl,de
    ld (LIVE),hl
    ld de,3
    ld hl,(LIVE+2)
    add hl,de
    ld (LIVE+2),hl
    ld de,-2
    ld hl,(LIVE+18)
    add hl,de
    ld (LIVE+18),hl
    ld hl,(LIVE+20)
    inc hl
    ld (LIVE+20),hl
ELSE
IFDEF DENSE
    ld de,14
ELSE
    ld de,8
ENDIF
    ld hl,(LIVE)
    add hl,de
    ld (LIVE),hl
IFDEF DENSE
    ld de,7
ELSE
    ld de,5
ENDIF
    ld hl,(LIVE+2)
    add hl,de
    ld (LIVE+2),hl
IFDEF DENSE
    ld de,-10
ELSE
    ld de,-6
ENDIF
    ld hl,(LIVE+9)
    add hl,de
    ld (LIVE+9),hl
IFDEF DENSE
    ld de,4
ELSE
    ld de,2
ENDIF
    ld hl,(LIVE+11)
    add hl,de
    ld (LIVE+11),hl
    ld hl,(LIVE+18)
    add hl,de
    ld (LIVE+18),hl
IFDEF DENSE
    ld de,3
    ld hl,(LIVE+20)
    add hl,de
    ld (LIVE+20),hl
ENDIF
ENDIF
    jp sim_attributes
reverse_motion:
IFDEF SPARSE
    ld de,-6
    ld hl,(LIVE)
    add hl,de
    ld (LIVE),hl
    ld de,-3
    ld hl,(LIVE+2)
    add hl,de
    ld (LIVE+2),hl
    ld de,2
    ld hl,(LIVE+18)
    add hl,de
    ld (LIVE+18),hl
    ld hl,(LIVE+20)
    dec hl
    ld (LIVE+20),hl
ELSE
IFDEF DENSE
    ld de,-14
ELSE
    ld de,-8
ENDIF
    ld hl,(LIVE)
    add hl,de
    ld (LIVE),hl
IFDEF DENSE
    ld de,-7
ELSE
    ld de,-5
ENDIF
    ld hl,(LIVE+2)
    add hl,de
    ld (LIVE+2),hl
IFDEF DENSE
    ld de,10
ELSE
    ld de,6
ENDIF
    ld hl,(LIVE+9)
    add hl,de
    ld (LIVE+9),hl
IFDEF DENSE
    ld de,-4
ELSE
    ld de,-2
ENDIF
    ld hl,(LIVE+11)
    add hl,de
    ld (LIVE+11),hl
    ld hl,(LIVE+18)
    add hl,de
    ld (LIVE+18),hl
IFDEF DENSE
    ld de,-3
    ld hl,(LIVE+20)
    add hl,de
    ld (LIVE+20),hl
ENDIF
ENDIF
sim_attributes:
    ld a,(FRAME)
    and 8
    ld a,119
    jr z,sim_colour
    ld a,221
sim_colour:
    ld (LIVE+26),a
IFDEF SPARSE
    ld a,(FRAME)
    and 16
    ld a,0
    jr z,sim_width
    ld a,24
sim_width:
    ld (LIVE+22),a
ENDIF
IFDEF MIXED
    ld a,(FRAME)
    and 16
    jr z,mixed_small
    ld hl,96
    ld (LIVE+4),hl
    ld hl,84
    ld (LIVE+6),hl
    ld hl,126
    ld (LIVE+13),hl
    ld hl,116
    ld (LIVE+15),hl
    ld hl,94
    ld (LIVE+22),hl
    ld hl,60
    ld (LIVE+24),hl
    jr mixed_done
mixed_small:
    ld hl,32
    ld (LIVE+4),hl
    ld hl,28
    ld (LIVE+6),hl
    ld hl,42
    ld (LIVE+13),hl
    ld hl,38
    ld (LIVE+15),hl
    ld hl,0
    ld (LIVE+22),hl
    ld hl,20
    ld (LIVE+24),hl
mixed_done:
ENDIF
IFDEF ODD
    ; Alternate parity without modifying even velocity recurrence.
    ld a,(FRAME)
    and 1
    ld b,a
    ld a,(LIVE)
    and $fe
    or b
    ld (LIVE),a
    ld a,(LIVE+9)
    or 1
    ld (LIVE+9),a
    ld a,(LIVE+13)
    or 1
    ld (LIVE+13),a
    ld a,(FRAME)
    and 2
    rrca
    ld b,a
    ld a,(LIVE+4)
    and $fe
    or b
    ld (LIVE+4),a
    ld a,(LIVE+18)
    or 1
    ld (LIVE+18),a
    ld a,(LIVE+22)
    or a
    jr z,odd_done
    or 1
    ld (LIVE+22),a
odd_done:
ENDIF
sim_sprite:
    ld a,(SPRLIVE)
    add a,7
    ld (SPRLIVE),a
    ld a,(SPRLIVE+1)
    add a,3
    and 31
    ld (SPRLIVE+1),a
    ret
initial_objects:
IFDEF EDGE
IFDEF ODD_EDGE
    defw 255,211,1,1
    defb 85
    defw -1,-1,2,2
    defb 170
    defw 0,0,0,212
    defb 221
    defw -15,-10,288,232
    defb 85
    defw 255,0,2,10
    defb 170
    defw 0,212,33,1
    defb 221
    defw 63,52,3,2
    defb 85
    defw 191,158,3,2
    defb 170
    defw 0,0,256,0
    defb 221
    defw -99,0,10,10
    defb 85
    defw 256,212,3,1
    defb 170
    defw 0,0,0,212
    defb 221
ELSE
    defw 254,211,2,1
    defb 85
    defw -2,-1,2,1
    defb 170
    defw 0,0,0,212
    defb 221
    defw -16,-10,288,232
    defb 85
    defw 256,0,2,10
    defb 170
    defw 0,212,32,1
    defb 221
    defw 62,52,4,2
    defb 85
    defw 190,158,4,2
    defb 170
    defw 0,0,256,0
    defb 221
    defw -100,0,10,10
    defb 85
    defw 256,212,2,1
    defb 170
    defw 0,0,0,212
    defb 221
ENDIF
ELSE
IFDEF SPARSE
    defw -20,25,32,28
    defb 85
    defw 100,70,42,38
    defb 170
    defw 196,155,0,20
    defb 221
ELSE
IFDEF DENSE
    defw -32,-25,120,100
    defb 85
    defw 220,60,100,90
    defb 170
    defw 30,20,90,80
    defb 221
ELSE
    defw -20,-15,64,48
    defb 85
    defw 220,80,70,56
    defb 170
    defw 80,60,54,70
    defb 221
ENDIF
ENDIF
ENDIF
