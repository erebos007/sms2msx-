; Compare real V9938 transfers of a 240x192 SCREEN5 rectangle.
; Mode 1 HMMM, 2 OTIR, 3 unrolled OUTI, 4 HMMC. No game assets.
org $4000
start:
    defb 'A','B'
    defw entry
    defs 12
defc mode=$c101
defc sprites=$c102
defc desc=$c200
defc payload=$c400
entry:
    di
    ld sp,$dfef
    ld hl,registers
    ld b,registers_end-registers
    ld c,$99
    otir
    xor a
    ld (mode),a
    ld a,$a5
    ld ($c100),a
ready:
    ld a,(mode)
    or a
    jr z,ready
    ld a,(sprites)
    or a
    ld a,$28
    jr nz,setup_r8
    or 2
setup_r8:
    out ($99),a
    ld a,$88
    out ($99),a
begin:
    ld a,(mode)
    cp 1
    jr z,copy_vram
    cp 4
    jp z,upload_hmmc
    jp upload_cpu
copy_vram:
    ld hl,hmmm
    call issue
    jp finish

upload_cpu:
    ld de,0
    ld a,192
    ld ($c103),a
cpu_row:
    ld a,d
    and $40
    rlca
    rlca
    or 4
    out ($99),a
    ld a,$8e
    out ($99),a
    ld a,e
    out ($99),a
    ld a,d
    and $3f
    or $40
    out ($99),a
    ld hl,payload
    ld bc,$7898
    ld a,(mode)
    cp 3
    jp z,cpu_unrolled
    otir
    jp cpu_next
cpu_unrolled:
    rept 120
    outi
    endr
cpu_next:
    ld a,e
    add a,128
    ld e,a
    jr nc,cpu_count
    inc d
cpu_count:
    ld hl,$c103
    dec (hl)
    jp nz,cpu_row
    xor a
    out ($99),a
    ld a,$8e
    out ($99),a
    jp finish

upload_hmmc:
    ld hl,hmmc
    ld de,desc
    ld bc,15
    ldir
    ld a,(payload)
    ld (desc+12),a
    ld hl,desc
    call issue
    ld a,$ac                 ; R44, disable indirect auto-increment
    out ($99),a
    ld a,$91
    out ($99),a
    ld a,2
    out ($99),a
    ld a,$8f
    out ($99),a
    ld d,192
    ld hl,payload+1
    ld b,119
hmmc_wait:
    in a,($99)
    bit 7,a
    jr z,hmmc_wait
    ld a,(hl)
    out ($9b),a
    inc hl
    djnz hmmc_wait
    dec d
    jr z,hmmc_end
    ld hl,payload
    ld b,120
    jr hmmc_wait
hmmc_end:
    jp finish

issue:
    ld a,32
    out ($99),a
    ld a,$91
    out ($99),a
    ld bc,$0f9b
    otir
    ret
finish:
    ld a,2
    out ($99),a
    ld a,$8f
    out ($99),a
wait_done:
    in a,($99)
    and 1
    jr nz,wait_done
    xor a
    out ($99),a
    ld a,$8f
    out ($99),a
hold:
    jr hold
registers:
    defb 6,$80,$62,$81,$7f,$82,$ff,$83,3,$84,$3f,$85,8,$86,0,$87
    defb $2a,$88,0,$89,0,$8a,0,$8b,0,$8e,0,$8f,0,$92,0,$97
registers_end:
hmmm: defw 0,768,0,512,240,192
      defb 0,0,$d0
hmmc: defw 0,0,0,512,240,192
      defb 0,0,$f0
    defs $4000-($-start),$ff
