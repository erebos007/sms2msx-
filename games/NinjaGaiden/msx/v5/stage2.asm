; Etage 2 v5 : RAM $E000 (3043 octets), copie par le boot depuis $4040.
; Source reconstruite par desassemblage de la ROM v5 (noms repris de la v4c quand le code est identique).
    include "vars.inc"
    org $E000
L_E000:
    jp stage2_main
L_E003:
    db $00,$00,$00,$00,$00,$00,$21,$00,$23,$25,$27,$29,$2B,$2D,$2F,$31
sh_try:
    ld hl,(OB_SRC)
    ld a,l
    and $03
    ret nz
    ld a,h
    cp $80
    jr c,L_E08C
    cp $C0
    jr nc,L_E08C
    ld a,(L_E114)
    ld e,a
    ld d,$00
    ld hl,L_E003
    add hl,de
    ld a,(hl)
    or a
    jr z,L_E08C
    ld ($7000),a
    inc a
    ld ($7800),a
    ld a,$08
    ld (OB_N),a
sh_row:
    ld hl,(CR_OFF)
    ld a,$06
    call vset_w
    ld hl,(OB_SRC)
    ld bc,$0498
    otir
    ld (OB_SRC),hl
    ld hl,(CR_OFF)
    ld a,$07
    call vset_w
    ld hl,(OB_SRC)
    dec hl
    dec hl
    dec hl
    dec hl
    ld d,$FC
    ld e,(hl)
    ld a,(de)
    out ($98),a
    inc hl
    ld e,(hl)
    ld a,(de)
    out ($98),a
    inc hl
    ld e,(hl)
    ld a,(de)
    out ($98),a
    inc hl
    ld e,(hl)
    ld a,(de)
    out ($98),a
    ld hl,(CR_OFF)
    ld de,$0080
    add hl,de
    ld (CR_OFF),hl
    ld hl,OB_N
    dec (hl)
    jr nz,sh_row
    ld a,(L_E114)
    call msx_bank_a
    xor a
    ret
L_E08C:
    or $01
    ret
msx_vclear:
    ld hl,L_E0F1
    ld de,CMD
    ld bc,$000F
    ldir
    call L_EBDD
    push af
    di
    call vdp_cmd
vc_w:
    call vdp_busy
    jr nz,vc_w
    pop af
    jp po,vc_n0
    ei
vc_n0:
    ld hl,TDIRTY
    ld de,$F981
    ld bc,$003F
    ld (hl),$FF
    ldir
    ld hl,V_FLAGS
    set 2,(hl)
    ld hl,NAMES
    ld bc,$0700
vc_nl:
    ld a,(hl)
    or a
    jr z,vc_nn
    push hl
    push bc
    ld de,NAMES
    or a
    sbc hl,de
    ld de,$3800
    add hl,de
    ld e,$00
    call vram_store
    pop bc
    pop hl
vc_nn:
    inc hl
    dec bc
    ld a,b
    or c
    jr nz,vc_nl
    ld hl,$3F00
    ld (V_ADDR),hl
    xor a
    ld (V_RDBUF),a
    ld (V_LATCH),a
    ld b,a
    ld c,a
    ret
L_E0F1:
    db $00,$00,$00,$00,$00,$00,$00,$03,$00,$01,$00,$01,$00,$00,$C0
msx_bank_a:
    push af
    push bc
    ld (L_E114),a
    ld ($DFFF),a
    add a,a
    inc a
    ld ($7000),a
    inc a
    ld ($7800),a
    pop bc
    pop af
    ret
L_E114:
    db $00
stage2_main:
    di
    ld sp,$FFE0
    in a,($A8)
    rlca
    rlca
    and $03
    ld c,a
    ld b,$00
    ld hl,$FCC1
    ld e,a
    ld d,$00
    add hl,de
    bit 7,(hl)
    jr z,stage2_main__nex
    ld a,($FFFF)
    cpl
    rlca
    rlca
    and $03
    add a,a
    add a,a
    or $80
    ld b,a
stage2_main__nex:
    ld a,($FFE1)
    and $03
    ld d,a
    ld a,c
    rrca
    rrca
    ld e,a
    ld a,d
    add a,a
    add a,a
    add a,a
    add a,a
    or e
    ld e,a
    ld a,d
    add a,a
    add a,a
    or e
    or c
    ld e,a
    bit 7,b
    jr z,stage2_main__noexp
    ld a,b
    rrca
    rrca
    and $03
    ld h,a
    add a,a
    add a,a
    or h
    ld h,a
    add a,a
    add a,a
    add a,a
    add a,a
    or h
    ld ($FFFF),a
