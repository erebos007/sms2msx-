; PERF-18 original panorama: V9938 R18 + immutable coarse page cache.
; 3 physical bitmap pages, page 3 immutable 256x212 cyclic world;
; sliced HMMM (even x), CE fence + mode2 native sprites and border masks.
IFNDEF BANDLINES
defc BANDLINES=16
ENDIF
defc VB=$c000
defc TICKS=$c002
defc PUBS=$c004
defc FRONT=$c006
defc COARSE=$c007
defc DESIRED=$c008
defc DISPLAY_X=$c009
defc FINE=$c00a
defc DIR=$c00b
defc KEY=$c00c
defc PLAYER_Y=$c00d
defc TARGET_X=$c00e
defc SCORE=$c00f
defc BEEP=$c010
defc AUDIO=$c011
defc ACTIVE=$c013
defc BUSY=$c014 ; band transaction (stronger than CE)
defc BUILD=$c015
defc TARGET=$c016
defc VICTIM=$c017
defc LINE=$c018
defc HEIGHT_N=$c019
defc PART=$c01a
defc LASTSLICE=$c01b
defc SUBMITS=$c01d
defc COMPLETES=$c01f
defc CACHE_DONE=$c021
defc CANCELS=$c023
defc HOLDS=$c025
defc CAND=$c027
defc WANT=$c028
defc NEW_PAGE=$c029
defc OPP=$c02a
defc TAGS=$c030 ; three coarse origins
defc VALID=$c033 ; exact full-page valid bits
defc CMD=$c040 ; 15 bytes R32..46
defc SATBUF=$c080 ; 128 bytes
org $4000
defb "AB"
defw start,0,0,0
defs 6,0
start:
    ld a,5
    call $005f
    ; BIOS map our cartridge page 2.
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
    ld bc,255
    ld (hl),0
    ldir
    ; Blank screen and disable interrupt during initial copies.
    xor a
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
IFDEF NTSC
    ld a,$80
ELSE
    ld a,$82
ENDIF
    out ($99),a
    ld a,$89
    out ($99),a
    ld a,$08
    out ($99),a
    ld a,$88
    out ($99),a
    xor a
    out ($99),a
    ld a,$87
    out ($99),a
    xor a
    out ($99),a
    ld a,$92
    out ($99),a
    xor a
    out ($99),a
    ld a,$97
    out ($99),a
    xor a
    out ($99),a
    ld a,$90
    out ($99),a
    ld hl,palette
    ld bc,$209a
    otir
    ; Sprite registers: SAT 1F600, color table 1F400, pattern 1F800.
    ld a,$ef
    out ($99),a
    ld a,$85
    out ($99),a
    ld a,3
    out ($99),a
    ld a,$8b
    out ($99),a
    ld a,$3f
    out ($99),a
    ld a,$86
    out ($99),a
    ld a,6
    ld h,$40
    call write_addr
    ld hl,world
    ld d,106
upload_world:
    ld bc,$0098
    otir
    dec d
    jr nz,upload_world
    ld a,7
    ld h,$74
    call write_addr
    ld hl,sprite_colors
    ld bc,$0098
    otir
    ld bc,$0098
    otir
    ld a,7
    ld h,$78
    call write_addr
    ld hl,sprite_patterns
    ld bc,$6098
    otir
    ld hl,sat_template
    ld de,SATBUF
    ld bc,128
    ldir
    ; Initially all three adjacent coarse pages are ready.
    xor a
    ld (VICTIM),a
    ld (TARGET),a
    call boot_page
    ld a,1
    ld (VICTIM),a
    ld a,16
    ld (TARGET),a
    call boot_page
    ld a,2
    ld (VICTIM),a
    ld a,240
    ld (TARGET),a
    call boot_page
    di
    xor a
    ld (ACTIVE),a
    ld (BUSY),a
    ld (BUILD),a
    ld hl,0
    ld (SUBMITS),hl
    ld (COMPLETES),hl
    ld (CACHE_DONE),hl
    ld a,1
    ld (DIR),a
    ld a,104
    ld (PLAYER_Y),a
    ld a,160
    ld (TARGET_X),a
    ld a,$ff
    ld (KEY),a
    call update_sat
    ; PSG mixer and tone.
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
    ld a,$62 ; screen, irq, 16x16 sprites
    out ($99),a
    ld a,$81
    out ($99),a
