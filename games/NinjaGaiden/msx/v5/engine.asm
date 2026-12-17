; Moteur v5 : banque ROM 51 (ASCII8), visible en $A000-$BFFF (1885 octets).
; Source reconstruite par desassemblage de la ROM v5.
    include "vars.inc"
    org $A000
eng_poll_entry:
    jp eng_loop
    db $C3,$7B,$A6
eng_loop:
    ld b,$FF
L_A008:
    push bc
    ld a,b
    and $00
    jr nz,L_A01B
    call eng_vdp_status
    bit 6,c
    jr z,L_A01B
    ld a,($ED00)
    or a
    jr z,L_A04F
L_A01B:
    call eng_dispatch
    jr c,L_A03A
    ld a,($ED00)
    or a
    jr z,L_A02C
    ld a,($EBC9)
    or a
    jr z,L_A04F
L_A02C:
    ld a,(ESTATE)
    or a
    jr z,L_A04F
    cp $04
    jr z,L_A04F
    pop bc
    djnz L_A008
    ret
L_A03A:
    call eng_vdp_status
    bit 6,c
    jr z,L_A047
    ld a,($ED00)
    or a
    jr z,L_A04F
L_A047:
    bit 0,c
    jr nz,L_A03A
    pop bc
    djnz L_A008
    ret
L_A04F:
    pop bc
    ret
eng_vdp_status:
    ld a,$02
    out ($99),a
    ld a,$8F
    out ($99),a
    in a,($99)
    ld c,a
    xor a
    out ($99),a
    ld a,$8F
    out ($99),a
    ld a,c
    ret
eng_dispatch:
    ld a,(ESTATE)
    or a
    jp z,eng_state0_snapshot
    cp $01
    jp z,eng_state1_scan
    cp $02
    jp z,eng_state2_clist
    cp $03
    jp z,eng_state3_snap
    cp $05
    jp z,eng_state5_tiles
    cp $06
    jp z,eng_state6_sprites
L_A085:
    or a
    ret
L_A087:
    scf
    ret
eng_state0_snapshot:
    ld a,(FRAMECTR)
    ld b,a
    ld a,(LASTCTR)
    ld c,a
    ld a,b
    sub c
    cp $01
    jr c,L_A085
    ld a,b
    ld (LASTCTR),a
    ld a,($F018)
    ld (SN_SX),a
    ld a,($F019)
    ld (SN_SY),a
    ld a,(V_REGS)
    ld (SN_R0),a
    ld a,($F011)
    ld (SN_R1),a
    ld a,($F016)
    ld (SN_R6),a
    ld a,($F017)
    ld (SN_R7),a
    ld a,(V_FLAGS)
    bit 0,a
    jr z,L_A0CE
    res 0,a
    ld (V_FLAGS),a
    call $E396
L_A0CE:
    ld a,(V_FLAGS)
    bit 2,a
    jr z,L_A0DD
    res 2,a
    ld (V_FLAGS),a
    call $EA48
L_A0DD:
    call $EAC5
    ld hl,SATIMG
    ld de,SNAPSAT
    ld bc,$0040
    ldir
    ld hl,$F880
    ld bc,$0080
    ldir
    ld hl,$0000
    ld (SCANPOS),hl
    call L_A563
    ld a,$01
    ld ($EBC9),a
    ld a,$05
    ld (ESTATE),a
    jp L_A085
eng_state1_scan:
    call $E9DD
    jp nz,L_A087
L_A10F:
    ld hl,(SCANPOS)
    ld a,l
    cp $70
    jp nc,eng_cmp_cache
    ld a,$70
    sub l
    ld b,a
    ld de,DIRTY
    add hl,de
L_A120:
    ld a,(hl)
    or a
    jr nz,L_A12F
    inc hl
    djnz L_A120
    ld a,$70
    ld (SCANPOS),a
    jp eng_cmp_cache
L_A12F:
    ld c,a
    push hl
    or a
    ld de,DIRTY
    sbc hl,de
    ld a,l
    ld (SCANPOS),a
    pop hl
    ld a,c
    ld c,a
    ld b,$00
L_A140:
    srl c
    jr c,L_A147
    inc b
    jr L_A140