stage2_main__noexp:
    ld a,e
    out ($A8),a
    in a,($FF)
    and $03
    ld b,a
    ld c,$FC
    ld e,$00
stage2_main__seg:
    ld a,e
    cp b
    jr c,stage2_main__ok
    inc a
stage2_main__ok:
    out (c),a
    inc c
    inc e
    ld a,e
    cp $03
    jr nz,stage2_main__seg
    ld hl,$8000
    ld de,$0000
    ld a,$01
stage2_main__l:
    ld ($7000),a
    push af
    ld bc,$2000
    ldir
    ld hl,$8000
    pop af
    inc a
    cp $03
    jr nz,stage2_main__l
    ld a,$03
    ld ($6000),a
    inc a
    ld ($6800),a
    ld hl,$C000
    ld de,$C001
    ld bc,$1FFF
    ld (hl),$00
    ldir
    ld a,$02
    call msx_bank_a
    call vdp_init
    call vram_clear
    call shim_init
    di
    im 1
    jp $0071
vdp_init:
    ld hl,L_E1D9
    ld b,$10
    ld c,$00
vdp_init__v:
    ld a,(hl)
    inc hl
    out ($99),a
    ld a,c
    or $80
    out ($99),a
    inc c
    djnz vdp_init__v
    ret
L_E1D9:
    db $06,$60,$1F,$FF,$03,$FF,$0F,$00,$0A,$82,$00,$00,$00,$00,$00,$00
    db $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
    db $00,$00,$00,$00,$00,$00,$00
shim_rst0:
    ex (sp),hl
    push af
    ld a,(hl)
    inc hl
    push hl
    ld l,a
    ld h,$E3
    jp (hl)
rx:
    pop hl
    pop af
    ex (sp),hl
    ret
shim_init:
    ld hl,V_LATCH
    ld de,V_LO
    ld bc,$0BFF
    ld (hl),$00
    ldir
    ld hl,$3800
    ld (V_NTBASE),hl
    ld hl,$3F00
    ld (V_SATBASE),hl
    ld hl,BITS
    ld a,$01
    ld b,$08
si_b:
    ld (hl),a
    inc hl
    add a,a
    djnz si_b
    ld hl,LUTS
    ld b,$10
    xor a
L_E238:
    ld (hl),a
    inc hl
    inc a
    djnz L_E238
    ld hl,LUTS
    ld de,LUTS_S
    ld bc,$0010
    ldir
    ld hl,DIRTY
    ld de,$F901
    ld bc,$006F
    ld (hl),$FF
    ldir
    ld a,$01
    ld (EPAGE),a
    ld hl,USEDT
    ld de,$FD01
    ld bc,$01FF
    ld (hl),$00
    ldir
    ld hl,$EC00
    ld de,$EC01
    ld bc,$00FF
    ld (hl),$00
    ldir
    ld a,$01
    ld ($EC00),a
    ld ($EC80),a
    xor a
    ld ($ED00),a
    ld a,$FF
    ld (USEDT),a
    ld (LUT2_SRC),a
    ld (PALOLD),a
    jp L_E2AE
vram_clear:
    xor a
    out ($99),a
    ld a,$8E
    out ($99),a
    xor a
    out ($99),a
    ld a,$40
    out ($99),a
    ld de,$0200
    xor a
L_E2A0:
    ld b,$00
vcl_i:
    out ($98),a
    djnz vcl_i
    dec de
    ld b,a
    ld a,d
    or e
    ld a,b
    jr nz,L_E2A0
    ret
L_E2AE:
    ld hl,LUTS
    ld de,LUT2_SRC
    ld b,$10
L_E2B6:
    ld a,(de)
    cp (hl)
    jr nz,l2c_build
    inc hl
    inc de
    djnz L_E2B6
    ret
l2c_build:
    ld hl,LUTS
    ld de,LUT2_SRC
    ld bc,$0010
    ldir
    ld c,$00
