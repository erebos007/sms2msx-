org $4000
defb "AB"
defw boot
defs 12
boot:
    ld a,4
    call $005f
    di
    ld sp,$dfef
    call sms2msx_native_slots
    ld hl,blob
    ld de,$e800
    ld bc,$1300
    ldir
    ld hl,paint_src
    ld de,$e7d0
    ld bc,blob-paint_src
    ldir
    jp $e800
include "src/backend/msx2/native_slot.asm"
paint_src:
phase $e7d0
paint_tick:
    ld a,($e760)
    or a
    ret z
    jp $faf4
erase_now:
    ld hl,$a400
    jr paint_bank
paint_sat:
    ld a,($e760)
    or a
    ret z
    ld hl,$a403
paint_bank:
    ld a,(current)
    push af
IFDEF WIDE
    ld a,33
ELSE
    ld a,31
ENDIF
    call switch
    call paint_jump
    pop af
    jp switch
paint_jump:
    jp (hl)
IFDEF WIDE
    jp resume_dispatch
ENDIF
dephase
blob:
phase $e800
defc ptr=$e700
defc dirty=$e704
defc oldx=$e705
defc oldy=$e706
defc current=$e707
defc tempbank=$e708
defc srcptr=$e709
defc count=$e70b
defc spridx=$e70d
defc sound=$e710
defc latch=$e718
defc input_previous=$e730
defc show=$e731
defc PauseHeld=$e732
defc SatBuf=$fb00
defc sprcolor=$ef00
defc sprcount=$e736
defc irqcount=$e73b
start_native:
    ld a,16
    call switch
    ld hl,$8000
    ld de,0
    ld bc,$4000
    ldir
IFDEF SMALLBANK
    ld a,2
    ld ($6000),a
    inc a
    ld ($6800),a
ELSE
    ld a,1
    ld ($6000),a
ENDIF
    ld hl,$e000
    ld de,$e001
    ld bc,$7cf
    ld (hl),0
    ldir
    ld a,$ff
    ld ($e750),a
    ld hl,$fc00
    ld de,$fc01
    ld bc,$02ff
    ld (hl),0
    ldir
    ld hl,registers
    ld b,16
.initv
    ld a,(hl)
    inc hl
    out ($99),a
    ld a,(hl)
    inc hl
    out ($99),a
    djnz initv
    ld a,7
    out ($a0),a
    ld a,$b8
    out ($a1),a
    jp $0200
registers:
    defb 4,$80,$20,$81,6,$82,$ff,$83,3,$84,$3f,$85,7,$86,0,$87
    defb $20,$88,0,$89,0,$8a,0,$8b,0,$8e,0,$8f,0,$92,0,$97
include "src/backend/msx2/native_bank.inc"
setde:
    ld (ptr),de
    ld a,d
    ret
sethl:
    ld (ptr),hl
    ld a,h
    ret
setbc:
    ld a,b
    ld (ptr),a
    ld a,c
    ld (ptr+1),a
    ret
fillwords:
    push af
    ld (ptr),de
    pop af
    jp $062b
clear_vram:
    ld hl,$e000
    ld de,$e001
    ld bc,$6ff
    ld (hl),0
    ldir
    ld a,1
    ld (dirty),a
    ret
; Convert each aligned name to the two copies of a row in the PNT ring.
putbyte:
    push af
    push hl
    ld hl,(ptr)
    bit 0,l
    jr z,write_id
IFDEF WIDE
    push af
    ld a,($e74b)
    or a
    jr z,old_flags
    pop af
    push bc
    ld b,a
    ld a,($e74a)
    ld c,a
    ld a,b
    or $80
    ld ($e74e),a
    ld a,c
    jr write_id_inner
old_flags:
    pop af
ENDIF
    and 6
    jr z,advance
    push bc
    ld b,a
IFNDEF BITMAP
    ld a,h
    and $3f
    cp $38
    jr c,nopnt
    cp $3f
    jr nc,nopnt
ENDIF
    push hl
    ld a,b
    rrca
    add a,$fb
    ld h,a
    ld a,($e74a)
    ld l,a
    ld a,(hl)
    pop hl
    or a
    jr z,nopnt
    jr write_id_inner