L_A147:
    push hl
    ld hl,BITS
    ld e,b
    ld d,$00
    add hl,de
    ld a,(hl)
    cpl
    pop hl
    and (hl)
    ld (hl),a
    ld a,(SCANPOS)
    ld l,a
    ld h,$00
    add hl,hl
    add hl,hl
    add hl,hl
    add hl,de
    push hl
    call L_A17C
    pop hl
    call L_A4C6
    ld hl,$ED02
    inc (hl)
    ld a,(hl)
    and $03
    jp z,L_A085
    call L_A176
    jp L_A10F
L_A176:
    call $E9DD
    jr nz,L_A176
    ret
L_A17C:
    push hl
    ld a,l
    and $1F
    add a,a
    add a,a
    add a,a
    ld ($F094),a
    xor a
    ld ($F095),a
    pop hl
    push hl
    ld a,l
    rlca
    rlca
    rlca
    and $07
    ld b,a
    ld a,h
    add a,a
    add a,a
    add a,a
    or b
    ld l,a
    ld h,$00
    add hl,hl
    add hl,hl
    add hl,hl
    ld de,$0200
    add hl,de
    ld ($F096),hl
    pop hl
    add hl,hl
    ld de,NAMES
    add hl,de
    ld e,(hl)
    inc hl
    ld a,(hl)
    ld d,a
    and $01
    ld h,a
    ld l,e
    ld bc,$0300
    bit 3,d
    jr z,L_A1BD
    ld bc,$0380
L_A1BD:
    ld a,l
    and $1F
    add a,a
    add a,a
    add a,a
    ld (CMD),a
    xor a
    ld ($F091),a
    ld a,l
    rrca
    rrca
    rrca
    rrca
    rrca
    and $07
    ld l,a
    ld a,h
    rlca
    rlca
    rlca
    and $08
    or l
    ld l,a
    ld h,$00
    add hl,hl
    add hl,hl
    add hl,hl
    add hl,bc
    ld ($F092),hl
    ld hl,$0008
    ld ($F098),hl
    ld ($F09A),hl
    xor a
    ld ($F09C),a
    ld ($F09D),a
    ld a,$D0
    ld ($F09E),a
    jp $E9F3
L_A1FC:
    xor a
    ld (CLIST_N),a
    ld hl,CLIST
    ld (CLIST_P),hl
    ld (CLIST_R),hl
    ld a,(EPAGE)
    ld (EB_PG),a
    ld a,(SN_SX)
    neg
    and $FE
    ld b,a
    ld a,(SN_R0)
    bit 6,a
    jr z,L_A258
    ld a,$10
    ld (EB_H),a
    ld hl,$0000
    ld (EB_DY),hl
    ld a,(SN_SY)
    call L_A276
    xor a
    ld (EB_XS),a
    call L_A283
    ld a,$B0
    ld (EB_H),a
    ld hl,$0010
    ld (EB_DY),hl
    ld a,(SN_SY)
    add a,$10
    jr nc,L_A248
L_A248:
    call L_A276
    ld a,(SN_SX)
    neg
    and $FE
    ld (EB_XS),a
    jp L_A283
L_A258:
    ld a,$C0
    ld (EB_H),a
    ld hl,$0000
    ld (EB_DY),hl
    ld a,(SN_SY)
    call L_A276
    ld a,(SN_SX)
    neg
    and $FE
    ld (EB_XS),a
    jp L_A283
L_A276:
    cp $E0
    jr c,L_A27C
    sub $E0
L_A27C:
    ld l,a
    ld h,$00
    ld (EB_SY),hl
    ret
L_A283:
    ld a,(EB_H)
    or a
    ret z
    ld hl,(EB_SY)
    ld a,$E0
    sub l
    ld b,a
    ld a,(EB_H)
    cp b
    jr c,L_A296
    ld a,b
L_A296:
    ld (EB_N),a
    call L_A2B9
    ld a,(EB_N)
    ld b,a
    ld a,(EB_H)
    sub b
    ld (EB_H),a
    ld hl,(EB_DY)
    ld c,b
    ld b,$00
    add hl,bc
    ld (EB_DY),hl
    ld hl,$0000
    ld (EB_SY),hl
    jr L_A283
L_A2B9:
    ld a,(EB_XS)
    or a
    jr nz,L_A2C8
    ld d,$00
    ld c,$00
    ld e,$00
    jp L_A2DD
L_A2C8:
    ld d,a
    ld c,$00
    neg
    ld e,a
    call L_A2DD
    ld a,(EB_XS)
    ld e,a
    neg
    ld c,a
    ld d,$00
    jp L_A2DD