start_marker:
    nop
    ei
    halt
main:
    ld a,(BUSY)
    or a
    jr nz,pump
    ; Only start one band per VBlank, with no pending transaction.
    di
    ld hl,(VB)
    ld de,(LASTSLICE)
    or a
    sbc hl,de
    jr z,sleep
    ; Select next directional coarse page atomically, away from front.
    call select_target
    ld a,(BUILD)
    or a
    jr z,sleep
    ld hl,(VB)
    ld (LASTSLICE),hl
    ld a,1
    ld (BUSY),a
    xor a
    ld (PART),a
    ld a,212
    ld hl,LINE
    sub (hl)
    cp BANDLINES
    jr c,short_band
    ld a,BANDLINES
short_band:
    ld (HEIGHT_N),a
band_marker:
    nop
    ei
    call launch
    jp main
sleep:
    ei
    halt
    jp main
pump:
    call ce_read
    jp c,main
    xor a
    ld (ACTIVE),a
    ld hl,(COMPLETES)
    inc hl
    ld (COMPLETES),hl
complete_marker:
    nop
    ld a,(PART)
    or a
    jr nz,band_done
    ld a,(TARGET)
    or a
    jr z,band_done
    ld a,1
    ld (PART),a
    call launch
    jp main
band_done:
    di
    ld a,(LINE)
    ld hl,HEIGHT_N
    add a,(hl)
    ld (LINE),a
    cp 212
    jr nz,band_release
    call mark_valid
    xor a
    ld (BUILD),a
    ld hl,(CACHE_DONE)
    inc hl
    ld (CACHE_DONE),hl
cache_marker:
    nop
band_release:
    xor a
    ld (BUSY),a
    ; Even an overrun never begins a new band in mid-frame.
    ld hl,(VB)
    ld (LASTSLICE),hl
    ei
    jp main

; A bank (R14), H high write address ($40..$7f), low byte 0.
write_addr:
    out ($99),a
    ld a,$8e
    out ($99),a
    xor a
    out ($99),a
    ld a,h
    out ($99),a
    ret

; find_page: A=coarse origin, returns A=0..2 CF clear or CF set.
; clobbers BC,DE,HL.
find_page:
    ld c,a
    ld hl,TAGS
    ld de,VALID
    ld b,0
find_loop:
    ld a,(de)
    or a
    jr z,find_next
    ld a,(hl)
    cp c
    jr z,find_yes
find_next:
    inc hl
    inc de
    inc b
    ld a,b
    cp 3
    jr c,find_loop
    scf
    ret
find_yes:
    ld a,b
    or a
    ret

select_target:
    ; If visual camera lags, prioritize its actual desired direction.
    ld a,(DESIRED)
    ld hl,DISPLAY_X
    sub (hl)
    jr nz,prefetch_direction
    ld a,(DIR)
prefetch_direction:
    bit 7,a
    ld a,(COARSE)
    jr nz,going_left
    add a,16
    jr want_ready
going_left:
    sub 16
want_ready:
    ld (WANT),a
    ld b,a
    ld a,(BUILD)
    or a
    jr z,choose_new
    ld a,(TARGET)
    cp b
    ret z ; continue immutable partial page
    ; Direction changed: discard only a completed-band partial page.
    xor a
    ld (BUILD),a
    ld hl,(CANCELS)
    inc hl
    ld (CANCELS),hl
cancel_marker:
    nop
choose_new:
    ld a,(WANT)
    call find_page
    ret nc ; next directional neighbor already valid
    ld a,(COARSE)
    add a,a
    ld hl,WANT
    sub (hl)
    ld (OPP),a
    ld c,0