l2c_l:
    ld a,c
    and $0F
    or $50
    ld e,a
    ld d,$F0
    ld a,(de)
    ld b,a
    ld a,c
    rrca
    rrca
    rrca
    rrca
    and $0F
    or $50
    ld e,a
    ld a,(de)
    add a,a
    add a,a
    add a,a
    add a,a
    or b
    ld h,$FC
    ld l,c
    ld (hl),a
    inc c
    jr nz,l2c_l
    ret
    db $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
    db $00,$00,$C3,$2A,$E4,$00,$C3,$39,$E4,$00,$C3,$48,$E4,$00,$C3,$57
    db $E4,$00,$C3,$62,$E4,$00,$C3,$6D,$E4,$00,$C3,$78,$E4,$00,$C3,$87
    db $E4,$00,$C3,$96,$E4,$00,$C3,$AD,$E4,$00,$C3,$D7,$E4,$00,$C3,$F5
    db $E4,$00,$C3,$03,$E5,$00,$C3,$12,$E5,$00,$C3,$1F,$E5,$00,$C3,$29
    db $E5,$00,$C3,$38,$E5,$00,$C3,$47,$E5,$00,$C3,$55,$E5,$00,$C3,$52
    db $E5,$00
used_upd:
    push hl
    push bc
    bit 0,l
    jr nz,uu_hi
    ld c,a
    inc hl
    ld a,(hl)
    and $01
    add a,$FD
    ld b,a
    ld h,b
    ld l,c
    call uu_dec
    ld h,b
    ld l,e
    call uu_inc
    jr uu_x
uu_hi:
    ld c,a
    ld a,e
    xor c
    and $01
    jr z,uu_x
    dec hl
    ld l,(hl)
    ld a,c
    and $01
    add a,$FD
    ld h,a
    call uu_dec
    ld a,e
    and $01
    add a,$FD
    ld h,a
    call uu_inc
uu_x:
    pop bc
    pop hl
    ret
uu_dec:
    ld a,(hl)
    inc a
    ret z
    sub $02
    ret c
    inc a
    ld (hl),a
    ret
uu_inc:
    ld a,(hl)
    inc a
    ret z
    ld (hl),a
    ret
    db $21,$20,$F0,$11,$C0,$FF,$06,$20,$1A,$BE,$20,$05,$23,$13,$10,$F8
    db $C9
pn_d:
    ld hl,CRAM
    ld de,PALOLD
    ld bc,$0020
    ldir
    jp pal_changed
msx_names20:
    ld b,a
nm_col:
    push hl
    push de
    ld c,$05
nm_row:
    inc de
    inc de
    inc de
    inc de
    push bc
    push de
    call vram_load
    pop de
    pop bc
    ld (de),a
    push de
    ld de,$0040
    add hl,de
    pop de
    dec c
    jr nz,nm_row
    pop de
    inc de
    pop hl
    ld a,l
    add a,$02
    and $3E
    ld c,a
    ld a,l
    and $C0
    or c
    ld l,a
    djnz nm_col
    xor a
    ld (V_LATCH),a
    ld bc,$0040
    ret
    db $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
    db $00,$00,$00,$00,$00,$00,$00,$00,$00
do_outc:
    ld e,a
    ld a,c
    cp $BF
    jr z,L_E40E
    cp $BE
    jr z,L_E412
    ld a,e
    out (c),a
    ret
L_E40E:
    ld a,e
    jp vctrl
L_E412:
    ld a,e
    jp vdata
do_inc:
    ld a,c
    cp $BE
    jp z,vread
    cp $BF
    jr z,do_in_stat
    in a,(c)
    ret
do_in_stat:
    xor a
    ld (V_LATCH),a
    in a,($99)
    ret
    push bc
    push de
    ld hl,$0007
    add hl,sp
    ld a,(hl)
    call vctrl
    pop de
    pop bc
    jp rx
    push bc
    push de
    ld hl,$0007
    add hl,sp
    ld a,(hl)
    call vdata
    pop de
    pop bc
    jp rx
    push bc
    push de
    ld hl,$0007
    add hl,sp
    ld a,(hl)
    call do_outc
    pop de
    pop bc
    jp rx
h_outc_b:
    push bc
    push de
    ld a,b
    call do_outc
    pop de
    pop bc
    jp rx
h_outc_d:
    push bc
    push de
    ld a,d
    call do_outc
    pop de
    pop bc
    jp rx