write_id:
    ld ($e74a),a
IFDEF WIDE
    ld a,$81
    ld ($e74e),a
    ld a,($e74a)
ENDIF
    push bc
write_id_inner:
    ld b,a
    ld a,h
    and $3f
    cp $38
    jr c,nopnt
    cp $3f
    jr nc,nopnt
    push hl
    add a,$a8
    ld h,a
    ld a,l
    and $c0
    ld c,a
    ld a,l
    rrca
    and $1f
    or c
    ld l,a
    ld (hl),b
    set 5,l
IFDEF WIDE
    ld a,($e74b)
    or a
    ld a,($e74e)
    jr nz,put_attr
    ld a,b
put_attr:
    ld (hl),a
ELSE
    ld (hl),b
ENDIF
    pop hl
    ld a,1
    ld (dirty),a
nopnt:
    pop bc
advance:
    inc hl
    ld (ptr),hl
    pop hl
    pop af
    ret
contiguous:
    call out_inc
    jr nz,contiguous
IFDEF BITMAP
    call $f849
ENDIF
    jp $06be
pairs:
    call out_inc
    jp z,$06cc
    call out_inc
    jp $06ca
out_inc:
    ld a,(hl)
    call putbyte
    inc hl
    dec b
    ret
; Native tiles directory. Leave RAM decompression to the original code.
loadblock:
    or a
    jr z,video_asset
    push ix
    ld ($ccab),a
    jp $07e4
video_asset:
    push ix
    push hl
    ld (srcptr),hl
    ld a,(current)
    ld (tempbank),a
    ld hl,$fb80
    ld de,$fb81
    ld bc,31
    ld (hl),0
    ldir
    ld a,17
    call switch
    ld ix,$8000
findasset:
    ld a,(ix+0)
    cp $ff
    jr nz,known_slot
    ld hl,$e748
    inc (hl)
    jp asset_done
known_slot:
    ld hl,(srcptr)
    ld a,(tempbank)
    bit 7,h
    jr nz,checkbank
    xor a
checkbank:
    cp (ix+0)
    jr nz,skipasset
    ld a,l
    cp (ix+1)
    jr nz,skipasset
    ld a,h
    cp (ix+2)
    jr z,foundasset
skipasset:
    ld de,8
    add ix,de
    jr findasset
foundasset:
    ld l,(ix+4)
    ld h,(ix+5)
    ld c,(ix+6)
    ld b,(ix+7)
    ld (count),bc
    ld a,(ix+3)
    call switch
    cp 30
    jr nz,normal_asset
    call $8000
    jp asset_done
normal_asset:
    ld (srcptr),hl
tileloop:
    ld hl,(ptr)
    ld a,h
    and $3f
    cp $38
    jp nc,asset_done
    cp $20
    jr c,loadspr
    ld a,h
    and $1f
    ld h,a
    srl h
    rr l
    srl h
    rr l
    ld de,(srcptr)
    ld b,3
third:
    push bc
    push hl
    ex de,hl
    push hl
    call write8
    set 5,d
    call write8
    pop de
    pop hl
    ld a,h
    add a,8
    ld h,a
    pop bc
    djnz third
    jr nexttile
loadspr:
    ld a,l
    rlca
    rlca
    rlca
    and 7
    ld e,a
    ld a,h
    and $1f
    rlca
    rlca
    rlca
    or e
    ld l,a
    ld h,0
    add hl,hl
    add hl,hl
    add hl,hl
    push hl
    ld de,sprcolor
    add hl,de
    ex de,hl
    ld hl,(srcptr)
    ld bc,24
    add hl,bc
    ld a,($c06b)
    call zone_map
    ld b,8
map_inks:
    ld a,(hl)
    push hl
    or c
    ld l,a
    ld a,($e745)
    ld h,a
    ld a,(hl)
    ld (de),a
    pop hl
    inc hl
    inc de
    djnz map_inks
    pop de
    ld a,d
    or $38
    ld d,a
    ld hl,(srcptr)
    ld bc,16
    add hl,bc
    call write8