L_A2DD:
    ld a,d
    ld (EO_SX),a
    ld a,c
    ld (EO_DX),a
    ld a,e
    ld (EO_W),a
    ld ix,(CLIST_P)
    ld a,(EO_SX)
    ld (ix+0),a
    ld (ix+1),$00
    ld hl,(EB_SY)
    ld de,$0200
    add hl,de
    ld (ix+2),l
    ld (ix+3),h
    ld a,(EO_DX)
    ld (ix+4),a
    ld (ix+5),$00
    ld a,(EB_PG)
    ld d,a
    ld e,$0A
    ld hl,(EB_DY)
    add hl,de
    ld (ix+6),l
    ld (ix+7),h
    ld a,(EO_W)
    ld (ix+8),a
    or a
    ld a,$00
    jr nz,L_A32B
    ld a,$01
L_A32B:
    ld (ix+9),a
    ld a,(EB_N)
    ld (ix+10),a
    ld (ix+11),$00
    ld (ix+12),$00
    ld (ix+13),$00
    ld (ix+14),$D0
    ld de,$000F
    add ix,de
    ld (CLIST_P),ix
    ld hl,CLIST_N
    inc (hl)
    ret
eng_cmp_cache:
    ld a,(EPAGE)
    rrca
    ld l,a
    ld h,$EC
    push hl
    pop ix
    ld a,(ix+0)
    or a
    jr nz,L_A3D2
    ld a,(SN_SX)
    cp (ix+2)
    jr nz,L_A3D2
    ld a,(SN_SY)
    cp (ix+3)
    jr nz,L_A3D2
    ld a,(SN_R0)
    and $40
    cp (ix+4)
    jr nz,L_A3D2
    ld a,(ix+1)
    ld b,a
    or a
    jr z,L_A3CA
    push ix
    pop hl
    ld de,$0010
    add hl,de
L_A38A:
    ld c,(hl)
    inc hl
    ld d,(hl)
    inc hl
    ld a,(SN_R0)
    bit 6,a
    jr z,L_A39D
    ld a,d
    cp $10
    jr nc,L_A39D
    xor a
    jr L_A3A4
L_A39D:
    ld a,(SN_SX)
    neg
    and $FE
L_A3A4:
    ld e,a
    ld a,c
    and $FE
    add a,e
    ld e,a
    ld a,c
    and $01
    ld a,e
    jr nz,L_A3B6
    cp $F7
    jr nc,L_A3D2
    jr L_A3BA
L_A3B6:
    cp $F9
    jr nc,L_A3D2
L_A3BA:
    ld a,(SN_SY)
    add a,d
    cp $E0
    jr c,L_A3C4
    sub $E0
L_A3C4:
    cp $D9
    jr nc,L_A3D2
    djnz L_A38A
L_A3CA:
    ld a,$06
    ld (ESTATE),a
    jp L_A085
L_A3D2:
    ld a,(SN_SX)
    ld (ix+2),a
    ld a,(SN_SY)
    ld (ix+3),a
    ld a,(SN_R0)
    and $40
    ld (ix+4),a
    xor a
    ld (ix+0),a
    ld (ix+1),a
    call L_A1FC
    ld a,$02
    ld (ESTATE),a
    jp L_A085
eng_state6_sprites:
    ld a,(EPAGE)
    rrca
    ld l,a
    ld h,$EC
    push hl
    pop ix
    ld a,(ix+1)
    or a
    jr nz,L_A413
    call L_A58A
    ld a,$03
    ld (ESTATE),a
    jp L_A085
L_A413:
    call $E9DD
    jp nz,L_A087
    ld a,(ix+1)
    dec a
    ld (ix+1),a
    add a,a
    ld e,a
    ld d,$00
    push ix
    pop hl
    ld bc,$0010
    add hl,bc
    add hl,de
    ld c,(hl)
    inc hl
    ld b,(hl)
    ld a,c
    and $01
    ld a,$0A
    jr z,L_A438
    ld a,$08
L_A438:
    ld ($F098),a
    res 0,c
    ld a,(SN_R0)
    bit 6,a
    jr z,L_A44C
    ld a,b
    cp $10
    jr nc,L_A44C
    xor a
    jr L_A453
L_A44C:
    ld a,(SN_SX)
    neg
    and $FE
L_A453:
    add a,c
    ld (CMD),a
    xor a
    ld ($F091),a
    ld a,(SN_SY)
    add a,b
    cp $E0
    jr c,L_A465
    sub $E0