h_outc_e:
    push bc
    push de
    ld a,e
    call do_outc
    pop de
    pop bc
    jp rx
    push bc
    push de
    ld hl,$0009
    add hl,sp
    ld a,(hl)
    call do_outc
    pop de
    pop bc
    jp rx
    push bc
    push de
    ld hl,$0008
    add hl,sp
    ld a,(hl)
    call do_outc
    pop de
    pop bc
    jp rx
h_outi:
    push bc
    push de
    ld hl,$0008
    add hl,sp
    ld e,(hl)
    inc hl
    ld d,(hl)
    ld a,(de)
    inc de
    ld (hl),d
    dec hl
    ld (hl),e
    call do_outc
    pop de
    pop bc
    dec b
    jp fix_flags_b
h_outd:
    push bc
    push de
    ld hl,$0008
    add hl,sp
    ld e,(hl)
    inc hl
    ld d,(hl)
    ld a,(de)
    dec de
    ld (hl),d
    dec hl
    ld (hl),e
    call do_outc
    pop de
    pop bc
    dec b
    jp fix_flags_b
fix_flags_b:
    ld hl,$0002
    add hl,sp
    ld a,(hl)
    and $01
    or $02
    inc b
    dec b
    jr nz,L_E4D3
    or $40
L_E4D3:
    ld (hl),a
    jp rx
h_otir:
    push bc
    push de
    ld hl,$0008
    add hl,sp
    ld e,(hl)
    inc hl
    ld d,(hl)
    push hl
otir_l:
    ld a,(de)
    inc de
    push de
    push bc
    call do_outc
    pop bc
    pop de
    djnz otir_l
    pop hl
    ld (hl),d
    dec hl
    ld (hl),e
    pop de
    pop bc
    jp fix_flags_b
h_in_stat:
    xor a
    ld (V_LATCH),a
    in a,($99)
    ld hl,$0003
    add hl,sp
    ld (hl),a
    jp rx
    push bc
    push de
    call vread
    pop de
    pop bc
    ld hl,$0003
    add hl,sp
    ld (hl),a
    jp rx
h_in_pad1:
    push bc
    call read_pad
    pop bc
    ld hl,$0003
    add hl,sp
    ld (hl),a
    jp rx
h_in_pad2:
    ld a,$FF
    ld hl,$0003
    add hl,sp
    ld (hl),a
    jp rx
    push bc
    push de
    call do_inc
    pop de
    pop bc
    ld hl,$0003
    add hl,sp
    ld (hl),a
    jp rx
    push bc
    push de
    call do_inc
    pop de
    pop bc
    ld hl,$0004
    add hl,sp
    ld (hl),a
    jp rx
h_inc_c:
    push bc
    push de
    call do_inc
    pop de
    pop bc
    ld c,a
    jp rx
    jp rx
h_irq:
    push bc
    push de
    in a,($99)
    ld hl,$0007
    add hl,sp
    ld (hl),a
    ld hl,FRAMECTR
    inc (hl)
    call L_EA42
    pop de
    pop bc
    jp rx
read_pad:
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
    bit 3,a
    jr nz,rp6
    res 5,e
rp6:
    ld a,$0F
    out ($A0),a
    in a,($A2)
    and $BF
    out ($A1),a
    ld a,$0E
    out ($A0),a
    in a,($A2)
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
    jr nz,L_E5DA
    res 5,e
L_E5DA:
    ld a,e
    ret
vctrl:
    ld hl,V_LATCH
    bit 0,(hl)
    jr nz,vc_second
    set 0,(hl)
    ld (V_LO),a
    ret
vc_second:
    res 0,(hl)
    ld e,a
    and $C0
    rlca
    rlca
    ld (V_CODE),a
    cp $02
    jr z,vc_reg
    ld a,e
    and $3F
    ld d,a
    ld a,(V_LO)
    ld e,a
    ld (V_ADDR),de
    ld a,(V_CODE)
    or a
    ret nz
    jp vprefetch
vc_reg:
    ld a,e
    and $0F
    ld e,a
    ld d,$00
    ld hl,V_REGS
    add hl,de
    ld a,(V_LO)
    ld (hl),a
    ld a,e
    cp $01
    jr z,vc_r1
    cp $02
    jr z,vc_r2
    cp $05
    jr z,vc_r5
    ret
vc_r1:
    ld a,(V_LO)
    and $60
    ld d,a
    call L_EBDD
    push af
    di
    ld a,d
    out ($99),a
    ld a,$81
    out ($99),a
    pop af
    ret po
    ei
    ret