nexttile:
    ld de,32
    ld hl,(srcptr)
    add hl,de
    ld (srcptr),hl
    ld hl,(ptr)
    add hl,de
    ld (ptr),hl
    ld hl,(count)
    dec hl
    ld (count),hl
    ld a,h
    or l
    jp nz,tileloop
asset_done:
    ld a,(tempbank)
    call switch
    pop hl
    pop ix
    ret
write8:
    xor a
    call sms2msx_vdp_write_address_regs
    ld bc,$0898
    otir
    ret
include "src/backend/msx2/vdp_address.inc"
include "src/backend/msx2/native_input.inc"
sms2msx_game_tick:
IFDEF BITMAP
    ; Publish the page and its signed X offset before the SMS SAT transfer.
    call paint_tick
skip_paint:
ENDIF
    ; P (row 4 bit 5), equivalent to the SMS pause NMI on a new press.
    ld a,4
    call row
    cpl
    and $20
    ld hl,PauseHeld
    cp (hl)
    jr z,read_pad
    ld (hl),a
    or a
    jr z,read_pad
    ld a,($c142)
    or a
    jr nz,read_pad
    ld a,($c13f)
    xor $80
    ld ($c13f),a
    xor a
    ld ($de08),a
read_pad:
    call sms2msx_input_sample
    ld e,a
    ld a,($c142)
    or a
    jr nz,demo_input
    ld a,e
    ld ($c129),a
    xor a
    ld ($c12c),a
    ret
demo_input:
    ld a,e
    cpl
    jp $0a13
int_entry:
    push af
    in a,($99)
    jp $0375
int_end:
    call sms2msx_game_present
    in a,($99)
    bit 7,a
    jr z,on_time
    ld hl,$e749
    inc (hl)
    ld hl,$e770
    dec (hl)
on_time:
    pop iy
    pop ix
    jp $03d2
screen_enable:
    ld ($c035),a
    bit 6,a
    jr nz,title_kept
    ld a,($e784)
    or a
    call nz,$fc03
    ld a,($c035)
title_kept:
IFDEF BITMAP
    bit 6,a
    jr nz,keep_mode
    ld a,($e760)
    or a
    call nz,$fc06
IFDEF WIDE
    call wide_leave
ENDIF
    ld a,($c035)
keep_mode:
    call $f846
ENDIF
    and $40
    or $20
    ld (show),a
    out ($99),a
    ld a,$81
    out ($99),a
    ret
palette:
    ld a,($e784)
    dec a
    jp z,$fc00
IFDEF BITMAP
    jp $f843
ELSE
    ld hl,$c2c0
    ld de,$e750
    ld b,16
compare_palette:
    ld a,(de)
    cp (hl)
    jr nz,palette_changed
    inc hl
    inc de
    djnz compare_palette
    ret
palette_changed:
    ld hl,$c2c0
    ld de,$e750
    ld bc,16
    ldir
    ld hl,$c2c0
    ld b,16
    xor a
    out ($99),a
    ld a,$90
    out ($99),a
pal_loop:
    ld a,(hl)
    inc hl
    and $3f
    ld e,a
    ld d,pal_lut / 256
    ld a,(de)
    out ($9a),a
    inc d
    ld a,(de)
    out ($9a),a
    djnz pal_loop
    ret
ENDIF
; PNT scroll. Two adjacent copies of each row prevent horizontal wrap spills.
sms2msx_game_present:
    ld hl,irqcount
    inc (hl)
    ld a,($e784)
    or a
    ret nz
    ld a,(show)
    bit 6,a
    ret z
IFDEF BITMAP
    ld a,($e760)
    or a
    ret nz
ENDIF
IFDEF WIDE
    ld a,(current)
    push af
    ld a,32
    call switch
    call $8000
    pop af
    jp switch
wide_column:
    ld a,(de)
    ld (hl),a
    inc de
    ld a,(de)
    or $80
    set 5,l
    ld (hl),a
    jp world_done
wide_leave:
    ld a,($e74b)
    or a
    ret z
    xor a
    ld ($e74b),a
    ld a,4
    out ($99),a
    ld a,$80
    out ($99),a
    ld a,6
    out ($99),a
    ld a,$82
    out ($99),a
    ret
