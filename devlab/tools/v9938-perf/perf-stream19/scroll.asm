; PERF-19: 2048-pixel original strip-map, neighbor cache copy, split SPR2 SAT.
IFNDEF BANDLINES
defc BANDLINES=10
ENDIF
defc VB=$c000
defc TICKS=$c002
defc PUBS=$c004
defc FRONT=$c006
defc COARSE=$c007
defc DESIRED=$c070 ; 11-bit world x
defc DISPLAY_X=$c072
defc FINE=$c00a
defc DIR=$c00b
defc KEY=$c00c
defc PLAYER_Y=$c00d
defc TARGET_X=$c074 ; 11-bit target world x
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
defc CAND=$c076
defc WANT=$c028
defc NEW_PAGE=$c029
defc OPP=$c02a
defc SRC_PAGE=$c02b
defc BUILDDIR=$c02c
defc EDGE_TILE=$c02d
defc TEMP_DIR=$c02e
defc LOAD=$c02f
defc TAGS=$c030 ; three 0..127 coarse strip indices
defc VALID=$c033 ; exact full-page valid bits
defc CMD=$c040 ; 15 bytes R32..46
defc MODE=$c036 ; 0 full, 1 half
defc FAST=$c037
defc LASTPUB=$c038
defc LINE_IRQS=$c03a
defc OVERFLOWS=$c03c
defc SATBUF=$c080
defc SATBOTTOM=$c100
defc BOOTPART=$c078
defc PUBLISHED_TICK=$c07a
defc PUBLISHED_LOAD=$c07c
defc PUBLISHED_Y=$c07d
defc PUBLISHED_DESIRED=$c060
defc PUBLISHED_TARGET=$c062
defc HOLDBUSY=$c064
defc HOLDPACE=$c066
defc HOLDCACHE=$c068
defc SPLITLINE=112
defc RECOVERY=16
defc TOPREG=$e7
defc BOTTOMREG=$ef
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
    ld bc,511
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
    ; Top/bottom SAT 1F200/1F600; color tables 1F000/1F400.
    ld a,TOPREG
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
    ld h,$70
    call write_addr
    ld hl,sprite_colors
    ld bc,$0098
    otir
    ld bc,$0098
    otir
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
    ld bc,$8098
    otir
    ld hl,sat_template
    ld de,SATBUF
    ld bc,256
    ldir
    ; Initially all three adjacent coarse pages are ready from strip atlas.
    xor a
    ld (VICTIM),a
    ld (TARGET),a
    call boot_page
    ld a,1
    ld (VICTIM),a
    ld (TARGET),a
    call boot_page
    ld a,2
    ld (VICTIM),a
    ld a,127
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
    ld hl,160
    ld (TARGET_X),hl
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
    call read_s1
    ld a,SPLITLINE
    out ($99),a
    ld a,$93
    out ($99),a
    ld a,$16
    out ($99),a
    ld a,$80
    out ($99),a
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
    ld b,BANDLINES
IFDEF HEAVY
    ld hl,LOAD
    bit 0,(hl)
    jr z,cap_band
    ld b,24
cap_band:
ENDIF
    cp b
    jr c,short_band
    ld a,b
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
    ; Signed modular distance on the 2048-pixel map.
    ld hl,(DESIRED)
    ld de,(DISPLAY_X)
    or a
    sbc hl,de
    ld a,h
    and 7
    or l
    jr z,prefetch_lastdir
    bit 2,h
    ld a,1
    jr z,prefetch_dir_ready
    ld a,$ff
    jr prefetch_dir_ready
prefetch_lastdir:
    ld a,(DIR)