L_A465:
    ld l,a
    ld h,$00
    ld de,$0200
    add hl,de
    ld ($F092),hl
    ld a,c
    ld ($F094),a
    xor a
    ld ($F095),a
    ld a,(EPAGE)
    ld d,a
    ld a,b
    add a,$0A
    ld e,a
    jr nc,L_A482
    inc d
L_A482:
    ld ($F096),de
    ld a,($F098)
    ld d,a
    ld a,c
    neg
    jr z,L_A493
    cp d
    jr nc,L_A493
    ld d,a
L_A493:
    ld a,d
    ld l,a
    ld h,$00
    ld ($F098),hl
    ld a,$C0
    sub b
    cp $08
    jr c,L_A4A3
    ld a,$08
L_A4A3:
    ld l,a
    ld h,$00
    ld ($F09A),hl
    xor a
    ld ($F09C),a
    ld ($F09D),a
    ld a,$D0
    ld ($F09E),a
    call $E9F3
    ld a,(ix+1)
    and $03
    jp z,L_A085
    call L_A176
    jp eng_state6_sprites
L_A4C6:
    ld a,l
    and $1F
    ld c,a
    ld b,$05
L_A4CC:
    srl h
    rr l
    djnz L_A4CC
    ld a,l
    add a,a
    add a,a
    add a,a
    ld b,a
    ld a,(SN_SY)
    ld d,a
    ld a,b
    sub d
    jr nc,L_A4E1
    add a,$E0
L_A4E1:
    cp $C0
    ret nc
    ld d,a
    ld a,(SN_R0)
    bit 6,a
    jr z,L_A4F4
    ld a,d
    cp $10
    jr nc,L_A4F4
    xor a
    jr L_A4FB
L_A4F4:
    ld a,(SN_SX)
    neg
    and $FE
L_A4FB:
    ld e,a
    ld a,c
    add a,a
    add a,a
    add a,a
    sub e
    cp $FA
    jr nc,L_A52B
    or $01
    ld c,a
    ld hl,$EC00
    call L_A511
    ld hl,$EC80
L_A511:
    inc hl
    ld a,(hl)
    cp $38
    jr nc,L_A527
    ld b,a
    inc a
    ld (hl),a
    ld a,b
    add a,a
    add a,$0F
    add a,l
    ld l,a
    jr nc,L_A523
    inc h
L_A523:
    ld (hl),c
    inc hl
    ld (hl),d
    ret
L_A527:
    dec hl
    ld (hl),$01
    ret
L_A52B:
    ld a,$01
    ld ($EC00),a
    ld ($EC80),a
    ret
eng_state2_clist:
    ld a,(CLIST_N)
    or a
    jr nz,L_A545
    call L_A58A
    ld a,$03
    ld (ESTATE),a
    jp L_A085
L_A545:
    call $E9DD
    jp nz,L_A087
    ld hl,(CLIST_R)
    ld de,CMD
    ld bc,$000F
    ldir
    ld (CLIST_R),hl
    ld hl,CLIST_N
    dec (hl)
    call $E9F3
    jp L_A085
L_A563:
    ld hl,SNAPSAT
    ld de,$EE00
    ld b,$00
    ld c,$00
L_A56D:
    ld a,(hl)
    cp $D0
    jr z,L_A582
    inc a
    cp $C0
    jr nc,L_A57B
    ld a,b
    ld (de),a
    inc e
    inc c
L_A57B:
    inc hl
    inc b
    ld a,b
    cp $40
    jr nz,L_A56D
L_A582:
    ld a,c
    ld (SPRIDX),a
    ld ($ED01),a
    ret
L_A58A:
    ld a,($ED01)
    ld (SPRIDX),a
    ret
eng_state3_snap:
    ld a,(SPRIDX)
    or a
    jr nz,L_A59F
    ld a,$04
    ld (ESTATE),a
    jp L_A085
L_A59F:
    call $E9DD
    jp nz,L_A087
    ld a,(SPRIDX)
    dec a
    ld (SPRIDX),a
    ld l,a
    ld h,$EE
    ld c,(hl)
    ld b,$00
    ld hl,SNAPSAT
    add hl,bc
    ld a,(hl)
    inc a
    ld (ES_Y),a
    ld hl,$FA00
    add hl,bc
    add hl,bc
    ld a,(hl)
    ld (ES_X),a
    inc hl
    ld e,(hl)
    ld a,(SN_R0)
    bit 3,a
    jr z,L_A5D5
    ld a,(ES_X)
    sub $08
    ld (ES_X),a