resume_dispatch:
    cp 1
    jp z,$fc09
    ld ($e74b),a
    xor a
    ld ($e74c),a
    ret
load_mirrors:
    push af
    push bc
    push de
    push hl
    ld a,(current)
    push af
    ld a,31
    call switch
    call $8000
    pop af
    call switch
    pop hl
    pop de
    pop bc
    pop af
    jp $46f3
sat_dispatch:
    ld a,(current)
    push af
    ld a,32
    call switch
    call $8400
    pop af
    call switch
    ld a,($e78e)
    or a
    ret nz
    ld hl,$c200
    jp sat_old
    defs $ec48-$
ELSE
    ld a,($c03b)
    and 7
    out ($99),a
    ld a,$97
    out ($99),a
    ld a,($c037)
    and 7
IFDEF BITMAP
    ld ($e777),a
ENDIF
    out ($99),a
    ld a,$92
    out ($99),a
    ld a,($c037)
    rrca
    rrca
    rrca
    and 31
    ld c,a
    ld hl,oldx
    cp (hl)
    ld (hl),a
    jr nz,refresh
    ld a,($c03b)
    and $f8
    ld hl,oldy
    cp (hl)
    jr nz,refresh
    ld a,(dirty)
    or a
    ret z
refresh:
    xor a
    ld (dirty),a
    ld a,($c03b)
    and $f8
    ld (oldy),a
    ld l,a
    ld h,0
    add hl,hl
    add hl,hl
    add hl,hl
    ld b,$e0
    add hl,bc
    ld a,h
    cp $e7
    jr c,row_ok
    sub 7
    ld h,a
row_ok:
    xor a
    out ($99),a
    ld a,$58
    out ($99),a
    ld a,25
    ld de,32
    ld c,$98
pntrow:
    rept 32
    outi
    endr
    add hl,de
    bit 2,h
    jr z,rownext
    push af
    ld a,h
    cp $e7
    jr c,nowrap
    sub 7
    ld h,a
nowrap:
    pop af
rownext:
    dec a
    jr nz,pntrow
    ret
ENDIF
; Two 8x8 hardware sprites per SMS 8x16 cell.
IFDEF BITMAP
ENDIF
sprites:
IFDEF BITMAP
    call paint_sat
no_paint:
ENDIF
IFDEF WIDE
    jp sat_dispatch
sat_old:
ELSE
    ld hl,$c200
ENDIF
    ld de,SatBuf
    ld b,16
satloop:
    ld a,(hl)
    cp $d0
    jr z,satend
    ld a,($c03b)
    and 7
    add a,(hl)
    ld (de),a
    ld c,a
    inc e
    inc hl
IFDEF BITMAP
    ld a,($e760)
    or a
    ld a,($e777)
    jr z,regular_x
    sub 8
regular_x:
ELSE
    ld a,($c037)
    and 7
ENDIF
    add a,(hl)
    push af
    ld (de),a
    inc e
    inc hl
    ld a,(hl)
    and $fe
    ld (de),a
    inc e
    inc e
    ld a,c
    add a,8
    ld (de),a
    inc e
    pop af
    ld (de),a
    inc e
    ld a,(hl)
    or 1
    ld (de),a
    inc e
    inc e
    inc hl
    djnz satloop
satend:
IFDEF BITMAP
    ld a,($e760)
    or a
    call nz,$f840
ENDIF
    ld a,$d8
    ld (de),a
    ld a,e
    ld (sprcount),a
    ld hl,SatBuf
    xor a
    out ($99),a
    ld a,$5e
    out ($99),a
    ld a,e
    cp 128
    jr z,sat_full
    inc a
sat_full:
    ld b,a
    ld c,$98
    otir
    ld a,(sprcount)
    or a
    ret z
    rrca
    rrca
    ld b,a
    ; R5=3F selects 1E00 for the SAT. Colour stride is 16 even in
    ; 8x8 mode. Only send the eight lines the V9938 will actually use.
    ld hl,SatBuf+2
    ld de,$5c00
    ld c,$80