vc_r2:
    ld a,(V_LO)
    and $0E
    add a,a
    add a,a
    ld h,a
    ld l,$00
    ld (V_NTBASE),hl
    ret
vc_r5:
    ld a,(V_LO)
    and $7E
    ld l,a
    ld h,$00
    add hl,hl
    add hl,hl
    add hl,hl
    add hl,hl
    add hl,hl
    add hl,hl
    add hl,hl
    ld (V_SATBASE),hl
    ret
vprefetch:
    ld hl,(V_ADDR)
    call vram_load
    ld (V_RDBUF),a
    ld hl,(V_ADDR)
    inc hl
    ld a,h
    and $3F
    ld h,a
    ld (V_ADDR),hl
    ret
vread:
    xor a
    ld (V_LATCH),a
    ld a,(V_RDBUF)
    push af
    call vprefetch
    pop af
    ret
vram_load:
    push hl
    ld bc,(V_NTBASE)
    or a
    sbc hl,bc
    jr c,vl_a
    ld a,h
    cp $07
    jr nc,vl_a
    ld bc,NAMES
    add hl,bc
    ld a,(hl)
    pop hl
    ret
vl_a:
    pop hl
    push hl
    ld bc,(V_SATBASE)
    or a
    sbc hl,bc
    jr c,vl_0
    ld a,h
    or a
    jr nz,vl_0
    ld h,$F8
    ld a,(hl)
    pop hl
    ret
vl_0:
    pop hl
    xor a
    ret
vdata:
    ld e,a
    xor a
    ld (V_LATCH),a
    ld a,(V_CODE)
    cp $03
    jr z,vd_cram
    ld a,e
    ld (V_RDBUF),a
    ld hl,(V_ADDR)
    push hl
    call vram_store
    pop hl
    inc hl
    ld a,h
    and $3F
    ld h,a
    ld (V_ADDR),hl
    ret
vd_cram:
    ld hl,(V_ADDR)
    ld a,l
    and $1F
    ld l,a
    ld h,$00
    ld bc,CRAM
    add hl,bc
    ld (hl),e
    ld hl,(V_ADDR)
    inc hl
    ld (V_ADDR),hl
    ld hl,V_FLAGS
    set 0,(hl)
    ret
vram_store:
    push bc
    ld bc,(V_SATBASE)
    push hl
    or a
    sbc hl,bc
    jr c,vs_a
    ld a,h
    or a
    jr nz,vs_a
    ld h,$F8
    ld (hl),e
    pop hl
    pop bc
    ret
vs_a:
    pop hl
    ld bc,(V_NTBASE)
    push hl
    or a
    sbc hl,bc
    jr c,vs_pat
    ld a,h
    cp $07
    jr nc,L_E72E
    pop bc
    push hl
    ld bc,NAMES
    add hl,bc
    ld a,(hl)
    cp e
    jr z,L_E72B
    call used_upd
    ld (hl),e
    pop hl
    srl h
    rr l
    call mark_cell
    ld hl,V_FLAGS
    set 1,(hl)
    pop bc
    ret
L_E72B:
    pop hl
    pop bc
    ret
L_E72E:
    pop hl
    pop bc
    ret
vs_pat:
    pop hl
    ld a,l
    and $03
    ld c,a
    ld b,$00
    push hl
    ld hl,TILEBUF
    add hl,bc
    ld (hl),e
    pop hl
    ld a,c
    cp $03
    call z,conv_row
    pop bc
    ret
mark_cell:
    ld a,l
    and $07
    ld e,a
    ld d,$00
    push hl
    ld hl,BITS
    add hl,de
    ld e,(hl)
    pop hl
    srl h
    rr l
    srl h
    rr l
    srl h
    rr l
    ld h,$F9
    ld a,(hl)
    or e
    ld (hl),a
    ret
vset_w:
    out ($99),a
    ld a,$8E
    out ($99),a
    ld a,l
    out ($99),a
    ld a,h
    or $40
    out ($99),a
    ret
conv_row:
    ld (CR_ADDR),hl
    call mark_tdirty
    ld hl,(CR_ADDR)
    call calc_off
    ld hl,TILEBUF
    ld d,(hl)
    inc hl
    ld e,(hl)
    inc hl
    ld b,(hl)
    inc hl
    ld c,(hl)
    call L_EBDD
    push af
    di
    call emit_row
    pop af
    ret po
    ei
    ret
