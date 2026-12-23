; Pixel Courier: original interactive copy-engine demo, no external assets.
; Arrows move, collect diamond, score modulo 10, targets cycle.
defc VB=$c000
defc FLIPS=$c002
defc UPDATES=$c004
defc FRONT=$c006
defc BACK=$c007
defc PLAYERX=$c008
defc PLAYERY=$c009
defc TX=$c00a
defc TY=$c00b
defc SCORE=$c00c
defc KEY=$c00d
defc OLD0=$c020 ; valid,x,y,tx,ty per physical screen page
defc COUNT=$c02a
defc PTR=$c02b
defc COPY_IN=$c040
defc OLD_PTR=$c04d
defc LASTVB=$c04f
org $4000
defb "AB"
defw start,0,0,0
defs 6,0
start:
    ld a,5
    call $005f
    ; BIOS only maps the boot page of the cartridge. Map its slot in page 2.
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
    jr z,slot_primary
    or c
    ld c,a
    ld de,4
    add hl,de
    ld a,(hl)
    and $0c
    or c
    jr slot_ready
slot_primary:
    ld a,c
slot_ready:
    ld hl,$8000
    call $0024
    di
    ld sp,$f000
    ld hl,VB
    ld de,VB+1
    ld bc,95
    ld (hl),0
    ldir
    ; IRQ off until initialized. Native IM2 VBlank only.
    ld a,$40
    out ($99),a
    ld a,$81
    out ($99),a
    ld hl,$e000
    ld de,$e001
    ld bc,256
    ld (hl),$e2
    ldir
    ld a,$c3
    ld ($e2e2),a
    ld hl,irq
    ld ($e2e3),hl
    ld a,$e0
    ld i,a
    im 2
    ; 212 lines, PAL, sprites disabled. Native palette.
IFDEF NTSC
    ld a,$80
ELSE
    ld a,$82
ENDIF
    out ($99),a
    ld a,$89
    out ($99),a
    ld a,$0a
    out ($99),a
    ld a,$88
    out ($99),a
    xor a
    out ($99),a
    ld a,$90
    out ($99),a
    ld hl,palette
    ld bc,$209a
    otir
    ; Load background in page 3 (Y=768), atlas in page 2 (Y=512).
    ld a,6
    call vram_write
    ld hl,background
    ld d,106
upload_bg:
    ld bc,$0098
    otir
    dec d
    jr nz,upload_bg
    ld a,4
    call vram_write
    ld hl,atlas
    ld d,8
upload_atlas:
    ld bc,$0098
    otir
    dec d
    jr nz,upload_atlas
    ; Initial full background copies to both bitmap pages.
    ld hl,0
    ld (COPY_IN),hl
    ld (COPY_IN+4),hl
    ld (COPY_IN+6),hl
    ld hl,768
    ld (COPY_IN+2),hl
    ld hl,256
    ld (COPY_IN+8),hl
    ld hl,212
    ld (COPY_IN+10),hl
    xor a
    ld (COPY_IN+12),a
    call copy_exec
    ld hl,256
    ld (COPY_IN+6),hl
    call copy_exec
    ld a,31
    ld (PLAYERX),a
    ld a,64
    ld (PLAYERY),a
    call target_from_score
    di
    ld a,$1f
    out ($99),a
    ld a,$82
    out ($99),a
    in a,($99)
    ld a,$60
    out ($99),a
    ld a,$81
    out ($99),a
demo_start:
    nop
    ei
    halt ; align the first update with VBlank, not arbitrary startup phase
main:
    call read_input
    call collect
    ld hl,(UPDATES)
    inc hl
    ld (UPDATES),hl
update_marker:
    nop
    ld a,(FRONT)
    xor 1
    ld (BACK),a
    ld hl,OLD0
    or a
    jr z,old_ready
    ld de,5
    add hl,de
old_ready:
    ld (OLD_PTR),hl
    ld a,(hl)
    or a
    jr z,draw_layers
    inc hl
    ld a,(hl)
    inc hl
    ld b,(hl)
    call restore_obj
    ld hl,(OLD_PTR)
    inc hl
    inc hl
    inc hl
    ld a,(hl)
    inc hl
    ld b,(hl)
    call restore_obj
draw_layers:
    ld a,(TX)
    ld hl,TY
    ld b,(hl)
    ld c,16
    call draw_obj
    ld a,(PLAYERX)
    ld hl,PLAYERY
    ld b,(hl)
    ld c,0
    call draw_obj
    call draw_score
    ld hl,(OLD_PTR)
    ld (hl),1
    inc hl
    ld a,(PLAYERX)
    ld (hl),a
    inc hl
    ld a,(PLAYERY)
    ld (hl),a
    inc hl
    ld a,(TX)
    ld (hl),a
    inc hl
    ld a,(TY)
    ld (hl),a
ready_marker:
    nop
    ; Present at the next VBlank, not mid-frame.
    ld hl,(VB)
    ld (LASTVB),hl
wait_vblank:
    halt
    ld hl,(VB)
    ld de,(LASTVB)
    or a
    sbc hl,de
    jr z,wait_vblank
    di
    ld a,(BACK)
    ld (FRONT),a
    rlca
    rlca
    rlca
    rlca
    rlca
    or $1f
    out ($99),a
    ld a,$82
    out ($99),a
    ld hl,(FLIPS)
    inc hl
    ld (FLIPS),hl