satcolor:
    ; Cache 32 IDs beside the SAT shadow. Bank 17 invalidates them on
    ; pose and spell updates. Slots 22..43 can change every presentation.
    push hl
    ld a,(hl)
    ld l,c
    inc c
    cp (hl)
    ld (hl),a
    pop hl
    jr nz,send_color
    cp 22
    jr c,player_ink
    cp 44
    jr c,send_color
player_ink:
    ld a,($e783)
    or a
    jr nz,skip_color
send_color:
    push bc
    ld a,e
    out ($99),a
    ld a,d
    out ($99),a
    push hl
    ld l,(hl)
    ld h,0
    add hl,hl
    add hl,hl
    add hl,hl
    ld bc,sprcolor
    add hl,bc
    ld bc,$0898
    otir
    pop hl
    pop bc
skip_color:
    ld a,e
    add a,16
    ld e,a
    jr nc,same_page
    inc d
same_page:
    ld a,l
    add a,4
    ld l,a
    djnz satcolor
    ret
; Each 16-byte map lives at F900 + zone*16, prepared from the SMS palettes.
zone_map:
    cp 22
    jr c,zone_ok
    xor a
zone_ok:
    rlca
    rlca
    rlca
    rlca
    ld c,a
    and 1
    add a,$f9
    ld ($e745),a
    res 0,c
    ret
; New player patterns requested by the game. A is the source bank/flags.
dynamic:
    ld ($c02f),a
IFDEF BITMAP
    ; The packer only rewrites pose streams in banks 6 and 7.
    jp $f740
unpacked:  ; A supplied by other_transfer
    bit 5,a
    ld a,direct-reverse_mask
    jr z,set_path
    xor a
set_path:
    ld (mask_path+1),a
    ld a,($c02f)
ENDIF
    and $1f
    call switch
    ld hl,($c136)
    bit 5,h
    jr nz,dyn_end
    ld a,h
    and $1f
    ld h,a
    srl h
    rr l
    srl h
    rr l
    ld a,l
    out ($99),a
    ld a,h
    or $78
    out ($99),a
    ld de,sprcolor
    add hl,de
    ex de,hl
    ld a,($c06b)
    call zone_map
    ld h,a
    ld l,c
    set 1,l
    ld a,(hl)
    ld ($e746),a
    set 2,l
    ld a,(hl)
    ld ($e747),a
    ld hl,($c138)
    ld bc,($c13a)
    srl b
    rr c
    srl b
    rr c

    ld a,b
    or c
    jr z,dyn_end
dynloop:
    ; Transparent index 0 and black outline 1. Keep the armour highlights.
    inc hl
    ld a,(hl)
    inc hl
    push af
IFDEF BITMAP
    ; A bright specular pixel (plane 1 without plane 2) survives a
    ; mixed scanline instead of being swallowed by adjacent armour.
    ld a,(hl)
    cpl
    dec hl
    and (hl)
    inc hl
    jr nz,light
    or (hl)
ELSE
    and (hl)
ENDIF
    jr z,light
    ld a,($e747)
    jr shade
light:
    ld a,($e746)
shade:
    ld (de),a
    inc de
    pop af
    or (hl)
    inc hl
    or (hl)
    inc hl
IFDEF BITMAP
mask_path:
    jr direct
reverse_mask:
ELSE
    push hl
    ld hl,$c02f
    bit 5,(hl)
    pop hl
    jr z,direct
ENDIF
    push hl
    ld h,1
    ld l,a
    ld a,(hl)
    pop hl
direct:
    out ($98),a
    dec bc
    ld a,b
    or c
    jr nz,dynloop
dyn_end:
    xor a
    ld ($c135),a
    ret
; Tone periods share the same scale on NTSC SN76489 and AY.
psg:
    push af
    push hl
    push de
    push bc
    ld b,a
    bit 7,a
    jr z,highbits
    rrca
    rrca
    rrca
    rrca
    and 7
    ld (latch),a
    bit 0,a
    jr nz,volume
    cp 6
    jp z,noise_period
    ld e,a
    ld d,0
    ld hl,sound
    add hl,de
    ld a,b
    and 15
    ld (hl),a
    jp psg_done