mark_tdirty:
    ld a,(L_EBC9)
    or a
    call nz,L_EBCA
    ld a,l
    rlca
    rlca
    rlca
    and $07
    ld e,a
    ld d,$00
    push hl
    ld hl,BITS
    add hl,de
    ld a,(hl)
    pop hl
    ld l,h
    ld h,$F9
    or (hl)
    ld (hl),a
    ld hl,V_FLAGS
    set 2,(hl)
    ret
calc_off:
    ld b,h
    ld c,l
    ld a,c
    and $1C
    ld l,a
    ld h,$00
    add hl,hl
    add hl,hl
    add hl,hl
    add hl,hl
    add hl,hl
    ld a,c
    and $E0
    ld e,a
    ld a,b
    and $03
    ld d,a
    srl d
    rr e
    srl d
    rr e
    srl d
    rr e
    add hl,de
    ld a,b
    and $3C
    ld d,a
    ld e,$00
    add hl,de
    ld (CR_OFF),hl
    ret
emit_row:
    ld hl,(CR_OFF)
    ld a,$06
    call vset_w
    call cr_byte
    out ($98),a
    ld (ROWBUF),a
    call cr_byte
    out ($98),a
    ld ($F045),a
    call cr_byte
    out ($98),a
    ld ($F046),a
    call cr_byte
    out ($98),a
    ld ($F047),a
    ld hl,(CR_OFF)
    ld a,$07
    call vset_w
    ld hl,ROWBUF
    ld d,$FC
    ld e,(hl)
    ld a,(de)
    out ($98),a
    inc hl
    ld e,(hl)
    ld a,(de)
    out ($98),a
    inc hl
    ld e,(hl)
    ld a,(de)
    out ($98),a
    inc hl
    ld e,(hl)
    ld a,(de)
    out ($98),a
    ret
cr_byte:
    rl c
    rla
    rl b
    rla
    rl e
    rla
    rl d
    rla
    rl c
    rla
    rl b
    rla
    rl e
    rla
    rl d
    rla
    ret
msx_outi32:
    push af
    push de
    push bc
    ld (OB_SRC),hl
    ld a,(V_CODE)
    cp $03
    jp z,L_E8CD
    ld hl,(V_ADDR)
    ld a,l
    and $1F
    jp nz,L_E8CD
    ld de,$0020
    add hl,de
    ld de,(V_NTBASE)
    or a
    sbc hl,de
    jr c,ob_fast
    jp nz,L_E8CD
ob_fast:
    ld hl,(V_ADDR)
    call mark_tdirty
    ld hl,(V_ADDR)
    inc hl
    inc hl
    inc hl
    call calc_off
    ld a,$08
    ld (OB_N),a
    call L_EBDD
    push af
    di
    call sh_try
    jp z,ob_end8
ob_row:
    ld hl,(OB_SRC)
    ld d,(hl)
    inc hl
    ld e,(hl)
    inc hl
    ld b,(hl)
    inc hl
    ld c,(hl)
    inc hl
    ld (OB_SRC),hl
    call emit_row
    ld hl,(CR_OFF)
    ld de,$0080
    add hl,de
    ld (CR_OFF),hl
    ld hl,OB_N
    dec (hl)
    jr nz,ob_row
ob_end8:
    pop af
    jp po,ob_noei
    ei
ob_noei:
    ld hl,(V_ADDR)
    ld de,$0020
    add hl,de
    ld (V_ADDR),hl
    xor a
    ld (V_LATCH),a
    ld hl,(OB_SRC)
    dec hl
    ld a,(hl)
    ld (V_RDBUF),a
    jp ob_end
L_E8CD:
    ld hl,(OB_SRC)
    ld b,$20
ob_sl:
    ld a,(hl)
    inc hl
    push hl
    push bc
    call vdata
    pop bc
    pop hl
    djnz ob_sl
    ld (OB_SRC),hl
ob_end:
    pop bc
    ld a,b
    sub $20
    ld b,a
    pop de
    ld hl,$0000
    add hl,sp
    ld a,(hl)
    and $01
    or $02
    inc b
    dec b
    jr nz,ob_nz
    or $40
ob_nz:
    ld (hl),a
    ld hl,(OB_SRC)
    pop af
    ret
L_E8FB:
    db $00,$02,$05,$07
pc_str:
    ld e,a
    ld d,$00
    ld hl,L_E8FB
    add hl,de
    ld a,(hl)
    ret