flip_marker:
    nop
    ei
    jp main
; R14 bank A, CPU write at bank offset 0.
vram_write:
    out ($99),a
    ld a,$8e
    out ($99),a
    xor a
    out ($99),a
    ld a,$40
    out ($99),a
    ret
; A=x B=y. Restore 16x16 from immutable background page (3).
restore_obj:
    ld l,a
    ld h,0
    ld (COPY_IN),hl
    ld (COPY_IN+4),hl
    ld l,b
    ld h,3
    ld (COPY_IN+2),hl
    ld a,(BACK)
    ld h,a
    ld (COPY_IN+6),hl
    ld hl,16
    ld (COPY_IN+8),hl
    ld (COPY_IN+10),hl
    xor a
    ld (COPY_IN+12),a
    jp copy_exec
; A=x B=y C=atlas x; transparent logical copy.
draw_obj:
    ld l,c
    ld h,0
    ld (COPY_IN),hl
    ld hl,512
    ld (COPY_IN+2),hl
    ld l,a
    ld h,0
    ld (COPY_IN+4),hl
    ld l,b
    ld a,(BACK)
    ld h,a
    ld (COPY_IN+6),hl
    ld hl,16
    ld (COPY_IN+8),hl
    ld (COPY_IN+10),hl
    ld a,1
    ld (COPY_IN+12),a
    jp copy_exec
draw_score:
    ld a,(SCORE)
    add a,a
    add a,a
    add a,a
    add a,32
    ld l,a
    ld h,0
    ld (COPY_IN),hl
    ld hl,512
    ld (COPY_IN+2),hl
    ld hl,224
    ld (COPY_IN+4),hl
    ld a,(BACK)
    ld h,a
    ld l,8
    ld (COPY_IN+6),hl
    ld hl,8
    ld (COPY_IN+8),hl
    ld hl,12
    ld (COPY_IN+10),hl
    xor a
    ld (COPY_IN+12),a
    jp copy_exec
copy_exec:
    ld hl,COPY_IN
    call blit_plan
    ret c
    ld (COUNT),a
    ld (PTR),hl
copy_loop:
    di
    ld a,32
    out ($99),a
    ld a,$91
    out ($99),a
    ld hl,(PTR)
    ld bc,$0f9b
    otir
    ld (PTR),hl
    ei
copy_poll:
    di
    ld a,2
    out ($99),a
    ld a,$8f
    out ($99),a
    in a,($99)
    rra
    push af
    xor a
    out ($99),a
    ld a,$8f
    out ($99),a
    pop af
    ei
    jr c,copy_poll
    ld hl,COUNT
    dec (hl)
    jr nz,copy_loop
    ret
read_input:
    in a,($aa)
    and $f0
    or 8
    out ($aa),a
    in a,($a9)
    ld (KEY),a
    bit 4,a
    jr nz,no_left
    ld a,(PLAYERX)
    sub 3
    cp 8
    jr nc,left_ok
    ld a,8
left_ok:
    ld (PLAYERX),a
no_left:
    ld a,(KEY)
    bit 7,a
    jr nz,no_right
    ld a,(PLAYERX)
    add a,3
    cp 233
    jr c,right_ok
    ld a,232
right_ok:
    ld (PLAYERX),a
no_right:
    ld a,(KEY)
    bit 5,a
    jr nz,no_up
    ld a,(PLAYERY)
    sub 3
    cp 28
    jr nc,up_ok
    ld a,28
up_ok:
    ld (PLAYERY),a
no_up:
    ld a,(KEY)
    bit 6,a
    ret nz
    ld a,(PLAYERY)
    add a,3
    cp 189
    jr c,down_ok
    ld a,188
down_ok:
    ld (PLAYERY),a
    ret
collect:
    ; axis distance <12: overlap original diamond and player
    ld a,(PLAYERX)
    ld hl,TX
    sub (hl)
    jr nc,dx_abs
    neg
dx_abs:
    cp 12
    ret nc
    ld a,(PLAYERY)
    ld hl,TY
    sub (hl)
    jr nc,dy_abs
    neg
dy_abs:
    cp 12
    ret nc
    ld a,(SCORE)
    inc a
    cp 10
    jr c,score_ok
    xor a
score_ok:
    ld (SCORE),a
    call target_from_score
collect_marker:
    nop
    ret
target_from_score:
    ld a,(SCORE)
    add a,a
    ld e,a
    ld d,0
    ld hl,targets
    add hl,de
    ld a,(hl)
    ld (TX),a
    inc hl
    ld a,(hl)
    ld (TY),a
    ret
irq:
    push af
    push hl
    in a,($99)
    bit 7,a
    jr z,irq_exit
    ld hl,(VB)
    inc hl
    ld (VB),hl
irq_exit:
    pop hl
    pop af
    ei
    reti
targets:
    defb 151,64,151,154,47,154,47,40,208,40,208,172,78,172,78,72,190,72,120,120
; RB byte, G byte for each palette entry (3-bit channels).
palette:
    defb $00,0,$01,0,$12,1,$22,1,$13,1,$23,2,$35,3,$17,6
    defb $27,7,$52,2,$72,4,$73,6,$43,4,$64,5,$56,6,$77,7
include "blit.asm"
background:
    BINARY "background.bin"
atlas:
    BINARY "atlas.bin"
defs $8000-$,0