L_A5D5:
    push bc
    ld a,(EPAGE)
    rrca
    ld l,a
    ld h,$EC
    push hl
    pop ix
    ld a,(ix+1)
    cp $38
    jr nc,L_A606
    ld e,a
    inc a
    ld (ix+1),a
    ld a,e
    add a,a
    ld e,a
    ld d,$00
    push ix
    pop hl
    ld bc,$0010
    add hl,bc
    add hl,de
    ld a,(ES_X)
    and $FE
    ld (hl),a
    inc hl
    ld a,(ES_Y)
    ld (hl),a
    jr L_A60A
L_A606:
    ld (ix+0),$01
L_A60A:
    pop bc
    ld a,c
    and $1F
    add a,a
    add a,a
    add a,a
    ld (CMD),a
    xor a
    ld ($F091),a
    ld a,c
    rrca
    rrca
    and $08
    ld l,a
    ld h,$00
    ld de,$02E0
    add hl,de
    ld ($F092),hl
    ld a,(ES_X)
    ld ($F094),a
    xor a
    ld ($F095),a
    ld a,(EPAGE)
    ld d,a
    ld a,(ES_Y)
    add a,$0A
    ld e,a
    jr nc,L_A63E
    inc d
L_A63E:
    ld ($F096),de
    ld a,(ES_X)
    cp $F9
    ld a,$08
    jr c,L_A650
    ld a,(ES_X)
    neg
L_A650:
    ld l,a
    ld h,$00
    ld ($F098),hl
    ld a,(ES_Y)
    ld b,a
    ld a,$C0
    sub b
    cp $08
    jr c,L_A663
    ld a,$08
L_A663:
    ld l,a
    ld h,$00
    ld ($F09A),hl
    xor a
    ld ($F09C),a
    ld ($F09D),a
    ld a,$98
    ld ($F09E),a
    call $E9F3
    jp L_A085
    ld a,(ESTATE)
    cp $04
    ret nz
    call $E9DD
    ret nz
    ld a,(PALVALID)
    or a
    jr z,L_A69A
    xor a
    out ($99),a
    ld a,$90
    out ($99),a
    ld hl,PALBUF
    ld bc,$209A
    otir
L_A69A:
    ld a,(SN_R7)
    and $0F
    ld l,a
    ld h,$00
    ld de,LUTS
    add hl,de
    ld a,(hl)
    out ($99),a
    ld a,$87
    out ($99),a
    ld a,(EPAGE)
    ld b,a
    rrca
    rrca
    rrca
    or $1F
    out ($99),a
    ld a,$82
    out ($99),a
    ld a,b
    xor $01
    ld (EPAGE),a
    xor a
    ld (ESTATE),a
    ret
eng_state5_tiles:
    ld a,(SPRIDX)
    or a
    jr nz,L_A6D8
    xor a
    ld ($EBC9),a
    inc a
    ld (ESTATE),a
    jp L_A085
L_A6D8:
    call $E9DD
    jp nz,L_A087
    ld a,(SPRIDX)
    dec a
    ld (SPRIDX),a
    ld l,a
    ld h,$EE
    ld c,(hl)
    ld b,$00
    ld hl,$FA00
    add hl,bc
    add hl,bc
    inc hl
    ld e,(hl)
    ld d,$00
    ld a,(SN_R6)
    bit 2,a
    jr z,L_A6FC
    inc d
L_A6FC:
    ld a,e
    and $1F
    add a,a
    add a,a
    add a,a
    ld (CMD),a
    xor a
    ld ($F091),a
    ld a,e
    rrca
    rrca
    rrca
    rrca
    rrca
    and $07
    ld l,a
    ld a,d
    rlca
    rlca
    rlca
    and $08
    or l
    ld l,a
    ld h,$00
    add hl,hl
    add hl,hl
    add hl,hl
    ld de,$0380
    add hl,de
    ld ($F092),hl
    ld a,c
    and $1F
    add a,a
    add a,a
    add a,a
    ld ($F094),a
    xor a
    ld ($F095),a
    ld a,c
    rrca
    rrca
    and $08
    ld l,a
    ld h,$00
    ld de,$02E0
    add hl,de
    ld ($F096),hl
    ld hl,$0008
    ld ($F098),hl
    ld ($F09A),hl
    xor a
    ld ($F09C),a
    ld ($F09D),a
    ld a,$D0
    ld ($F09E),a
    call $E9F3
    jp L_A085