pal_convert:
    ld hl,CRAM
    ld iy,PALBUF
    ld b,$10
pc_l:
    ld c,(hl)
    inc hl
    push hl
    ld a,c
    and $03
    call pc_str
    add a,a
    add a,a
    add a,a
    add a,a
    ld (iy+0),a
    ld a,c
    rrca
    rrca
    rrca
    rrca
    and $03
    call pc_str
    or (iy+0)
    ld (iy+0),a
    ld a,c
    rrca
    rrca
    and $03
    call pc_str
    ld (iy+1),a
    inc iy
    inc iy
    pop hl
    djnz pc_l
    ret
pal_changed:
    call pal_convert
    ld a,$01
    ld (PALVALID),a
    xor a
    ld (LUTS),a
    ld ix,$F031
    ld iy,$F051
    ld a,$0F
    ld (PL_CNT),a
pl_j:
    ld b,(ix+0)
    ld a,$FF
    ld (PL_BD),a
    ld a,$01
    ld (PL_BI),a
    ld (PL_CI),a
    ld hl,$F021
pl_i:
    ld c,(hl)
    push hl
    call pl_dist
    pop hl
    ld e,a
    ld a,(PL_BD)
    cp e
    jr c,pl_n
    jr z,pl_n
    ld a,e
    ld (PL_BD),a
    ld a,(PL_CI)
    ld (PL_BI),a
pl_n:
    inc hl
    ld a,(PL_CI)
    inc a
    ld (PL_CI),a
    cp $10
    jr nz,pl_i
    ld a,(PL_BI)
    ld (iy+0),a
    inc ix
    inc iy
    ld hl,PL_CNT
    dec (hl)
    jr nz,pl_j
    jp L_E2AE
pl_dist:
    ld a,b
    and $03
    ld d,a
    ld a,c
    and $03
    sub d
    jr nc,pd1
    neg
pd1:
    ld e,a
    ld a,b
    rrca
    rrca
    and $03
    ld d,a
    ld a,c
    rrca
    rrca
    and $03
    sub d
    jr nc,pd2
    neg
pd2:
    add a,e
    ld e,a
    ld a,b
    rrca
    rrca
    rrca
    rrca
    and $03
    ld d,a
    ld a,c
    rrca
    rrca
    rrca
    rrca
    and $03
    sub d
    jr nc,L_E9DB
    neg
L_E9DB:
    add a,e
    ret
vdp_busy:
    ld a,$02
    out ($99),a
    ld a,$8F
    out ($99),a
    in a,($99)
    ld b,a
    xor a
    out ($99),a
    ld a,$8F
    out ($99),a
    ld a,b
    and $01
    ret
vdp_cmd:
    ld a,$20
    out ($99),a
    ld a,$91
    out ($99),a
    ld hl,CMD
    ld bc,$0F9B
    otir
    ret
msx_wfc:
    ld a,(hl)
    or a
    ret z
    call L_EA0C
    jr msx_wfc
L_EA0C:
    push af
    call L_EBDD
    push af
    push bc
    push de
    push hl
    push ix
    push iy
    di
    ld hl,$A000
    call L_EA2F
    pop iy
    pop ix
    pop hl
    pop de
    pop bc
    pop af
    jp po,L_EA2D
    ei
    pop af
    ret
L_EA2D:
    pop af
    ret
L_EA2F:
    ld a,$33
    ld ($7800),a
    call L_EA41
    ld a,(L_E114)
    add a,a
    add a,$02
    ld ($7800),a
    ret
L_EA41:
    jp (hl)
L_EA42:
    ld hl,$A003
    jp L_EA2F
    db $21,$80,$F9,$11,$00,$FD,$06,$40
ptb_l:
    ld a,(hl)
    inc hl
    or a
    jr z,ptb_n
    ld c,$08
ptb_t:
    rrca
    jr nc,ptb_s
    push af
    ld a,(de)
    or a
    jr nz,ptb_hit
    pop af
ptb_s:
    inc de
    dec c
    jr nz,ptb_t
    jr L_EA6D
ptb_n:
    ld a,e
    add a,$08
    ld e,a
    jr nc,L_EA6D
    inc d
L_EA6D:
    djnz ptb_l
    jr ptc_clr
ptb_hit:
    pop af
    ld hl,NAMES
    ld bc,$0000
