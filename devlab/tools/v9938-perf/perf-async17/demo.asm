; Pixel Courier 17: original interactive asynchronous SCREEN5 fixture.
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
defc LOAD=$c00e
defc DRONE1=$c00f
defc DRONE2=$c010
defc DRONE3=$c011
defc STATE=$c012 ; 0 idle, 1 building/rendering, 2 ready
defc MODE=$c013 ; 0 full, 1 half
defc FAST=$c014 ; consecutive same-tick completions
defc QN=$c015 ; queued commands remaining, includes active
defc ACTIVE=$c016
defc ERR=$c017
defc GEN=$c018 ; immutable admitted tick
defc LASTFLIP=$c01a
defc QB=$c01c ; tail pointer while building
defc QR=$c01e ; next descriptor
defc OLD0=$c020 ; valid plus ten-byte snapshot; two 11-byte histories
defc SNAP=$c036 ; ten bytes copied from PLAYERX..DRONE3
defc COPY_IN=$c040
defc OLD_PTR=$c04d
defc COUNT=$c04f
defc PTR=$c050
defc PUBLISHED=$c052 ; generation, zero denotes initial background
defc AUDIO=$c054 ; independent tick count
defc BEEP=$c056
defc SUBMITS=$c057
defc COMPLETES=$c059
defc WORK=$c05b ; cooperative useful-work proxy count
defc QBUF=$c300
defc QMAX=21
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
    ld bc,127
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
    call boot_copy
    ld hl,256
    ld (COPY_IN+6),hl
    call boot_copy
    ld a,31
    ld (PLAYERX),a
    ld a,64
    ld (PLAYERY),a
    call target_from_score
    di
    ; PSG channel A: simple pickup tone. R7 preserves the MSX joystick port directions.
    ld a,7
    out ($a0),a
    in a,($a2)
    and $c0
    or $3e
    out ($a1),a
    xor a
    out ($a0),a
    ld a,$80
    out ($a1),a
    ld a,1
    out ($a0),a
    xor a
    out ($a1),a
    ld a,8
    out ($a0),a
    xor a
    out ($a1),a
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
    ; First IRQ increments VB and updates live state.
    halt
main:
    di
    ld a,(STATE)
    cp 2
    jr z,sleep_atomic
    or a
    jr z,admit_check
    ei
    call pump
    ; Small interruptible independent-work slice (proxy, not game logic).
    ld b,24
work_slice:
    djnz work_slice
    ld hl,(WORK)
    inc hl
    ld (WORK),hl
    jp main
sleep_atomic:
    ei
    halt
    jp main
admit_check:
    ld hl,(VB)
    ld de,(GEN)
    or a
    sbc hl,de
    jr z,sleep_atomic
    ; Atomic capture of generation, physical back page, all live scene bytes.
    ld a,1
    ld (STATE),a
    ld hl,(VB)
    ld (GEN),hl
    ld a,(FRONT)
    xor 1
    ld (BACK),a
    ld hl,PLAYERX
    ld de,SNAP
    ld bc,10
    ldir
    ei
admit_marker:
    nop
    xor a
    ld (QN),a
    ld (ACTIVE),a
    ld hl,QBUF
    ld (QB),hl
    ld (QR),hl
    ; Restore prior physical-page footprint, even if older than last frame.
    ld hl,OLD0
    ld a,(BACK)
    or a
    jr z,old_ready
    ld de,11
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
    ; Extra moving objects from OLD snapshot only.
    ld hl,(OLD_PTR)
    ld de,7
    add hl,de
    ld a,(hl)
    or a
    jr z,draw_layers
    inc hl
    ld a,(hl)
    ld b,32
    call restore_obj
    ld hl,(OLD_PTR)
    ld de,9
    add hl,de
    ld a,(hl)
    ld b,176
    call restore_obj
    ld hl,(OLD_PTR)
    ld de,10
    add hl,de
    ld a,(hl)
    ld b,112
    call restore_obj
draw_layers:
    ld a,(SNAP+6)
    or a
    jr z,draw_actors
    ld a,(SNAP+7)
    ld b,32
    ld c,112
    call draw_obj
    ld a,(SNAP+8)
    ld b,176
    ld c,128
    call draw_obj
    ld a,(SNAP+9)
    ld b,112
    ld c,144
    call draw_obj
draw_actors:
    ld a,(SNAP+2)
    ld hl,SNAP+3
    ld b,(hl)
    ld c,16
    call draw_obj
    ld a,(SNAP)
    ld hl,SNAP+1
    ld b,(hl)
    ld c,0
    call draw_obj
    call draw_score
    ; Queue fully built before asynchronous submission starts.
    jp main
; Enqueue immutable descriptors in dependency order, capacity checked.
queue_copy:
    ld hl,COPY_IN
    call blit_plan
    jr c,queue_fault
    ld b,a
    ld a,(QN)
    add a,b
    cp QMAX+1
    jr nc,queue_fault
    ld (QN),a
    ld de,(QB)
queue_append:
    push bc
    ld bc,15
    ldir
    pop bc
    djnz queue_append
    ld (QB),de
    ret
queue_fault:
    ld a,1
    ld (ERR),a
    ret
; One CE observation per call, never waits for VDP. At most one command
; in flight; queue entries not reused until page ready / flip.
pump:
    ld a,(ERR)
    or a
    ret nz ; fail closed; never publish partial page
    ld a,(ACTIVE)
    or a
    jr z,pump_next
    call ce_read
    ret c
    xor a
    ld (ACTIVE),a
    ld hl,(COMPLETES)
    inc hl
    ld (COMPLETES),hl
complete_marker:
    nop
    ld hl,QN
    dec (hl)
pump_next:
    ld a,(QN)
    or a
    jr z,frame_ready
    di
    ld a,32
    out ($99),a
    ld a,$91
    out ($99),a
    ld hl,(QR)
    ; R32..46, last byte starts command.
    ld bc,$0f9b
    otir
    ld (QR),hl
    ld a,1
    ld (ACTIVE),a
    ld hl,(SUBMITS)
    inc hl
    ld (SUBMITS),hl
submit_marker:
    nop
    ei
IFDEF EARLY_READY
    jp frame_ready ; negative control: before CE clear / remaining descriptors
ELSE
    ret
ENDIF
frame_ready:
    ld hl,(OLD_PTR)
    ld (hl),1
    inc hl
    ex de,hl
    ld hl,SNAP
    ld bc,10
    ldir
    di
    ; Same-generation completion is a measured fast frame.
    ; 8 consecutive fast completions required before returning to full rate.
    ld hl,(VB)
    ld de,(GEN)
    or a
    sbc hl,de
    jr nz,slow_ready
    ld a,(FAST)
    cp 8
    jr nc,fast_limit
    inc a
    ld (FAST),a
    cp 8
    jr c,fast_limit
    xor a
    ld (MODE),a
    jr fast_limit
slow_ready:
    xor a
    ld (FAST),a
fast_limit:
    ld a,2
    ld (STATE),a
ready_marker:
    nop
    ei
    ret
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
    jp queue_copy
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
    jp queue_copy
draw_score:
    ld a,(SNAP+4)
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
    jp queue_copy
boot_copy:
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
    call ce_read
    jr c,copy_poll
    ld hl,COUNT
    dec (hl)
    jr nz,copy_loop
    ret
; Select S#2, read CE, restore S#0 before EI; preserve carry.
ce_read:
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
    push bc
    push de
    push hl
    in a,($99)
    bit 7,a
    jp z,irq_exit
    ld hl,(VB)
    inc hl
    ld (VB),hl
    ; Publish only a fully completed snapshot. Under half-rate, wait
    ; until at least two VBlanks since the prior publication.
    ld a,(STATE)
    cp 2
    jr z,irq_ready
    cp 1
    jr nz,irq_sim
    ld a,1
    ld (MODE),a ; observed missed render deadline
    xor a
    ld (FAST),a
    jr irq_sim
irq_ready:
    ld a,(MODE)
    or a
    jr z,irq_flip
    ld de,(LASTFLIP)
    or a
    sbc hl,de
    ld a,h
    or a
    jr nz,irq_flip
    ld a,l
    cp 2
    jr c,irq_sim
irq_flip:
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
    ld hl,(VB)
    ld (LASTFLIP),hl
    ld hl,(GEN)
    ld (PUBLISHED),hl
    ld hl,(FLIPS)
    inc hl
    ld (FLIPS),hl
    xor a
    ld (STATE),a
flip_marker:
    nop
irq_sim:
IFDEF SKIP_SIM
    ; Negative control: incorrect simulation throttled to half rate.
    ld a,(MODE)
    or a
    jr z,do_sim
    ld a,(VB)
    and 1
    jr nz,irq_exit
do_sim:
ENDIF
    call read_input
    ld a,(KEY)
    cpl
    and 1
    ld (LOAD),a ; Space held -> three additional original moving objects
    ld a,(VB)
    and 63
    add a,a
    add a,40
    ld (DRONE1),a
    ld a,210
    ld hl,DRONE1
    sub (hl)
    ld (DRONE2),a
    ld a,(VB)
    add a,24
    and 63
    add a,a
    add a,80
    ld (DRONE3),a
    ld a,(SCORE)
    push af
    call collect
    pop af
    ld hl,SCORE
    cp (hl)
    jr z,audio_tick
    ld a,5
    ld (BEEP),a
audio_tick:
    ld hl,(AUDIO)
    inc hl
    ld (AUDIO),hl
    ld a,8
    out ($a0),a
    ld a,(BEEP)
    or a
    jr z,silent
    dec a
    ld (BEEP),a
    ld a,9
silent:
    out ($a1),a
    ld hl,(UPDATES)
    inc hl
    ld (UPDATES),hl
update_marker:
    nop
irq_exit:
    pop hl
    pop de
    pop bc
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