prefetch_dir_ready:
    ld (TEMP_DIR),a
    ld hl,COARSE
    add a,(hl)
    and 127
    ld (WANT),a
    ld b,a
    ld a,(BUILD)
    or a
    jr z,choose_new
    ld a,(TARGET)
    cp b
    ret z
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
    ret nc
    ld a,(COARSE)
    add a,a
    ld hl,WANT
    sub (hl)
    and 127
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
    ld a,(FRONT)
    ld (SRC_PAGE),a
    ld a,(TEMP_DIR)
    ld (BUILDDIR),a
    bit 7,a
    ld a,(WANT)
    ld (TARGET),a
    jr nz,edge_index_ready
    add a,15
edge_index_ready:
    and 127
    ld e,a
    ld d,0
    ld hl,tilemap
    add hl,de
    ld a,(hl)
    ld (EDGE_TILE),a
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

; Packed overlap from a validated adjacent cache; new 16px strip from atlas.
launch:
    ld a,(PART)
    or a
    jr nz,new_strip
    ld a,(BUILDDIR)
    bit 7,a
    ld hl,16
    ld de,0
    jr z,overlap_xy
    ex de,hl
overlap_xy:
    ld (CMD),hl
    ld (CMD+4),de
    ld hl,240
    ld (CMD+8),hl
    ld a,(SRC_PAGE)
    jr cmd_common
new_strip:
    ld a,(EDGE_TILE)
    add a,a
    add a,a
    add a,a
    add a,a
    ld l,a
    ld h,0
    ld (CMD),hl
    ld a,(BUILDDIR)
    bit 7,a
    ld hl,240
    jr z,strip_dx
    ld hl,0
strip_dx:
    ld (CMD+4),hl
    ld hl,16
    ld (CMD+8),hl
    ld a,3
cmd_common:
    ld h,a
    ld a,(LINE)
    ld l,a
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
    ld (BOOTPART),a
    ld a,212
    ld (HEIGHT_N),a
boot_strip:
    ld a,(BOOTPART)
    ld hl,TARGET
    add a,(hl)
    and 127
    ld e,a
    ld d,0
    ld hl,tilemap
    add hl,de
    ld a,(hl)
    add a,a
    add a,a
    add a,a
    add a,a
    ld l,a
    ld h,0
    ld (CMD),hl
    ld a,(BOOTPART)
    add a,a
    add a,a
    add a,a
    add a,a
    ld l,a
    ld (CMD+4),hl
    ld hl,16
    ld (CMD+8),hl
    ld a,3
    call cmd_common
boot_poll:
    call ce_read
    jr c,boot_poll
    ld hl,BOOTPART
    inc (hl)
    ld a,(hl)
    cp 16
    jr c,boot_strip
    call mark_valid
    ret

; S#0 selected outside guarded transactions; acknowledge both IRQ sources.
read_s1:
    ld a,1
    out ($99),a
    ld a,$8f
    out ($99),a
    in a,($99)
    push af
    xor a
    out ($99),a
    ld a,$8f
    out ($99),a
    pop af
    ret
irq:
    push af
    push bc
    push de
    push hl
    in a,($99)
    ld b,a
    call read_s1
    ld c,a
    bit 6,b
    jr z,no_overflow
    ld hl,(OVERFLOWS)
    inc hl
    ld (OVERFLOWS),hl
no_overflow:
    bit 7,b
    jr nz,frame_irq
    bit 0,c
    jp z,irq_exit
    ; Both SATs overlap on lines 96..127, so switch at line 112.
    ; R5 only: no coordinate adjust, no VRAM data writes.
IFNDEF BAD_SPLIT
    ld a,BOTTOMREG
    out ($99),a
    ld a,$85
    out ($99),a
ENDIF
    ld hl,(VB)
    ld a,h
    or l
    jp z,irq_exit
    ld hl,(LINE_IRQS)
    inc hl
    ld (LINE_IRQS),hl
line_marker:
    nop
    jp irq_exit
frame_irq:
    ; Top table restored every VBlank, including held frames.
    ld a,TOPREG
    out ($99),a
    ld a,$85
    out ($99),a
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
    cpl
    and 1
    ld (LOAD),a
    ; Qualified 1 pixel per 2 ticks camera rate. No untested boost mode.
    ld a,(VB)
    and 1
    jr nz,sim_y