ptc_l:
    ld e,(hl)
    inc hl
    ld a,(hl)
    inc hl
    and $01
    ld d,a
    push hl
    push bc
    ld a,e
    and $07
    ld c,a
    ld b,$00
    ld hl,BITS
    add hl,bc
    ld b,(hl)
    ld a,e
    rrca
    rrca
    rrca
    and $1F
    ld c,a
    ld a,d
    rrca
    rrca
    rrca
    and $20
    or c
    ld l,a
    ld h,$F9
    ld a,(hl)
    and b
    pop bc
    pop hl
    jr z,ptc_n
    push hl
    push bc
    ld h,b
    ld l,c
    call mark_cell
    pop bc
    pop hl
ptc_n:
    inc bc
    ld a,b
    cp $03
    jr nz,ptc_l
    ld a,c
    cp $80
    jr nz,ptc_l
ptc_clr:
    ld hl,TDIRTY
    ld de,$F981
    ld bc,$003F
    ld (hl),$00
    ldir
    ret
    db $21,$50,$F0,$11,$C0,$F0,$06,$10,$1A,$BE,$20,$09,$23,$13,$10,$F8
    db $AF,$32,$D1,$F0,$C9
    ld hl,LUTS
    ld de,LUTP
    ld b,$10
sk_p:
    ld a,(de)
    cp (hl)
    jr nz,sk_np
    inc hl
    inc de
    djnz sk_p
    ld a,(SR_CNT)
    inc a
    ld (SR_CNT),a
    cp $03
    ret c
    jr sk_go
sk_np:
    ld hl,LUTS
    ld de,LUTP
    ld bc,$0010
    ldir
    xor a
    ld (SR_CNT),a
    ret
sk_go:
    call vdp_busy
    ret nz
    xor a
    ld (SR_CNT),a
    ld hl,LUTS
    ld de,LUTS_S
    ld bc,$0010
    ldir
    xor a
    ld (SR_CH),a
sr_l:
    ld a,(SR_CH)
    ld l,a
    ld h,$00
    add hl,hl
    add hl,hl
    add hl,hl
    add hl,hl
    add hl,hl
    add hl,hl
    add hl,hl
    push hl
    ld a,$06
    out ($99),a
    ld a,$8E
    out ($99),a
    ld a,l
    out ($99),a
    ld a,h
    out ($99),a
    ld hl,SRBUF
    ld bc,$8098
    inir
    ld hl,SRBUF
    ld b,$80
    ld d,$FC
sr_c:
    ld e,(hl)
    ld a,(de)
    ld (hl),a
    inc hl
    djnz sr_c
    pop hl
    ld a,$07
    call vset_w
    ld hl,SRBUF
    ld bc,$8098
    otir
    ld hl,SR_CH
    inc (hl)
    ld a,(hl)
    cp $80
    jr nz,sr_l
    ld hl,$F101
    ld bc,$0000
rpc_l:
    ld a,(hl)
    bit 3,a
    jr z,rpc_n
    push hl
    push bc
    ld h,b
    ld l,c
    call mark_cell
    pop bc
    pop hl
rpc_n:
    inc hl
    inc hl
    inc bc
    ld a,b
    cp $03
    jr nz,rpc_l
    ld a,c
    cp $80
    jr nz,rpc_l
    ret
msx_sat_upload:
    ld hl,$DFF9
    inc (hl)
    bit 0,(hl)
    jr z,su_fwd
    ld hl,$C33F
    ld de,SATIMG
    ld b,$40
su_r1:
    ld a,(hl)
    ld (de),a
    dec hl
    inc de
    djnz su_r1
    ld hl,$C3BE
    ld de,$F880
    ld b,$40
su_r2:
    ld a,(hl)
    ld (de),a
    inc hl
    inc de
    ld a,(hl)
    ld (de),a
    inc de
    dec hl
    dec hl
    dec hl
    djnz su_r2
    ret
su_fwd:
    ld hl,$C300
    ld de,SATIMG
    ld bc,$0040
    ldir
    ld hl,$C340
    ld de,$F880
    ld bc,$0080
    ldir
    ret
L_EBC9:
    db $00
L_EBCA:
    ld a,(L_EBC9)
    or a
    ret z
    ld a,$01
    ld ($ED00),a
    call L_EA0C
    xor a
    ld ($ED00),a
    jr L_EBCA
L_EBDD:
    ld a,i
    ret pe
    ld a,i
    ret