victim_loop:
    ld a,(FRONT)
    cp c
    jr z,victim_next
    ld b,0
    ld hl,VALID
    add hl,bc
    ld a,(hl)
    or a
    jr z,victim_ok
    ld hl,TAGS
    add hl,bc
    ld a,(OPP)
    cp (hl)
    jr nz,victim_ok
victim_next:
    inc c
    ld a,c
    cp 3
    jr c,victim_loop
    ret
victim_ok:
    ld hl,VALID
    add hl,bc
    ld (hl),0
    ld a,c
    ld (VICTIM),a
    ld a,(WANT)
    ld (TARGET),a
    xor a
    ld (LINE),a
    ld a,1
    ld (BUILD),a
admit_marker:
    nop
    ret

mark_valid:
    ld a,(VICTIM)
    ld c,a
    ld b,0
    ld hl,TAGS
    add hl,bc
    ld a,(TARGET)
    ld (hl),a
    ld hl,VALID
    add hl,bc
    ld (hl),1
    ret

; Prepare packed HMMM part. Source wraps at x=256, two disjoint pieces.
; All origins multiples of 16, lines clipped, no overlaps.
launch:
    ld a,(TARGET)
    ld e,a
    ld d,0
    ld hl,256
    or a
    sbc hl,de ; width first, destination x second
    ld a,(PART)
    or a
    jr nz,part_second
    ld (CMD),de ; source x
    ld (CMD+8),hl ; width
    ld hl,0
    ld (CMD+4),hl ; dest x
    jr cmd_common
part_second:
    ld (CMD+4),hl
    ld (CMD+8),de
    ld hl,0
    ld (CMD),hl
cmd_common:
    ld a,(LINE)
    ld l,a
    ld h,3
    ld (CMD+2),hl
    ld a,(VICTIM)
    ld h,a
    ld (CMD+6),hl
    ld a,(HEIGHT_N)
    ld l,a
    ld h,0
    ld (CMD+10),hl
    ld hl,0
    ld (CMD+12),hl
    ld a,$d0
    ld (CMD+14),a
    di
    ld a,1
    ld (ACTIVE),a
    ld a,32
    out ($99),a
    ld a,$91
    out ($99),a
    ld hl,CMD
    ld bc,$0f9b
    otir
    ld hl,(SUBMITS)
    inc hl
    ld (SUBMITS),hl
submit_marker:
    nop
    ei
    ret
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

boot_page:
    xor a
    ld (LINE),a
    ld (PART),a
    ld a,212
    ld (HEIGHT_N),a
    call launch
boot_poll1:
    call ce_read
    jr c,boot_poll1
    ld a,(TARGET)
    or a
    jr z,boot_ready
    ld a,1
    ld (PART),a
    call launch
boot_poll2:
    call ce_read
    jr c,boot_poll2
boot_ready:
    call mark_valid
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
    ; Simulation tick independent of copying and publication.
    in a,($aa)
    and $f0
    or 8
    out ($aa),a
    in a,($a9)
    ld (KEY),a
    ld a,(KEY)
    bit 0,a
    jr z,sim_move ; Space boosts to 1 pixel/tick, otherwise 1/2.
    ld a,(VB)
    and 1
    jr nz,sim_y
sim_move:
    ld a,(KEY)
    bit 7,a
    jr nz,sim_left
    ld hl,DESIRED
    inc (hl)
    ld a,1
    ld (DIR),a
    jr sim_y
sim_left:
    bit 4,a
    jr nz,sim_y
    ld hl,DESIRED
    dec (hl)
    ld a,$ff
    ld (DIR),a
sim_y:
    ld a,(KEY)
    bit 5,a
    jr nz,sim_down
    ld a,(PLAYER_Y)
    cp 32
    jr z,sim_down
    dec a
    ld (PLAYER_Y),a
sim_down:
    ld a,(KEY)
    bit 6,a
    jr nz,sim_collect
    ld a,(PLAYER_Y)
    cp 176
    jr z,sim_collect
    inc a
    ld (PLAYER_Y),a
sim_collect:
    ld a,(DESIRED)
    add a,112
    ld hl,TARGET_X
    sub (hl)
    jp p,dx_positive
    neg
dx_positive:
    cp 8
    jr nc,audio_tick
    ld a,(PLAYER_Y)
    sub 104
    jp p,dy_positive
    neg
dy_positive:
    cp 8
    jr nc,audio_tick
    ld a,(TARGET_X)
    add a,64
    ld (TARGET_X),a
    ld hl,SCORE
    inc (hl)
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
    jr z,audio_silent
    dec a
    ld (BEEP),a
    ld a,9
audio_silent:
    out ($a1),a
    ld hl,(TICKS)
    inc hl
    ld (TICKS),hl
tick_marker:
    nop
    ; Never R18, R2 or SAT upload until the previous band has completed.
    ld a,(BUSY)
    or a
IFNDEF BAD_FENCE
    jr nz,hold_visual
ENDIF
    ld a,(DESIRED)
    ld hl,DISPLAY_X
    sub (hl)
    jr z,same_camera
    ld a,(DISPLAY_X)
    jp p,camera_right
    dec a
    jr camera_candidate
camera_right:
    inc a
    jr camera_candidate
same_camera:
    ld a,(DISPLAY_X)
camera_candidate:
    ld (CAND),a
    add a,8
    and $f0
    ld (NEW_PAGE),a ; temporary coarse
    call find_page
    jr c,hold_visual
    ld (FRONT),a
    ld a,(NEW_PAGE)
    ld (COARSE),a
    ld b,a
    ld a,(CAND)
    ld (DISPLAY_X),a
    sub b
    ld (FINE),a
    and 15
fence_marker:
    nop
    out ($99),a
    ld a,$92
    out ($99),a
    ld a,(FRONT)
    rlca
    rlca
    rlca
    rlca
    rlca
    or $1f
    out ($99),a
    ld a,$82
    out ($99),a
    call update_sat
    ld hl,(PUBS)
    inc hl
    ld (PUBS),hl
pub_marker:
    nop
    jr irq_exit
hold_visual:
    ld hl,(HOLDS)
    inc hl
    ld (HOLDS),hl
hold_marker:
    nop
irq_exit:
    pop hl
    pop de
    pop bc
    pop af
    ei
    reti

update_sat:
    ; R18 positive = shifts to the left. Mask physical [..7] and [248..].
    ; Left EC is always set; X = 24 + signed fine -> starts at -8+fine.
    ld a,(FINE)
    add a,24
    ld hl,SATBUF+1
    ld de,4
    ld b,14
mask_left:
    ld (hl),a
    add hl,de
    djnz mask_left
    ld a,(FINE)
    add a,248
    ld b,14
mask_right:
    ld (hl),a
    add hl,de
    djnz mask_right
    ; Player world x = desired camera + 112, target in cyclic world.
    ld a,(DESIRED)
    add a,112
    ld hl,COARSE
    sub (hl)
    ld (SATBUF+113),a
    ld a,(PLAYER_Y)
    dec a
    ld (SATBUF+112),a
    ld a,(TARGET_X)
    ld hl,COARSE
    sub (hl)
    ld (SATBUF+117),a
    ld a,7
    ld h,$76
    call write_addr
    ld hl,SATBUF
    ld bc,$8098
    otir
    ret

palette:
    defb $00,0,$00,0,$12,1,$22,1,$13,1,$23,2,$35,3,$17,6
    defb $27,7,$52,2,$72,4,$73,6,$43,4,$64,5,$56,6,$77,7
world:
    BINARY "world.bin"
sprite_colors:
    BINARY "colors.bin"
sprite_patterns:
    BINARY "patterns.bin"
sat_template:
    BINARY "sat.bin"
defs $8000-$,0