sim_move:
    ld a,(KEY)
    bit 7,a
    jr nz,sim_left
    ld hl,(DESIRED)
    inc hl
    ld a,h
    and 7
    ld h,a
    ld (DESIRED),hl
    ld a,1
    ld (DIR),a
    jr sim_y
sim_left:
    bit 4,a
    jr nz,sim_y
    ld hl,(DESIRED)
    dec hl
    ld a,h
    and 7
    ld h,a
    ld (DESIRED),hl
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
    ld hl,(DESIRED)
    ld de,112
    add hl,de
    ld de,(TARGET_X)
    or a
    sbc hl,de
    ld a,h
    and 7
    jr z,collect_positive
    cp 7
    jr nz,audio_tick
    ld a,l
    cp 249
    jr c,audio_tick
    jr collect_y
collect_positive:
    ld a,l
    cp 8
    jr nc,audio_tick
collect_y:
    ld a,(PLAYER_Y)
    sub 104
    jp p,dy_positive
    neg
dy_positive:
    cp 8
    jr nc,audio_tick
    ld hl,(TARGET_X)
    ld de,64
    add hl,de
    ld a,h
    and 7
    ld h,a
    ld (TARGET_X),hl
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
    ; R18/R2/SAT update only if no active band. Simulation never skipped.
    ld a,(BUSY)
    or a
    jp nz,hold_busy
    ; Candidate: one pixel toward actual modular desired camera.
    ld hl,(DESIRED)
    ld de,(DISPLAY_X)
    or a
    sbc hl,de
    ld a,h
    and 7
    or l
    jr z,same_camera
    bit 2,h
    ex de,hl
    jr z,camera_right
    dec hl
    jr camera_candidate
camera_right:
    inc hl
    jr camera_candidate
same_camera:
    ld hl,(DISPLAY_X)
camera_candidate:
    ld a,h
    and 7
    ld h,a
    ld (CAND),hl
    ld de,8
    add hl,de
    srl h
    rr l
    srl h
    rr l
    srl h
    rr l
    srl h
    rr l
    ld a,l
    and 127
    ld (NEW_PAGE),a
    call find_page
    jp c,hold_cache
    ; Candidate valid. Sixteen consecutive safe opportunities restore 1:1.
    ld (WANT),a ; temporary page, main recomputes WANT after IRQ
    ld a,(FAST)
    cp RECOVERY
    jr nc,pacing_check
    inc a
    ld (FAST),a
    cp RECOVERY
    jr c,pacing_check
    xor a
    ld (MODE),a
pacing_check:
    ld a,(MODE)
    or a
    jr z,publish
    ld hl,(VB)
    ld de,(LASTPUB)
    or a
    sbc hl,de
    ld a,h
    or a
    jr nz,publish
    ld a,l
    cp 2
    jp c,hold_pace
publish:
    ld a,(WANT)
    ld (FRONT),a
    ld a,(NEW_PAGE)
    ld (COARSE),a
    add a,a
    add a,a
    add a,a
    add a,a
    ld b,a
    ld hl,(CAND)
    ld (DISPLAY_X),hl
    ld a,l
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
    ld hl,(VB)
    ld (LASTPUB),hl
    ld hl,(PUBS)
    inc hl
    ld (PUBS),hl
pub_marker:
    nop
    jr irq_exit
hold_busy:
    ld hl,(HOLDBUSY)
    inc hl
    ld (HOLDBUSY),hl
    jr missed
hold_cache:
    ld hl,(HOLDCACHE)
    inc hl
    ld (HOLDCACHE),hl
missed:
    ld a,1
    ld (MODE),a
    xor a
    ld (FAST),a
    jr hold_visual
hold_pace:
    ld hl,(HOLDPACE)
    inc hl
    ld (HOLDPACE),hl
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
    ; Capture generation for both tables, held frames reuse this generation.
    ld hl,(VB)
    ld (PUBLISHED_TICK),hl
    ld hl,(DESIRED)
    ld (PUBLISHED_DESIRED),hl
    ld hl,(TARGET_X)
    ld (PUBLISHED_TARGET),hl
    ld a,(PLAYER_Y)
    ld (PUBLISHED_Y),a
    ld a,(LOAD)
    ld (PUBLISHED_LOAD),a
    ; 8 masks on each side per table; overlapping coverage 96..127.
    ld hl,SATBUF+1
    call mask_table
    ; coarse strip index -> absolute x
    ld a,(COARSE)
    ld l,a
    ld h,0
    add hl,hl
    add hl,hl
    add hl,hl
    add hl,hl
    ex de,hl
    push de
    ld hl,(DESIRED)
    ld bc,112
    add hl,bc
    or a
    sbc hl,de
    ld a,l
    ld (SATBUF+65),a
    ld a,(PLAYER_Y)
    dec a
    ld (SATBUF+64),a
    ; Target normal and EC versions; hide unused entry at Y=220.
    ld a,220
    ld (SATBUF+68),a
    ld (SATBUF+72),a
    xor a
    ld (SATBUF+69),a
    ld (SATBUF+73),a
    pop de
    ld hl,(TARGET_X)
    or a
    sbc hl,de
    ld a,h
    and 7
    jr z,target_normal
    cp 7
    jr nz,target_done
    ld a,l
    cp 241
    jr c,target_done
    add a,32
    ld (SATBUF+73),a
    ld a,103
    ld (SATBUF+72),a
    jr target_done
target_normal:
    ld a,l
    ld (SATBUF+69),a
    ld a,103
    ld (SATBUF+68),a
target_done:
    ; Eight more original screen-space drones, distributed vertically.
    ; One addition per actor per tick; deterministic horizontal motion.
    ld hl,SATBUF+76
    ld de,drone_y
    ld a,(VB)
    ld c,a
    push ix
    ld ix,FINE
    ld b,8
drone_loop:
    ld a,(LOAD)
    or a
    ld a,220
    jr z,drone_hide
    ld a,(de)
drone_hide:
    ld (hl),a
    inc hl
    ld a,c
    and 127
    add a,48
    add a,(ix+0)
    ld (hl),a
    inc hl
    inc hl
    inc hl
    inc de
    ld a,c
    add a,27
    ld c,a
    djnz drone_loop
    pop ix
    ; Commit the ACTIVE top SAT first, within vertical retrace.
    ld a,7
    ld h,$72
    call write_addr
    ld hl,SATBUF
    ld bc,$8098
    otir
top_marker:
    nop
    ; Bottom SAT is inactive until line IRQ, so its preparation and upload
    ; may extend into the first visible lines without touching active SAT.
    ld hl,SATBOTTOM+1
    call mask_table
    ld hl,SATBUF+64
    ld de,SATBOTTOM+64
    ld bc,64
    ldir
    ld a,7
    ld h,$76
    call write_addr
    ld hl,SATBOTTOM
    ld bc,$8098
    otir
    ret
mask_table:
    ld a,(FINE)
    add a,24
    ld de,4
    ld b,8
mask_left:
    ld (hl),a
    add hl,de
    djnz mask_left
    ld a,(FINE)
    add a,248
    ld b,8
mask_right:
    ld (hl),a
    add hl,de
    djnz mask_right
    ret
drone_y:
    defb 23,43,63,83,123,143,163,183
palette:
    defb $00,0,$00,0,$12,1,$22,1,$13,1,$23,2,$35,3,$17,6
    defb $27,7,$52,2,$72,4,$73,6,$43,4,$64,5,$56,6,$77,7
world:
    BINARY "world.bin"
tilemap:
    BINARY "map.bin"
sprite_colors:
    BINARY "colors.bin"
sprite_patterns:
    BINARY "patterns.bin"
sat_template:
    BINARY "sat.bin"
defs $8000-$,0