highbits:
    ld a,(latch)
    cp 6
    jp nc,psg_done
    bit 0,a
    jp nz,psg_done
    ld e,a
    ld d,0
    ld hl,sound
    add hl,de
    out ($a0),a
    ld a,b
    rrca
    rrca
    rrca
    rrca
    ld b,a
    and $f0
    or (hl)
    out ($a1),a
    ld a,e
    inc a
    out ($a0),a
    ld a,b
    and 3
    out ($a1),a
    jp psg_done
volume:
    srl a
    cp 3
    jr z,noise_volume
    cp 2
    jr nz,tone_volume
    ld a,b
    cpl
    and 15
    ld ($e719),a
    ld a,($e71a)
    or a
    jp nz,psg_done
    ld a,2
tone_volume:
    add a,8
    out ($a0),a
    ld a,b
    cpl
    and 15
    out ($a1),a
    jp psg_done
; AY shares channel C between noise effects and the third tone.
noise_period:
    ld a,b
    and 3
    ld e,a
    ld d,0
    ld hl,noise_rates
    add hl,de
    ld a,6
    out ($a0),a
    ld a,(hl)
    out ($a1),a
    jp psg_done
noise_rates:
    defb 8,16,31,12
noise_volume:
    ld a,b
    cpl
    and 15
    ld ($e71a),a
    ld b,a
    ld a,7
    out ($a0),a
    ld a,$9c
    jr nz,noise_mix
    ld a,($e719)
    ld b,a
    ld a,$b8
noise_mix:
    out ($a1),a
    ld a,10
    out ($a0),a
    ld a,b
    out ($a1),a
psg_done:
    pop bc
    pop de
    pop hl
    pop af
    ret
silence:
    ld hl,$8434
    ld b,10
sil_loop:
    ld a,(hl)
    inc hl
    call psg
    djnz sil_loop
    jp $842f

; Save and restore the logical tile IDs for the shop and status screens.
save_map:
    ld hl,$e000
    ld de,$ce00
    ld b,28
save_row:
    push bc
    ld bc,32
    ldir
    ld bc,32
    add hl,bc
    pop bc
    djnz save_row
    ret
restore_map:
    ld hl,$ce00
    ld de,$e000
    ld b,28
restore_row:
    push bc
    push hl
    ld bc,32
    ldir
    pop hl
    ld bc,32
    ldir
    pop bc
    djnz restore_row
    ld a,1
    ld (dirty),a
    ret
; 3EC6 copies a 28-entry world column. Update both PNT copies directly
; rather than simulating 56 SMS data writes inside a single interrupt.
world_column:
    xor a
    ld ($c06d),a
    inc a
    ld (dirty),a
    ld hl,($c06e)
    ld a,h
    and 7
    or $e0
    ld h,a
    ld a,l
    and $c0
    ld b,a
    ld a,l
    rrca
    and $1f
    or b
    ld l,a
    ld de,$c070
    ld b,28
world_next:
IFDEF WIDE
    ld a,($e74b)
    or a
    jp nz,wide_column
ENDIF
    ld a,(de)
    ld c,a
    inc de
    ld a,(de)
    and 6
    jr z,no_mirror
    push hl
    rrca
    add a,$fb
    ld h,a
    ld l,c
    ld a,(hl)
    pop hl
    or a
    jr z,no_mirror
    ld c,a
no_mirror:
    ld a,c
    ld (hl),a
    set 5,l
    ld (hl),a
world_done:
    inc de
    ld a,l
    add a,32
    ld l,a
    jr nc,world_same
    inc h
    ld a,h
    cp $e7
    jr c,world_same
    ld h,$e0
world_same:
    djnz world_next
    ret
IFNDEF WIDE
load_mirrors:
    push af
    push bc
    push de
    push hl
    ld a,(current)
    push af
    ld a,31
    call switch
    call $8000
    pop af
    call switch
    pop hl
    pop de
    pop bc
    pop af
    jp $46f3
ENDIF
pal_lut equ $f700
    dephase
blob_end:
