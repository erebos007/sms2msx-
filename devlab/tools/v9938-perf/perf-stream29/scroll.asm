; PERF-28: bounded two-object bitmap compositor with dynamic raster admission.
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
defc DIRTY=$c200 ; 3 validity bytes, per physical page
defc DIRTYX=$c203
defc PATCHCOUNT=$c206
defc PATCH0=$c290 ; four union indices
defc PATCHES=$c209 ; word completed ghost patches
defc OVTICK=$c240
defc OVDES=$c242
defc OVTARGET=$c244
defc OVY=$c246
defc OVLOAD=$c247
defc OVCAM=$c248
defc OVCOARSE=$c24a
defc OVPAGE=$c24b
defc OVX=$c24c
defc OVPENDING=$c24d
defc OVREADY=$c24e
defc LINEREADY=$c24f
defc OVCOUNT=$c250
defc OVIDX=$c251
defc OVOLDX=$c252
defc OVOLDVALID=$c253
defc OVFAULT=$c254
defc OVDROPS=$c255
defc OVSTARTS=$c257
defc OVDONES=$c259
defc OVFRONT=$c25b
defc DIRTY_Y0=$c210 ; per physical page, both actors share enable receipt
defc DIRTY_X1=$c213
defc DIRTY_Y1=$c216
defc OVY0=$c260
defc OVX1=$c261
defc OVY1=$c262
defc OVOLDY0=$c263
defc OVOLDX1=$c264
defc OVOLDY1=$c265
defc OVSLOT=$c266
defc LATEARM=$c267
defc LATES=$c268 ; word
defc OVOBJ=$c26a
defc OVRAWX=$c26b
defc OVRAWY=$c26c
defc OVCUT=$c26d ; number of commands in early phase
defc OVPHASE=$c26e
defc OVOPS=$c294 ; six ops, 0/1 first restore, 2/3 draw, 4/5 second restore
defc OVOP=$c274
defc OVLATEOLD=$c275
defc OVRESUMES=$c276 ; word
defc OVREJECTS=$c278 ; word admission rejects
defc EARLYARM=$c27a
defc EARLYLINE=$c29a
defc RSOURCE=$c29b ; two source pages
defc RPOS=$c29d ; two source x coords
defc RACTOR=$c29f
defc RX=$c2a0
defc RY=$c2a1
defc RW=$c2a2
defc RP=$c2a3
defc RSX=$c2a4
defc RXEND=$c2a5
defc RYEND=$c2a6
defc PLANREADY=$c2a7
defc GEOMY=$c2a8 ; restore0, restore1, draw0, draw1
defc GEOMENABLE=$c2ac
defc PHASEMASK=$c2ad ; operations deferred to late/pre raster
defc PREDEAD=$c2ae ; dynamic pre deadline
defc PREMIN=$c2af
defc PRECOUNT=$c2b0
defc GEOMMAX=$c2b1
defc POSTBAND=$c2b2 ; post-pre streamer height
defc PRESPLIT=$c2b3 ; geometric cut at publication (0 = draw-only deferred)
defc GEOMCUT=$c2b4 ; threshold for geometric pre partition
defc LATELINE=$c2b5 ; late write admission comparator
defc COSTMODE=$c2b6 ; 1 dual deferred, 2 low-heavy, 3 dynamic spatial gap, 4 seam overlap
defc COST_EARLY=$c2b7 ; cost in nominal NTSC raster lines
defc COST_PRE=$c2b8
defc COST_BAD=$c2b9
defc COST_REJECTS=$c2ba ; word
defc COST_LIMIT=$c2bc ; stream cost budget for new mode
defc COST_USED=$c2bd ; predicted chosen stream cost
defc GAP_INDEX=$c2be
defc GAP_Y=$c2bf
defc GAP_MASK=$c2c0
defc GAP_EARLY=$c2c1
defc GAP_BEST=$c2c2
defc GAP_BEST_MASK=$c2c3
defc GAP_BEST_EARLY=$c2c4
defc PREBUILT_N=$c2c5 ; prefix of immutable deep pre descriptors
defc PREBUILT_HITS=$c2c6 ; word (commands sent directly)
defc PREBUILT_BUF=$c500 ; six 16-byte slots, outside ASCII8 resources
defc STREAM_N=$c2c8 ; next unprepared band part (part 0 always live)
defc STREAM_HITS=$c2c9 ; word
defc STREAM_BUF=$c600 ; six 16-byte slots, independent of bitmap queue

defc EARLYS=$c27b ; word
defc PREARM=$c27d
defc PRESLICE=$c27e
defc PRESTARTS=$c280 ; word
defc PREDEADLINES=$c282 ; word
defc PRESLOT=255
IFDEF BAD_PREDEADLINE
defc PRELINE=48
ELSE
defc PRELINE=96
ENDIF
defc SLOT_EARLY=64
defc SLOT_LATE=128
defc OVATLAS_Y=736 ; page2 tail, y224, outside all cache views
defc OVPUBS=$c25c
defc PATCHMARK=$c25e
IFDEF ASCII8
defc MAP_DATA=$c300
defc BITMAP_DATA=$c380
ELSE
defc MAP_DATA=tilemap
defc BITMAP_DATA=bitmap_art
ENDIF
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
    ld bc,767
    ld (hl),0
    ldir
IFDEF ASCII8
    ; Fixed code in 8KiB bank0. Map all four windows explicitly.
    xor a
    ld ($6000),a
    ld a,1
    ld ($6800),a
    ld a,2
    ld ($7000),a
    ld a,4
    ld ($7800),a
    ld hl,$a000
    ld de,MAP_DATA
    ld bc,384
    ldir
bank_load_marker:
    nop
    ld a,3
    ld ($7800),a
ENDIF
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
    ld c,$98
upload_world:
    ld a,(hl)
    inc hl
    or a
    jr z,upload_world_done
    ld b,a
    ld a,(hl)
    inc hl
upload_run:
    out (c),a
    djnz upload_run
    jr upload_world
upload_world_done:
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
    ; Two 16x16 bitmap tiles, immutable page-2 tail, 16 bytes/row.
    ld hl,BITMAP_DATA
    ld de,$3000
    ld b,16
upload_bitmap:
    push bc
    ld a,5
    out ($99),a
    ld a,$8e
    out ($99),a
    ld a,e
    out ($99),a
    ld a,d
    or $40
    out ($99),a
    ld bc,$1098
    otir
    ld a,e
    add a,128
    ld e,a
    jr nc,bitmap_next
    inc d
bitmap_next:
    pop bc
    djnz upload_bitmap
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
    call snapshot_live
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
    cp 4
    jp z,wait_pre
    cp 3
    jp z,wait_late
    or a
    jp nz,pump
    di
    ld a,(LINEREADY)
    or a
    jp nz,overlay_begin
    ; Only start one streaming band per VBlank, before the raster slot.
    ld hl,(VB)
    ld de,(LASTSLICE)
    or a
    sbc hl,de
    jp z,sleep
    ; Select next directional coarse page atomically, away from front.
    call select_target
    ; Victim invalidation is now final for this tick. Prepare overlay
    ; while the raster is still in the top region, before streamer CE.
    ld a,(OVPENDING)
    or a
    jr z,stream_plan_ready
    ld a,(PLANREADY)
    or a
IFDEF BAD_COST
    jr nz,bad_plan_ready
    ld hl,(VB)
    ld de,158
    or a
    sbc hl,de
    jp z,sleep
bad_plan_ready:
    ld a,(PLANREADY)
    or a
ENDIF
    call z,prepare_overlay_plan
    ld a,(COST_BAD)
    or a
    jr z,stream_plan_ready
    ; no bitmap mutation and no stream submitted yet
cost_abort_entry:
    xor a
    ld (OVPENDING),a
    ld (EARLYARM),a
    ld (LINEREADY),a
    ld (COST_BAD),a
    ld a,SPLITLINE
    out ($99),a
    ld a,$93
    out ($99),a
    ld hl,(OVREJECTS)
    inc hl
    ld (OVREJECTS),hl
    ld hl,(COST_REJECTS)
    inc hl
    ld (COST_REJECTS),hl
cost_reject_marker:
    nop
    ; A late-plan rejection already reserved LASTSLICE this tick.
    ; Never admit a normal streaming band after the raster deadline.
    ld hl,(VB)
    ld de,(LASTSLICE)
    or a
    sbc hl,de
    jp z,sleep
 stream_plan_ready:
    ld a,(BUILD)
    or a
    jp z,sleep
    ld hl,(VB)
    ld (LASTSLICE),hl
    ld a,1
    ld (BUSY),a
    xor a
    ld (PART),a
    ld (PATCHCOUNT),a
    ld a,212
    ld hl,LINE
    sub (hl)
    ld b,BANDLINES
IFNDEF NO_BITMAP
    ld hl,OVPENDING
    bit 0,(hl)
    jr nz,small_band
    ld hl,PRESLICE
    bit 0,(hl)
    jr nz,pre_band
    ld hl,LOAD
    bit 0,(hl)
    jr z,cap_band
    ld b,12
    jr cap_band
pre_band:
    ld a,(POSTBAND)
    ld b,a
    jr cap_band
small_band:
    ld b,3
    ld a,(OVSLOT)
    cp PRESLOT
    jr nz,cap_band
    ld b,8
    ld a,(COSTMODE)
    cp 3
    jr z,cap_band
    ld b,7
    ld a,(PRESPLIT)
    or a
    jr nz,small_pre_geometric
    ld b,5
    ld a,(COSTMODE)
    cp 1
    jr z,small_dual_draw
    cp 4
    jr nz,cap_band
small_dual_draw:
    ld b,9
    jr cap_band
small_pre_geometric:
    ld a,(PRECOUNT)
    cp 3
    jr c,cap_band
    ld b,9
    ld a,(OVCUT)
    or a
    jr nz,cap_band
    ld b,12
cap_band:
    ld a,212
    ld hl,LINE
    sub (hl)
ENDIF
    cp b
    jr c,short_band
    ld a,b
short_band:
    ld (HEIGHT_N),a
    ; Cache source receipt is stable for the whole band. Calculate the
    ; repair union now instead of inserting CPU work between VDP commands.
    call prepare_patches
IFDEF NTSC
    ; A late early-cut or a post-provisional band must budget the repair
    ; commands, not just the row count.
    ld a,(PRESPLIT)
    or a
    jr nz,cap_heavy_post
    ld a,(OVSLOT)
    cp PRESLOT
    jr nz,cap_heavy_post
    ld a,(PATCHCOUNT)
    cp 2
    jr c,cap_heavy_post
    ld b,a
    ld a,(PRESLICE)
    or a
    jr z,cap_provisional_stage
    ld a,b
    cp 3
    ld a,7
    jr nc,cap_provisional_height
    ld a,9
    jr cap_provisional_height
cap_provisional_stage:
    ld a,b
    cp 3
    jr c,cap_heavy_post
    ld a,(COSTMODE)
    cp 1
    jr z,dual_stage_cap
    cp 4
    ld a,3
    jr nz,cap_provisional_height
dual_stage_cap:
    ld a,6
cap_provisional_height:
    ld hl,HEIGHT_N
    cp (hl)
    jr nc,cap_heavy_post
    ld (hl),a
    call prepare_patches
cap_heavy_post:
ENDIF
    ld a,(PRESLICE)
    or a
    jr z,cap_standard_band
    ld a,(PRECOUNT)
    cp 3
    jr c,cap_standard_band
    ld a,(PATCHCOUNT)
    cp 2
    jr c,cap_standard_band
    ld a,1
    ld (HEIGHT_N),a
    call prepare_patches
cap_standard_band:
    ; With five or six bitmap commands and two or more repairs, a three-line
    ; neighbor band can consume the remaining NTSC raster margin.
    ld a,(OVPENDING)
    or a
    jr z,cap_standard_height
    ld a,(OVSLOT)
    cp PRESLOT
    jr z,cap_standard_height
    ld a,(OVCOUNT)
    cp 5
    jr c,cap_standard_height
    ld a,(PATCHCOUNT)
    cp 2
    jr c,cap_standard_height
    ld a,1
    ld (HEIGHT_N),a
    call prepare_patches
cap_standard_height:
    ; The shorter SAT publication buys one extra row on ordinary loaded
    ; bands. Avoid extending the repair-heavy or deep pre-stage budget.
    ld a,(OVPENDING)
    or a
    jr nz,cap_standard_repair
    ld a,(PRESLICE)
    or a
    jr nz,cap_standard_repair
    ld a,(HEIGHT_N)
    cp 12
    jr c,cap_standard_repair
    ld a,(PATCHCOUNT)
    cp 2
    jr c,cap_standard_repair
    ld a,11
    ld (HEIGHT_N),a
    call prepare_patches
cap_standard_repair:
    ld a,(HEIGHT_N)
    cp 10
    jr c,band_budget
    ld a,(PATCHCOUNT)
    cp 3
    jr c,band_budget
    ld a,9
    ld (HEIGHT_N),a
    call prepare_patches
band_budget:
    ld a,(OVPENDING)
    or a
    jr z,band_cost_mode
    ld a,(OVSLOT)
    cp PRESLOT
    jr nz,band_cost_mode
    ld a,(PRECOUNT)
    cp 3
    jr c,band_cost_mode
    ld a,(OVCUT)
    or a
    jr z,band_cost_mode
    ld a,(PATCHCOUNT)
    cp 3
    jr c,band_cost_mode
    ld a,(HEIGHT_N)
    cp 6
    jr c,band_cost_mode
    ld a,5
    ld (HEIGHT_N),a
    call prepare_patches
band_cost_mode:
    ld a,(COSTMODE)
    cp 1
    jr z,band_cost_check
    cp 3
    jr z,band_cost_check
    cp 4
    jr nz,band_reset
band_cost_check:
    call cost_stream_band
    jp c,sleep
band_reset:
    ld a,1
    ld (STREAM_N),a
band_marker:
    nop
    ei
    call launch
    ; A long 240px band is now executing in the VDP. Build immutable
    ; deferred descriptors in RAM while CE is active, not at pre-scan.
    ld a,(HEIGHT_N)
    cp 5
    jp c,main
    ; Prepare strip and repair descriptors while the wide copy is active.
    call stream_prebuild
    ld a,(OVPENDING)
    or a
    jp z,main
    ld a,(PLANREADY)
    or a
    jp z,main
    ld a,(OVSLOT)
    cp PRESLOT
    jp nz,main
    ld a,(OVCOUNT)
    cp 4
    jp c,main
prebuild_async:
    ld a,(PREBUILT_N)
    ld hl,OVCOUNT
    cp (hl)
    jp nc,main
    call ce_read
    jp nc,main
    call prebuild_one
    jr prebuild_async
stream_prebuild:
    ld a,(PATCHCOUNT)
    add a,2
    ld hl,STREAM_N
    cp (hl)
    ret z
    call ce_read
    ret nc
    ld a,(STREAM_N)
    call build_stream_desc
    ld a,(STREAM_N)
    call stream_address
    ex de,hl
    ld hl,CMD
    ld bc,15
    ldir
    ld hl,STREAM_N
    inc (hl)
stream_prep_marker:
    nop
    jr stream_prebuild
sleep:
    ei
    halt
    jp main
wait_pre:
    di
    ld a,(LINEREADY)
    or a
    jr nz,pre_start_ready
    ld a,(OVCUT)
    or a
    jp nz,sleep
    ld a,(OVCOUNT)
    cp 4
    jp c,sleep
    ld hl,PREBUILT_N
    cp (hl)
    jp z,sleep
    ; One descriptor per pass, interruptible. The next wait_pre checks
    ; LINEREADY first, so an incomplete prefix falls back to live build.
    ei
    call prebuild_one
    jp main
prebuild_one:
    ld a,(PREBUILT_N)
    call build_overlay_desc
    ld a,(PREBUILT_N)
    call prebuilt_address
    ex de,hl
    ld hl,CMD
    ld bc,15
    ldir
    ld hl,PREBUILT_N
    inc (hl)
prebuild_marker:
    nop
    ret
pre_start_ready:
    xor a
    ld (LINEREADY),a
    ld a,2
    ld (OVPHASE),a
    ld (BUSY),a
    ld hl,(PRESTARTS)
    inc hl
    ld (PRESTARTS),hl
pre_begin_marker:
    nop
    ei
    call launch_overlay
    jp main
wait_late:
    di
    ld a,(LINEREADY)
    or a
    jp z,sleep
    xor a
    ld (LINEREADY),a
    ld a,1
    ld (OVPHASE),a
    ld a,2
    ld (BUSY),a
    ld hl,(OVRESUMES)
    inc hl
    ld (OVRESUMES),hl
ov_resume_marker:
    nop
    ei
    call launch_overlay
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
    ld a,(BUSY)
    cp 2
    jp z,overlay_next
    ld a,(PART)
    or a
    jr z,stream_next
    cp 1
    jr nz,patch_complete
    ld a,(PATCHCOUNT)
    or a
    jr z,band_done
    jr stream_next
patch_complete:
    ld hl,(PATCHES)
    inc hl
    ld (PATCHES),hl
    ld a,(PART)
    dec a
    ld hl,PATCHCOUNT
    cp (hl)
    jr nc,band_done
stream_next:
    ld hl,PART
    inc (hl)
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
IFNDEF NO_BITMAP
    ld a,(OVPENDING)
    or a
    jr z,victim_not_reserved
    ld a,(OVPAGE)
    cp c
    jr z,victim_next
victim_not_reserved:
ENDIF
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
    ld hl,DIRTY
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
    ld hl,MAP_DATA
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
    jr z,stream_live
    ld hl,STREAM_N
    cp (hl)
    jr nc,stream_live
    ld hl,(STREAM_HITS)
    inc hl
    ld (STREAM_HITS),hl
    ld a,(PART)
    call stream_address
    jp launch_cmd_hl
stream_live:
    call build_stream_desc
    jp launch_cmd
stream_address:
    add a,a
    add a,a
    add a,a
    add a,a
    ld l,a
    ld h,STREAM_BUF/256
    ret
build_stream_desc:
    or a
    jr z,overlap_part
    cp 1
    jp nz,launch_patch
    jr new_strip
overlap_part:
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
    jr build_stream_common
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
    jr build_stream_common
cmd_common:
    call build_stream_common
    jp launch_cmd
build_stream_common:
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
    ret
launch_cmd:
    ld hl,CMD
launch_cmd_hl:
    di
    ld a,1
    ld (ACTIVE),a
    ld a,32
    out ($99),a
    ld a,$91
    out ($99),a
    ld bc,$0f9b
    otir
    ld hl,(SUBMITS)
    inc hl
    ld (SUBMITS),hl
submit_marker:
    nop
    ei
    ret
 ; Each 16px actor footprint touches one or two atlas strips.
 ; Union shifted surviving indices, deduplicating up to four entries.
prepare_patches:
    xor a
    ld (PATCHCOUNT),a
IFDEF BAD_PATCH
    ret
ENDIF
    ld a,(SRC_PAGE)
    ld c,a
    ld b,0
    ld hl,DIRTY
    add hl,bc
    ld a,(hl)
    or a
    ret z
    push bc
    ld hl,DIRTY_Y0
    add hl,bc
    ld a,(hl)
    ld hl,DIRTYX
    add hl,bc
    ld e,(hl)
    call patch_actor
    pop bc
    ld hl,DIRTY_Y1
    add hl,bc
    ld a,(hl)
    ld hl,DIRTY_X1
    add hl,bc
    ld e,(hl)
    jp patch_actor
; A=actor Y, E=X. Intersection of half-open intervals.
patch_actor:
    ld c,a
    add a,16
    ld hl,LINE
    cp (hl)
    ret c
    ret z
    ld a,(HEIGHT_N)
    add a,(hl)
    cp c
    ret c
    ret z
    ld a,e
    and 15
    push af
    ld a,e
    srl a
    srl a
    srl a
    srl a
    push af
    call patch_shift
    pop bc ; B = first unshifted tile
    pop af
    ret z
    ld a,b
    inc a
patch_shift:
    ld b,a
    ld a,(BUILDDIR)
    bit 7,a
    ld a,b
    jr nz,patch_left
    dec a
    jr patch_range
patch_left:
    inc a
patch_range:
    cp 16
    ret nc
    ld b,a
    ld a,(PATCHCOUNT)
    ld c,a
    ld hl,PATCH0
    or a
    jr z,patch_add
patch_search:
    ld a,b
    cp (hl)
    ret z
    inc hl
    dec c
    jr nz,patch_search
patch_add:
    ld (hl),b
    ld hl,PATCHCOUNT
    inc (hl)
    ret
launch_patch:
    sub 2
    ld e,a
    ld d,0
    ld hl,PATCH0
    add hl,de
    ld a,(hl)
    ld (PATCHMARK),a
    ld hl,TARGET
    call strip_descriptor
    ld a,3
    jp build_stream_common
; A destination strip, HL coarse tag address. Fill SX,DX,NX using map.
strip_descriptor:
    ld c,a
    add a,(hl)
    and 127
    ld e,a
    ld d,0
    ld hl,MAP_DATA
    add hl,de
    ld a,(hl)
    add a,a
    add a,a
    add a,a
    add a,a
    ld l,a
    ld h,0
    ld (CMD),hl
    ld a,c
    add a,a
    add a,a
    add a,a
    add a,a
    ld l,a
    ld (CMD+4),hl
    ld hl,16
    ld (CMD+8),hl
    ret

; Main sees LINEREADY only from line IRQ if stream transaction was idle.
; Front mutation starts only after the appropriate admitted raster slot.
overlay_begin:
    ld hl,(VB)
    ld de,(OVTICK)
    or a
    sbc hl,de
    jr z,overlay_current
    xor a
    ld (LINEREADY),a
    ld (OVPENDING),a
    ld hl,(OVDROPS)
    inc hl
    ld (OVDROPS),hl
    ei
    jp main
 overlay_current:
    xor a
    ld (LINEREADY),a
    ld (OVIDX),a
    ld a,2
    ld (BUSY),a
    ld hl,(VB)
    ld (LASTSLICE),hl
    ld a,(PLANREADY)
    or a
    jp nz,overlay_launch
    ld a,(COSTMODE)
    or a
    jr z,overlay_legacy_plan
    ; A late cost-mode plan has no guaranteed build horizon left.
    ; BUSY was reserved but CE has not been submitted: reject safely.
    xor a
    ld (BUSY),a
    jp cost_abort_entry
overlay_legacy_plan:
    call prepare_overlay_plan
    jp overlay_launch
prepare_overlay_plan:
    ld a,(OVPAGE)
    ld c,a
    ld b,0
    ld hl,DIRTY
    add hl,bc
    ld a,(hl)
    ld (OVOLDVALID),a
    ld hl,DIRTYX
    add hl,bc
    ld a,(hl)
    ld (OVOLDX),a
    ld hl,DIRTY_Y0
    add hl,bc
    ld a,(hl)
    ld (OVOLDY0),a
    ld hl,DIRTY_X1
    add hl,bc
    ld a,(hl)
    ld (OVOLDX1),a
    ld hl,DIRTY_Y1
    add hl,bc
    ld a,(hl)
    ld (OVOLDY1),a
    ; The stage owns an immutable phase mask by logical operation.
    ; Restore both old footprints before either overlapping new draw.
    xor a
    ld (OVCOUNT),a
    ld (PREBUILT_N),a
    ld (OVPHASE),a
    ld (OVLATEOLD),a
    ld a,(GEOMENABLE)
    and 1
    jr z,plan_early_r1
    ld a,(PHASEMASK)
    bit 0,a
    jr nz,plan_early_r1
    xor a
    call append_restore
plan_early_r1:
    ld a,(GEOMENABLE)
    bit 1,a
    jr z,plan_early_d0
    ld a,(PHASEMASK)
    bit 1,a
    jr nz,plan_early_d0
    ld a,1
    call append_restore
plan_early_d0:
    ld a,(GEOMENABLE)
    bit 2,a
    jr z,plan_early_d1
    ld a,(PHASEMASK)
    bit 2,a
    jr nz,plan_early_d1
    ld a,2
    call append_op
plan_early_d1:
    ld a,(GEOMENABLE)
    bit 3,a
    jr z,plan_cut
    ld a,(PHASEMASK)
    bit 3,a
    jr nz,plan_cut
    ld a,3
    call append_op
plan_cut:
    ld a,(OVCOUNT)
    ld (OVCUT),a
    ld a,(PHASEMASK)
    bit 0,a
    jr z,plan_late_r1
    xor a
    call append_restore
plan_late_r1:
    ld a,(PHASEMASK)
    bit 1,a
    jr z,plan_late_d0
    ld a,1
    call append_restore
plan_late_d0:
    ld a,(PHASEMASK)
    bit 2,a
    jr z,plan_late_d1
    ld a,2
    call append_op
plan_late_d1:
    ld a,(PHASEMASK)
    bit 3,a
    jr z,plan_end
    ld a,3
    call append_op
plan_end:
    ld a,(COSTMODE)
    or a
    call nz,plan_physical_cost
    ld a,(COSTMODE)
    cp 1
    ld a,7
    jr z,plan_post_store
    ld a,(COSTMODE)
    cp 4
    ld a,7
    jr z,plan_post_store
    ld a,(COSTMODE)
    cp 3
    ld a,8
    jr z,plan_post_store
    ld a,(OVSLOT)
    cp PRESLOT
    jr nz,plan_ready_final
    ld a,(OVCUT)
    ld b,a
    ld a,(OVCOUNT)
    sub b
    ld b,a
    ld a,(PRECOUNT)
    cp 3
    jr c,plan_pre_normal
    ld a,b
    cp 5
    ld a,3
    jr c,plan_post_store
    ld a,2
    jr plan_post_store
plan_pre_normal:
    ld a,(PRESPLIT)
    or a
    ld a,10
    jr z,plan_post_store
    ld a,b
    cp 3
    ld a,7
    jr c,plan_post_store
    ld a,6
plan_post_store:
    ld (POSTBAND),a
plan_ready_final:
    ld a,1
    ld (PLANREADY),a
plan_marker:
    nop
    ret
 ; Budget stream work by row cost plus physical repair overhead, reserving
; the forecast restoration work before VBlank or pre-draw work after it.
; Conservative nominal lines: row*(14+repairs)+6*(2+repairs).
cost_stream_band:
    ld a,(OVPENDING)
    or a
    jr nz,cost_stream_early
    ld a,(PRESLICE)
    or a
    ret z
    ld a,(COSTMODE)
    cp 3
    jr z,cost_stream_post_gap
    cp 4
    ld a,210
    jr nz,cost_stream_post_limit
    ld a,(PATCHCOUNT)
    cp 3
    ld a,210
    jr c,cost_stream_post_limit
    ld a,200 ; seam overlap + many repairs needs a larger tail reserve
    jr cost_stream_post_limit
cost_stream_post_gap:
    ld a,202
cost_stream_post_limit:
    ld hl,COST_PRE
    sub (hl)
    jr c,cost_stream_skip
    jr cost_stream_limit
cost_stream_early:
    ld a,192 ; reserve 16 lines before 208
    ld hl,COST_EARLY
    sub (hl)
    jr c,cost_stream_skip
cost_stream_limit:
    ld (COST_LIMIT),a
    ld a,(PATCHCOUNT)
    add a,14 ; prior 13: allowance per row
    ld c,a
    ld a,(PATCHCOUNT)
    add a,2
    ld b,a
    xor a
cost_stream_base:
    add a,6
    djnz cost_stream_base
    ld d,a
    ld a,(HEIGHT_N)
    ld b,a
    ld a,d
cost_stream_total:
    add a,c
    djnz cost_stream_total
    ld b,a
    ld a,(COST_LIMIT)
    cp b
    jr nc,cost_stream_final
    ld hl,HEIGHT_N
    ld a,b
cost_stream_reduce:
    dec (hl)
    jr z,cost_stream_skip
    sub c
    ld b,a
    ld a,(COST_LIMIT)
    cp b
    ld a,b
    jr c,cost_stream_reduce
    ld (COST_USED),a
    ; A shorter band cannot add repair tiles. Recompute ONCE, saving
    ; the conservative initial repair union for the upper cost bound.
    call prepare_patches
    or a
    ret
cost_stream_final:
    ld a,b
    ld (COST_USED),a
    or a
    ret
cost_stream_skip:
    ; LASTSLICE already owns the tick. No command was submitted.
    ; Sleep until raster or VBlank IRQ; do not loop or start zero rows.
    xor a
    ld (BUSY),a
    scf
    ret
; Empirical NTSC service budget, in ~63.6us raster lines.
; HMMM: width+8 (includes setup/pump); LMMM TIMP 16x16: 48.
; Sum actual physical list, not logical rectangles. Admission happens
; before any VRAM write or streamer command on the staged generation.
plan_physical_cost:
    ld hl,OVOPS
    ld b,0
cost_loop:
    ld a,(OVCOUNT)
    cp b
    jr z,cost_check
    ld a,(hl)
    push hl
    push bc
    ld c,a
    cp 2
    jr c,cost_restore
    cp 4
    ld a,48
    jr c,cost_accumulate
cost_restore:
    ld a,c
    and 1
    ld a,(OVOLDX)
    jr z,cost_x
    ld a,(OVOLDX1)
cost_x:
    ld e,a
    ld a,c
    cp 6
    jr nc,cost_neighbor
    cp 4
    jr nc,cost_second
    ld a,e
    and 14
    ld e,a
    ld a,16
    sub e
    jr cost_width
cost_second:
    ld a,e
    and 15
    inc a
    and 254
    jr cost_width
cost_neighbor:
    ld a,e
    and 1
    add a,a
    add a,16
cost_width:
    add a,8
cost_accumulate:
    pop bc
    pop hl
    ld e,a
    ld a,(OVCUT)
    cp b
    ld a,(COST_PRE)
    jr z,cost_pre_add
    jr c,cost_pre_add
    ld a,(COST_EARLY)
    add a,e
    ld (COST_EARLY),a
    jr cost_next
cost_pre_add:
    add a,e
    ld (COST_PRE),a
cost_next:
    inc hl
    inc b
    jr cost_loop
cost_check:
IFDEF BAD_COST
    ld hl,(OVTICK)
    ld de,150
    or a
    sbc hl,de
    jr nz,cost_normal_check
    ld a,(COST_PRE)
    cp 81
    jr nc,cost_invalid
cost_normal_check:
ENDIF
    ld a,(COST_EARLY)
    ld hl,EARLYLINE
    add a,(hl)
    jr c,cost_invalid
    cp 209
    jr nc,cost_invalid
    ld a,(COST_PRE)
    ld hl,PREDEAD
    cp (hl)
    jr c,cost_valid
    jr z,cost_valid
cost_invalid:
    ld a,1
    ld (COST_BAD),a
cost_valid:
    ret
 overlay_launch:
    ld hl,(OVSTARTS)
    inc hl
    ld (OVSTARTS),hl
ov_begin_marker:
    nop
    ei
    ld a,(OVCOUNT)
    or a
    jp z,overlay_done
    ld a,(OVCUT)
    or a
    jp z,overlay_wait
    call launch_overlay
    jp main
; Append restoring the first and (if crossed) second strip.
append_restore:
    ld (RACTOR),a
    or a
    ld a,(OVOLDX)
    jr z,restore_x_ready
    ld a,(OVOLDX1)
restore_x_ready:
    ld b,a
    and 15
    jr z,restore_one_atlas
    ; Prefer one contiguous HMMM from a valid neighboring cache page,
    ; but only if both dirty receipts are disjoint from the source region.
    ld a,b
    cp 16
    jp c,restore_two_atlas
    cp 224
    jp nc,restore_two_atlas
    ; Avoid the neighbor search overhead for coincident old footprints:
    ; the atlas path is bounded and does not depend on other cache pages.
    ld a,(OVOLDY0)
    ld hl,OVOLDY1
    cp (hl)
    jr nz,restore_search
    ld a,(OVOLDX)
    ld hl,OVOLDX1
    sub (hl)
    jr nc,restore_distance
    neg
 restore_distance:
    cp 16
    jp c,restore_two_atlas
 restore_search:
    ld a,b
    and $fe
    ld (RX),a
    ld a,b
    and 1
    add a,a
    add a,16
    ld (RW),a
    ld a,(RACTOR)
    or a
    ld a,(OVOLDY0)
    jr z,restore_y_ready
    ld a,(OVOLDY1)
restore_y_ready:
    ld (RY),a
    add a,15
    ld (RYEND),a
    call find_restore_neighbor
    jr nc,restore_two_atlas
    ld a,(RACTOR)
    ld e,a
    ld d,0
    ld hl,RSOURCE
    add hl,de
    ld a,(RP)
    ld (hl),a
    ld hl,RPOS
    add hl,de
    ld a,(RSX)
    ld (hl),a
    ld a,(RACTOR)
    add a,6
    jp append_op
restore_two_atlas:
    ld a,(RACTOR)
    call append_op
    ld a,(RACTOR)
    add a,4
    jp append_op
restore_one_atlas:
    ld a,(RACTOR)
    jp append_op

; CF=1 and RP/RSX set on success. No cache flags mutated.
find_restore_neighbor:
    xor a
    ld (RP),a
neighbor_loop:
    ld a,(RP)
    ld c,a
    ld b,0
    ld hl,VALID
    add hl,bc
    ld a,(hl)
    or a
    jr z,neighbor_next
    ld hl,TAGS
    add hl,bc
    ld a,(OVCOARSE)
    ld d,a
    ld a,(hl)
    sub d
    and 127
    cp 1
    jr z,neighbor_right
    cp 127
    jr nz,neighbor_next
    ld a,(RX)
    cp 224
    jr nc,neighbor_next
    add a,16
    jr neighbor_x
neighbor_right:
    ld a,(RX)
    sub 16
    jr c,neighbor_next
neighbor_x:
    ld (RSX),a
    ld hl,RW
    add a,(hl)
    dec a
    ld (RXEND),a
    ld hl,DIRTY
    add hl,bc
    ld a,(hl)
    or a
    jr z,neighbor_found
    ld hl,DIRTYX
    add hl,bc
    ld d,(hl)
    ld hl,DIRTY_Y0
    add hl,bc
    ld e,(hl)
    call rect_overlap
    jr c,neighbor_next
    ld hl,DIRTY_X1
    add hl,bc
    ld d,(hl)
    ld hl,DIRTY_Y1
    add hl,bc
    ld e,(hl)
    call rect_overlap
    jr nc,neighbor_found
neighbor_next:
    ld hl,RP
    inc (hl)
    ld a,(hl)
    cp 3
    jr c,neighbor_loop
    or a
    ret
neighbor_found:
    scf
    ret
; D/E = other actual x/y, inclusive bounds. Carry set on overlap.
rect_overlap:
    ld a,(RXEND)
    cp d
    jr c,rect_clear
    ld a,d
    add a,15
    ld hl,RSX
    cp (hl)
    jr c,rect_clear
    ld a,(RYEND)
    cp e
    jr c,rect_clear
    ld a,e
    add a,15
    ld hl,RY
    cp (hl)
    jr c,rect_clear
    scf
    ret
rect_clear:
    or a
    ret
; Append op A to 6-byte plan.
append_op:
    ld b,a
    ld a,(OVCOUNT)
    ld e,a
    ld d,0
    ld hl,OVOPS
    add hl,de
    ld (hl),b
    inc a
    ld (OVCOUNT),a
    ret
overlay_next:
    ld hl,OVIDX
    inc (hl)
    ld a,(OVCOUNT)
    cp (hl)
    jp z,overlay_done
    ld a,(OVPHASE)
    or a
    jr nz,overlay_continue
    ld a,(OVCUT)
    cp (hl)
    jp z,overlay_wait
overlay_continue:
    call launch_overlay
    jp main
overlay_wait:
    di
    ld a,(OVSLOT)
    cp PRESLOT
    ld a,3
    jr nz,wait_kind
    inc a
wait_kind:
    ld (BUSY),a
    ei
    jp main
overlay_done:
    di
    ld a,(OVPAGE)
    ld c,a
    ld b,0
    ld hl,DIRTY
    add hl,bc
    ld a,(OVLOAD)
    ld (hl),a
    ld hl,DIRTYX
    add hl,bc
    ld a,(OVX)
    ld (hl),a
    ld hl,DIRTY_Y0
    add hl,bc
    ld a,(OVY0)
    ld (hl),a
    ld hl,DIRTY_X1
    add hl,bc
    ld a,(OVX1)
    ld (hl),a
    ld hl,DIRTY_Y1
    add hl,bc
    ld a,(OVY1)
    ld (hl),a
    xor a
    ld (OVPENDING),a
    ld (BUSY),a
    ld hl,(OVDONES)
    inc hl
    ld (OVDONES),hl
    ld a,(OVPHASE)
    cp 2
    jr z,pre_done
    ld a,1
    ld (OVREADY),a
    ld hl,(VB)
    ld (LASTSLICE),hl
    jr ov_done_marker
pre_done:
    ; Raster publication already happened. Commit physical receipt now,
    ; allow one bounded streaming band in the rest of this odd tick.
    xor a
    ld (OVREADY),a
    ld a,1
    ld (PRESLICE),a
ov_done_marker:
    nop
    ei
    jp main
launch_overlay:
    ld a,(OVIDX)
    ld hl,PREBUILT_N
    cp (hl)
    jr nc,ov_live_desc
    ; Prebuilt slot is immutable and source receipt is unchanged.
    ld e,a
    ld d,0
    ld hl,OVOPS
    add hl,de
    ld a,(hl)
    ld (OVOP),a
    ld hl,(PREBUILT_HITS)
    inc hl
    ld (PREBUILT_HITS),hl
    ld a,(OVIDX)
    call prebuilt_address
    jp launch_cmd_hl
ov_live_desc:
    ld a,(OVIDX)
    call build_overlay_desc
    jp launch_cmd
prebuilt_address:
    add a,a
    add a,a
    add a,a
    add a,a
    ld l,a
    ld h,PREBUILT_BUF/256
    ret
build_overlay_desc:
    ld e,a
    ld d,0
    ld hl,OVOPS
    add hl,de
    ld a,(hl)
    ld (OVOP),a
    cp 6
    jp nc,ov_neighbor_restore
    cp 4
    jr nc,ov_restore_op
    cp 2
    jp nc,ov_draw_after_restore
ov_restore_op:
    ; Restore byte-complete rectangle, rounding odd x down/up by one
    ; pixel. Two HMMM segments when footprint crosses atlas strips.
    and 1
    jr nz,ov_old1
    ld a,(OVOLDX)
    ld hl,OVOLDY0
    jr ov_restore
ov_old1:
    ld a,(OVOLDX1)
    ld hl,OVOLDY1
ov_restore:
    ld (OVRAWX),a
    ld a,(hl)
    ld (OVRAWY),a
    ld a,(OVRAWX)
    and $f0
    ld b,a
    ld a,(OVOP)
    cp 4
    ld a,b
    jr c,ov_restore_tile
    add a,16
ov_restore_tile:
    rrca
    rrca
    rrca
    rrca
    ld hl,OVCOARSE
    call strip_descriptor
    ld a,(OVOP)
    cp 4
    jr nc,ov_second_strip
    ld a,(OVRAWX)
    and $fe
    ld (CMD+4),a
    and 14
    ld b,a
    ld a,(CMD)
    add a,b
    ld (CMD),a
    ld a,16
    sub b
    jr ov_restore_width
ov_second_strip:
    ld a,(OVRAWX)
    and 15
    inc a
    and $fe
ov_restore_width:
    ld (CMD+8),a
    ld a,(OVRAWY)
    ld l,a
    ld h,3
    ld (CMD+2),hl
    ld a,$d0
    jp ov_common
ov_neighbor_restore:
    and 1
    ld c,a
    ld b,0
    ld hl,RPOS
    add hl,bc
    ld a,(hl)
    ld (CMD),a
    xor a
    ld (CMD+1),a
    ld hl,RSOURCE
    add hl,bc
    ld d,(hl)
    ld a,c
    or a
    jr nz,neighbor_old1
    ld a,(OVOLDX)
    ld hl,OVOLDY0
    jr neighbor_old_xy
neighbor_old1:
    ld a,(OVOLDX1)
    ld hl,OVOLDY1
neighbor_old_xy:
    ld b,a
    and $fe
    ld (CMD+4),a
    xor a
    ld (CMD+5),a
    ld a,b
    and 1
    add a,a
    add a,16
    ld (CMD+8),a
    xor a
    ld (CMD+9),a
    ld a,(hl)
    ld (OVRAWY),a
    ld (CMD+2),a
    ld a,d
    ld (CMD+3),a
    ld a,$d0
    jp ov_common
ov_draw_after_restore:
    sub 2
ov_draw:
    ; Source art slots x=0 and x=16, y=224 within page 2.
    or a
    jr nz,ov_draw1
    ld hl,0
    ld a,(OVX)
    ld de,OVY0
    jr ov_draw_position
ov_draw1:
    ld hl,16
    ld a,(OVX1)
    ld de,OVY1
ov_draw_position:
    ld (CMD),hl
    ld (OVRAWX),a
    ld a,(de)
    ld (OVRAWY),a
    ld hl,OVATLAS_Y
    ld (CMD+2),hl
    ld a,(OVRAWX)
    ld l,a
    ld h,0
    ld (CMD+4),hl
    ld hl,16
    ld (CMD+8),hl
    ld a,$98
ov_common:
    ld (CMD+14),a
    ld a,(OVPAGE)
    ld h,a
    ld a,(OVRAWY)
    ld l,a
    ld (CMD+6),hl
    ld hl,16
    ld (CMD+10),hl
    ld hl,0
    ld (CMD+12),hl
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
    ld hl,MAP_DATA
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
    jp nz,frame_irq
    bit 0,c
    jp z,irq_exit
    ld a,(PREARM)
    cp 2
    jp z,split_irq
    or a
    jr z,check_early_irq
pre_deadline_irq:
    xor a
    ld (PREARM),a
    ld hl,(PREDEADLINES)
    inc hl
    ld (PREDEADLINES),hl
pre_deadline_marker:
    nop
    ld a,SPLITLINE
    out ($99),a
    ld a,$93
    out ($99),a
    ; Do not allow partially composed lower pixels to be scanned.
    ld a,(OVPENDING)
    or a
    jp z,irq_exit
    ld a,1
    ld (OVFAULT),a
    ld a,$22
    out ($99),a
    ld a,$81
    out ($99),a
pre_fault_marker:
    nop
    jp irq_exit
check_early_irq:
    ld a,(EARLYARM)
    cp 2
    jp z,split_irq
    or a
    jr z,check_late_irq
    xor a
    ld (EARLYARM),a
    ld hl,(EARLYS)
    inc hl
    ld (EARLYS),hl
early_marker:
    nop
    ld a,SPLITLINE
    out ($99),a
    ld a,$93
    out ($99),a
    jp overlay_irq
check_late_irq:
    ld a,(LATEARM)
    or a
    jr z,split_irq
    xor a
    ld (LATEARM),a
    ld hl,(LATES)
    inc hl
    ld (LATES),hl
late_marker:
    nop
    ld a,(OVPENDING)
    or a
    jp z,irq_exit
    ld a,1
    ld (LINEREADY),a
    jp irq_exit
split_irq:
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
    ld a,(EARLYARM)
    cp 2
    jr nz,split_pre_check
    ld a,1
    ld (EARLYARM),a
    ld a,(EARLYLINE)
    cp SPLITLINE
    jp z,check_early_irq
    out ($99),a
    ld a,$93
    out ($99),a
    jp irq_exit
split_pre_check:
    ld a,(PREARM)
    cp 2
    jr nz,split_check_late
    ld a,1
    ld (PREARM),a
    ld a,(PREDEAD)
    cp SPLITLINE
    jp z,pre_deadline_irq
    out ($99),a
    ld a,$93
    out ($99),a
    jp irq_exit
split_check_late:
    ld a,(OVPENDING)
    or a
    jp z,irq_exit
    ld a,(OVSLOT)
    cp SLOT_LATE
    jp nz,irq_exit
IFNDEF BAD_LATE
    ld a,(LATELINE)
    cp SPLITLINE
    jr nz,late_future
    ; Split marker already ran; same IRQ also admits the late phase.
    ld a,1
    ld (LATEARM),a
    jp check_late_irq
late_future:
    out ($99),a
    ld a,$93
    out ($99),a
    ld a,1
    ld (LATEARM),a
ENDIF
    jp irq_exit
overlay_irq:
    ld a,(OVPENDING)
    or a
    jp z,irq_exit
    ld a,(BUSY)
    or a
    jr z,overlay_irq_admit
    cp 1
    jr nz,stage_drop
    ; A planned early half can wait for an in-flight streamer band.
    ld a,(PLANREADY)
    or a
    jr z,stage_drop
    ; A late start does not make a write occur ahead of the visible raster.
    ; Main gives LINEREADY priority immediately after its CE fence.
 overlay_irq_admit:
    ld hl,(VB)
    ld de,(OVTICK)
    or a
    sbc hl,de
    jr nz,stage_drop
    ld a,1
    ld (LINEREADY),a
    jp irq_exit
stage_drop:
    xor a
    ld (OVPENDING),a
    ld (LINEREADY),a
    ld hl,(OVDROPS)
    inc hl
    ld (OVDROPS),hl
stage_drop_marker:
    nop
    jp irq_exit
frame_irq:
    ; Restore split-line comparator before the next visible raster.
    ld a,SPLITLINE
    out ($99),a
    ld a,$93
    out ($99),a
    xor a
    ld (LATEARM),a
    ld (EARLYARM),a
    ld (PREARM),a
    ld (PRESLICE),a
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
    ; An unfinished front transaction at VBlank is a hard fault:
    ; blank display rather than expose partial pixels. Nominal budget must avoid it.
    ld a,(BUSY)
    cp 4
    jr z,pre_publish_check
    cp 2
    jr z,overlay_fault
    cp 3
    jr nz,check_busy
overlay_fault:
    ld a,1
    ld (OVFAULT),a
    ld a,$22
    out ($99),a
    ld a,$81
    out ($99),a
    jp hold_busy
pre_publish_check:
    ; Early phase must be complete, CE idle. Reserve next raster's lower
    ; pre-scan deadline before installing immutable R2/R18/SAT generation.
    ld a,(OVSLOT)
    cp PRESLOT
    jr nz,overlay_fault
    ld a,(ACTIVE)
    or a
    jr nz,overlay_fault
    ld hl,(OVTICK)
    inc hl
    ld de,(VB)
    or a
    sbc hl,de
    jr nz,overlay_fault
    ld a,1
    ld (LINEREADY),a
    ld a,(PREDEAD)
IFDEF BAD_PREDEADLINE
    ld a,48
    ld (PREDEAD),a
ENDIF
    cp SPLITLINE
    jr c,pre_before_split
    ld a,2
    ld (PREARM),a
    ld a,SPLITLINE
    jr pre_line_ready
pre_before_split:
    ld a,1
    ld (PREARM),a
    ld a,(PREDEAD)
pre_line_ready:
    out ($99),a
    ld a,$93
    out ($99),a
    jp publish_overlay
check_busy:
    or a
    jr z,check_ready
    ; A delayed pre-stage must never enter overlay_begin in another tick.
    ld a,(OVPENDING)
    or a
    jr z,hold_busy_safe
    xor a
    ld (OVPENDING),a
    ld (LINEREADY),a
    ld hl,(OVDROPS)
    inc hl
    ld (OVDROPS),hl
 hold_busy_safe:
    jp hold_busy
 check_ready:
    ld a,(OVREADY)
    or a
    jp nz,publish_overlay
    ; Candidate computed on every safe tick. Bitmap stage snapshots even ticks.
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
    ld (WANT),a
IFNDEF NO_BITMAP
    ; If bitmap enabled or existing dirty page needs cleanup, stage on even ticks.
    ld c,a
    ld b,0
    ld hl,DIRTY
    add hl,bc
    ld a,(LOAD)
    or (hl)
    jp nz,stage_overlay
ENDIF
    ; Candidate valid and clean. Sixteen consecutive safe opportunities restore 1:1.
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
    call snapshot_live
    jr publish_common
publish_overlay:
    xor a
    ld (OVREADY),a
    ld a,(OVPAGE)
    ld (WANT),a
    ld a,(OVCOARSE)
    ld (NEW_PAGE),a
    ld hl,(OVCAM)
    ld (CAND),hl
    ld hl,(OVTICK)
    ld (PUBLISHED_TICK),hl
    ld hl,(OVDES)
    ld (PUBLISHED_DESIRED),hl
    ld hl,(OVTARGET)
    ld (PUBLISHED_TARGET),hl
    ld a,(OVY)
    ld (PUBLISHED_Y),a
    ld a,(OVLOAD)
    ld (PUBLISHED_LOAD),a
    ld hl,(OVPUBS)
    inc hl
    ld (OVPUBS),hl
publish_common:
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
    ld a,(OVFAULT)
    or a
    jr z,render_sat
    ld a,$62
    out ($99),a
    ld a,$81
    out ($99),a
render_sat:
    call update_sat
    ld hl,(VB)
    ld (LASTPUB),hl
    ld hl,(PUBS)
    inc hl
    ld (PUBS),hl
pub_marker:
    nop
    jp irq_exit
stage_overlay:
    ; Admission on even ticks gives coherent 1:2 cadence, with one tick latency.
    ld a,1
    ld (MODE),a
    xor a
    ld (FAST),a
    ld a,(VB)
    and 1
    jp nz,hold_pace
    ld a,(WANT)
    ld (OVPAGE),a
    ld a,(FRONT)
    ld (OVFRONT),a
    ld a,(NEW_PAGE)
    ld (OVCOARSE),a
    ld hl,(CAND)
    ld (OVCAM),hl
    ld hl,(VB)
    ld (OVTICK),hl
    ld a,l
    and $7f
    ld b,a
    ld a,l
    rlca
    and 1
    add a,b
    add a,48
    ld (OVX),a
    ld a,l
    srl a
    and $7f
    add a,48
    ld (OVX1),a
    ld a,l
    srl a
    and 31
    ld (OVY0),a
    push hl
    srl h
    rr l
    ld a,l
    bit 7,a
    jr z,triangle_pos
    cpl
triangle_pos:
    ld b,a
    srl a
    add a,b
    add a,6
    ld (OVY1),a
    pop hl
    ; Both actor identities visit the entire vertical extent. When the
    ; triangle is deep, also exercise two independent deep footprints.
    ld a,l
    cp 216
    jr c,not_double_deep
    cp 240
    jr nc,not_double_deep
    ld a,h
    and 1
    jr nz,not_double_deep
    ld a,176
    ld (OVY0),a
not_double_deep:
    bit 1,h
    jr z,role_ready
    ld a,(OVY0)
    ld b,a
    ld a,(OVY1)
    ld (OVY0),a
    ld a,b
    ld (OVY1),a
role_ready:
    ; Dense middle and lower-mid intervals, in addition to the PERF-24 route.
    ld a,h
    and 1
    jp nz,mid_route_end
    ld a,l
    cp 80
    jp c,mid_route_end
    cp 100
    jr nc,mid_high_check
    and 7
    add a,54
    ld (OVY0),a
    add a,3
    ld (OVY1),a
    jr mid_route_end
mid_high_check:
    cp 112
    jr c,mid_route_end
    cp 144
    jr nc,mid_lower_check
    and 15
    srl a
    add a,74
    ld (OVY0),a
    add a,7
    ld (OVY1),a
    ld a,l
    cp 136
    jr c,mid_route_end
    and 7
    srl a
    add a,89
    ld (OVY0),a
    jr mid_route_end
mid_lower_check:
    cp 148
    jr c,mid_route_end
    cp 166
    jr nc,mid_lower_deep
    cp 164
    jr z,mid_cost_exit
    cp 152
    jr c,mid_cost_regular
    and 7
    srl a
    add a,104
    jr mid_cost_pair
mid_cost_regular:
    and 7
    srl a
    add a,116
    jr mid_cost_pair
mid_cost_exit:
    ld a,124
mid_cost_pair:
    ld (OVY0),a
    add a,4
    ld (OVY1),a
    jr mid_route_end
mid_lower_deep:
    cp 170
    jr c,mid_route_end
    cp 190
    jr nc,mid_lower_legacy
    ; Independently vary upper footprint across the fixed 104/112 cut.
    and 7
    srl a
    add a,94
    bit 1,h
    jr nz,mid_gap_reverse
    ld (OVY0),a
    jr mid_route_end
mid_gap_reverse:
    ld (OVY1),a
    jr mid_route_end
mid_lower_legacy:
    ld a,l
    cp 196
    jr c,mid_route_end
    cp 216
    jr nc,mid_route_end
    and 7
    add a,148
    ld (OVY0),a
mid_route_end:
IFDEF BAD_COST
    ld a,h
    or a
    jr nz,bad_gap_end
    ld a,l
    cp 162
    jr nz,bad_gap_cost
    ld a,102
    ld (OVY0),a
    ld a,106
    ld (OVY1),a
    jr bad_gap_end
bad_gap_cost:
    cp 174
    jr nz,bad_gap_end
    ld a,97
    ld (OVY0),a
    ld a,104
    ld (OVY1),a
bad_gap_end:
ENDIF
IFDEF EDGE_CASES
    ; Deliberate edge/overlap/slot regression sequence at absolute ticks.
    ld a,h
    or a
    jr nz,edge_end
    ld a,l
    cp 152
    jr c,edge_legacy
    cp 164
    jr nc,edge_legacy
    ; A real two-dimensional intersection in the no-gap dual-draw path.
    ld a,65
    ld (OVX),a
    ld a,72
    ld (OVX1),a
    jr edge_end
edge_legacy:
    ld a,l
    cp 64
    jr c,edge_end
    cp 97
    jr c,edge_union
    cp 100
    jr z,edge_a
    cp 102
    jr z,edge_b
    cp 104
    jr z,edge_c
    cp 106
    jr z,edge_d
    cp 108
    jr z,edge_e
    cp 110
    jr z,edge_f
    jr edge_end
edge_union:
    ; Hold both same-strip footprints while a neighbor is built.
    ld hl,$2041
    ld de,$204f
    jr edge_set
edge_a:
    ld hl,$0000
    ld de,$70f0
    jr edge_set
edge_b:
    ld hl,$20f0
    ld de,$20f0
    jr edge_set
edge_c:
    ld hl,$2091
    ld de,$309f
    jr edge_set
edge_d:
    ld hl,$2001
    ld de,$310f
    jr edge_set
edge_e:
    ld hl,$00ef
    ld de,$70ef
    jr edge_set
edge_f:
    ld hl,1
    ld de,15
edge_set:
    ld a,l
    ld (OVX),a
    ld a,h
    ld (OVY0),a
    ld a,e
    ld (OVX1),a
    ld a,d
    ld (OVY1),a
edge_end:
ENDIF
IFDEF BAD_BOUNDS
    ; Four independent invalid producer requests. Must never mutate pages.
    ld hl,(VB)
    ld a,h
    or a
    jr nz,bounds_end
    ld a,l
    cp 112
    jr nz,bounds_x
    ld a,197
    ld (OVY1),a
bounds_x:
    ld a,l
    cp 114
    jr nz,bounds_y
    ld a,241
    ld (OVX1),a
bounds_y:
    ld a,l
    cp 116
    jr nz,bounds_jump
    ld a,197
    ld (OVY0),a
bounds_jump:
    ld a,l
    cp 200
    jr nz,bounds_end
    ld a,198
    ld (OVY1),a
bounds_end:
ENDIF
    ; Contract: both pixel-positioned actors have bottom <=212.
    ; Violating producer input is rejected before
    ; any VRAM mutation or pending transaction, even if target is offscreen.
    ld a,(OVX)
    cp 241
    jp nc,stage_reject
    ld a,(OVX1)
    cp 241
    jp nc,stage_reject
    ld a,(OVY0)
    cp 197
    jp nc,stage_reject
    ld a,(OVY1)
    cp 197
    jp nc,stage_reject
    ld hl,(DESIRED)
    ld (OVDES),hl
    ld hl,(TARGET_X)
    ld (OVTARGET),hl
    ld a,(PLAYER_Y)
    ld (OVY),a
    ld a,(LOAD)
    ld (OVLOAD),a
    ; Collect enabled footprints. Offscreen writes have no raster bound.
    ld a,(OVPAGE)
    ld c,a
    ld b,0
    ld hl,DIRTY
    add hl,bc
    ld a,(hl)
    or a
    ld a,0
    jr z,geom_old_enabled
    ld a,3
geom_old_enabled:
    ld d,a
    ld a,(OVLOAD)
    or a
    ld a,d
    jr z,geom_new_enabled
    or 12
geom_new_enabled:
    ld (GEOMENABLE),a
    ld hl,DIRTY_Y0
    add hl,bc
    ld a,(hl)
    ld (GEOMY),a
    ld hl,DIRTY_Y1
    add hl,bc
    ld a,(hl)
    ld (GEOMY+1),a
    ld a,(OVY0)
    ld (GEOMY+2),a
    ld a,(OVY1)
    ld (GEOMY+3),a
    xor a
    ld (PHASEMASK),a
    ld (PRECOUNT),a
    ld (GEOMMAX),a
    ld (PRESPLIT),a
    ld (COSTMODE),a
    ld (COST_BAD),a
    ld (COST_EARLY),a
    ld (COST_PRE),a
    ld a,104
    ld (GEOMCUT),a
    ld a,128
    ld (LATELINE),a
    ld a,255
    ld (PREMIN),a
    ld a,96
    ld (PREDEAD),a
    ld a,6
    ld (POSTBAND),a
    ld a,48
    ld (EARLYLINE),a
    ld a,SLOT_EARLY
    ld (OVSLOT),a
    ld a,(OVPAGE)
    ld hl,FRONT
    cp (hl)
    jp nz,arm_early
    ; Find max top coordinate among enabled operands.
    ld a,(GEOMENABLE)
    ld c,a
    ld hl,GEOMY
    ld b,4
geom_max_loop:
    srl c
    jr nc,geom_max_next
    ld a,(GEOMMAX)
    cp (hl)
    jr nc,geom_max_next
    ld a,(hl)
    ld (GEOMMAX),a
geom_max_next:
    inc hl
    djnz geom_max_loop
    ld a,(GEOMMAX)
    cp 113
    jr nc,geom_select_pre
    cp 48
    jr c,geom_make_mask
    ld a,SLOT_LATE
    ld (OVSLOT),a
    jr geom_make_mask
geom_select_pre:
    ld a,PRESLOT
    ld (OVSLOT),a
    ld a,96
    ld (EARLYLINE),a
    ; A footprint straddling row 104 can instead be entirely above row
    ; 112 (up to y=92, early IRQ before the SAT split).
    ld a,(GEOMENABLE)
    ld c,a
    ld hl,GEOMY
    ld b,4
geom_cut_scan:
    srl c
    jr nc,geom_cut_next
    ld a,(hl)
    cp 89
    jr c,geom_cut_next
    cp 104
    jr nc,geom_cut_next
    ld a,112
    ld (GEOMCUT),a
geom_cut_next:
    inc hl
    djnz geom_cut_scan
    ld a,(GEOMCUT)
    ld (PRESPLIT),a
geom_make_mask:
    ld a,(GEOMENABLE)
    ld c,a
    ld hl,GEOMY
    ld b,4
    ld e,1
geom_mask_loop:
    srl c
    jr nc,geom_mask_next
    ld a,(OVSLOT)
    cp PRESLOT
    jr z,geom_pre_operand
    cp SLOT_LATE
    jr nz,geom_mask_next
    ld a,(hl)
    cp 48
    jr nc,geom_defer
    jr geom_mask_next
geom_pre_operand:
    ld a,(GEOMCUT)
    ld d,a
    ld a,(hl)
    cp d
    jr nc,geom_pre_lower
    ; Require entire upper footprint below chosen cut, and avoid line112.
    add a,16
    cp 109
    jp nc,geom_gap_fallback
    cp d
    jr c,geom_mask_next
    jr z,geom_mask_next
    jp geom_gap_fallback
geom_pre_lower:
    ld d,a
    ld a,(PREMIN)
    cp d
    jr c,geom_pre_count
    ld a,d
    ld (PREMIN),a
geom_pre_count:
    ld a,(PRECOUNT)
    inc a
    ld (PRECOUNT),a
geom_defer:
    ld a,(PHASEMASK)
    or e
    ld (PHASEMASK),a
geom_mask_next:
    inc hl
    sla e
    djnz geom_mask_loop
    ld a,(OVSLOT)
    cp PRESLOT
    jp z,geom_pre_budget
    cp SLOT_LATE
    jp nz,geom_early_bound
    ; If a draw intersects a deferred restore, it must also be deferred.
    ; Conservative vertical overlap is sufficient, independent of X.
    ld a,(GEOMENABLE)
    bit 2,a
    jp z,geom_early_bound
    ld a,(OVY0)
    ld e,4
    call geom_draw_dep
    ld a,(OVY1)
    ld e,8
    call geom_draw_dep
    ; Painter order: draw1 follows draw0 whenever their vertical ranges overlap.
    ld a,(PHASEMASK)
    bit 2,a
    jr z,geom_late_budget
    ld a,(OVY0)
    ld hl,OVY1
    call geom_overlap
    jr nc,geom_late_budget
    ld a,(PHASEMASK)
    or 8
    ld (PHASEMASK),a
geom_late_budget:
    ; Three or more logical late operands require an alternate policy.
    ld a,(PHASEMASK)
    call geom_count_bits
    cp 3
    jp c,geom_early_bound
    ; Dense low-middle group: all commands after the last footprint.
    ld a,(OVY1)
    cp 56
    jr nc,geom_mid_pre
    ld a,(GEOMMAX)
    cp 57
    jr nc,geom_mid_pre
    xor a
    ld (PHASEMASK),a
    ld a,SLOT_EARLY
    ld (OVSLOT),a
    jp geom_early_bound
geom_mid_pre:
    ; Preserve painter order across VBlank. Normally defer draw1;
    ; if only draw0 is low enough, it may follow draw1 when disjoint.
    ld a,(GEOMENABLE)
    cp 15
    jp nz,geom_gap_fallback
    ld a,(OVY1)
    cp 56
    jr nc,geom_mid_draw1
    ld a,(OVY0)
    cp 56
    jp c,geom_gap_fallback
    ld b,a
    ld a,(OVY1)
    add a,16
    dec a
    cp b
    jp nc,geom_gap_fallback
    ld a,b
    ld e,4
    jr geom_mid_chosen
geom_mid_draw1:
    ld e,8
geom_mid_chosen:
    ld (PREMIN),a
    sub 8
    ld (PREDEAD),a
    ld a,(GEOMY)
    cp 93
    jp nc,geom_gap_fallback
    ld a,(GEOMY+1)
    cp 93
    jp nc,geom_gap_fallback
    ld a,e
    cp 4
    ld a,(OVY1)
    jr z,geom_mid_bound
    ld a,(OVY0)
geom_mid_bound:
    cp 93
    jp nc,geom_gap_fallback
    ld a,PRESLOT
    ld (OVSLOT),a
    ld a,e
    ld (PHASEMASK),a
    ld a,1
    ld (PRECOUNT),a
    xor a
    ld (PRESPLIT),a
    jp geom_early_bound
geom_pre_budget:
    ld a,(PRECOUNT)
    cp 3
    jr nc,geom_heavy_pre
    ld a,(GEOMCUT)
    cp 112
    jp nz,geom_early_bound
    ld a,(PREMIN)
    sub 8
    cp SPLITLINE
    jr nz,pre_cut_deadline
    dec a
pre_cut_deadline:
    ld (PREDEAD),a
    jp geom_early_bound
geom_heavy_pre:
    ; Retain the proven deep path; use physical cost for lower groups.
    ld a,(PREMIN)
    cp 148
    jr nc,geom_heavy_deadline
    cp 112
    jp c,geom_gap_fallback
    ld a,(GEOMENABLE)
    cp 15
    jp nz,geom_gap_fallback
    ld a,(OVY0)
    cp 112
    jr c,geom_cost_clean
    ld a,(OVY1)
    cp 112
    jr c,geom_cost_clean
    ; Restore the old footprints after their scan, then defer BOTH new
    ; draws. Publication is exactly clean background, even if they overlap.
    ld hl,OVY0
    cp (hl)
    jr c,geom_both_min
    ld a,(hl)
geom_both_min:
    ld (PREMIN),a
    ld a,12
    ld (PHASEMASK),a
    ld a,2
    ld (PRECOUNT),a
    xor a
    ld (PRESPLIT),a
    ld a,1
    ld (COSTMODE),a
    ld a,7
    ld (POSTBAND),a
    ld a,(PREMIN)
    jr geom_cost_deadline
geom_cost_clean:
    ld a,2
    ld (COSTMODE),a
    ld a,(PREMIN)
geom_heavy_deadline:
    ld a,2
    ld (POSTBAND),a
    ld a,(PREMIN)
geom_cost_deadline:
    sub 8
geom_cost_deadline_normalize:
    ; A second comparator less than eight lines from line 112 risks
    ; missing the IRQ while the first handler is still running.
    cp 105
    jr c,geom_cost_deadline_set
    cp 112
    jr nc,geom_cost_after_split
    ld a,104
    jr geom_cost_deadline_set
geom_cost_after_split:
    cp 120
    jr nc,geom_cost_deadline_set
    ld a,112 ; same IRQ handles SAT split and completion fence
geom_cost_deadline_set:
    ld (PREDEAD),a
geom_early_bound:
    ; Every early operand must be completely scanned before its command.
    ld a,(GEOMENABLE)
    ld c,a
    ld a,(PHASEMASK)
    ld e,a
    ld hl,GEOMY
    ld b,4
geom_bound_loop:
    srl e
    jr c,geom_bound_skip
    bit 0,c
    jr z,geom_bound_skip
    ld a,(hl)
    add a,16
    ld d,a
    ld a,(EARLYLINE)
    cp d
    jr nc,geom_bound_skip
    ld a,d
    ld (EARLYLINE),a
geom_bound_skip:
    srl c
    inc hl
    djnz geom_bound_loop
    ld a,(OVSLOT)
    cp SLOT_LATE
    jr nz,geom_late_ready
    ld a,(GEOMMAX)
    cp 97
    jr nc,geom_late_ready
    ld a,SPLITLINE
    ld (LATELINE),a
geom_late_ready:
IFDEF BAD_LATE
    xor a
    ld (PHASEMASK),a
    ld a,SLOT_EARLY
    ld (OVSLOT),a
    ld a,48
    ld (EARLYLINE),a
ENDIF
    jp arm_early
; Geometry fallback: find a true horizontal separation, independent of
; the SAT comparator.  Every enabled 16-row footprint belongs entirely
; above or below the candidate. A nonempty two-way partition preserves
; painter and restore order because opposite-phase footprints are disjoint.
geom_gap_fallback:
    ; Dense seam pair is already a useful provisional policy. Avoid
    ; a full gap search when both tops lie in 104..111 and old tops
    ; fit the bounded restoration window. The physical gate still
    ; validates the actual command list before mutation.
    ld a,(GEOMENABLE)
    cp 15
    jr nz,geom_gap_search
    ld a,(OVY0)
    cp 104
    jr c,geom_gap_search
    cp 112
    jr nc,geom_gap_search
    ld a,(OVY1)
    cp 104
    jr c,geom_gap_search
    cp 112
    jr nc,geom_gap_search
    ld a,(GEOMY)
    cp 125
    jr nc,geom_gap_search
    ld a,(GEOMY+1)
    cp 125
    jp c,geom_overlap_fallback
geom_gap_search:
    xor a
    ld (GAP_INDEX),a
    ld (GAP_BEST),a
gap_candidate:
    ld a,(GAP_INDEX)
    ld b,a
    ld a,(GEOMENABLE)
    inc b
gap_enable_shift:
    rrca
    djnz gap_enable_shift
    jp nc,gap_next
    ld a,(GAP_INDEX)
    ld e,a
    ld d,0
    ld hl,GEOMY
    add hl,de
    ld a,(hl)
    cp 56
    jp c,gap_next
    ld (GAP_Y),a
    xor a
    ld (GAP_MASK),a
    ld a,48
    ld (GAP_EARLY),a
    ld a,(GEOMENABLE)
    ld c,a
    ld hl,GEOMY
    ld b,4
    ld e,1
gap_operand:
    srl c
    jr nc,gap_operand_next
    ld a,(GAP_Y)
    cp (hl)
    jr c,gap_lower
    jr z,gap_lower
    ld a,(hl)
    add a,16
    ld d,a
    ld a,(GAP_Y)
    cp d
    jr c,gap_next
    ld a,(GAP_EARLY)
    cp d
    jr nc,gap_operand_next
    ld a,d
    ld (GAP_EARLY),a
    jr gap_operand_next
gap_lower:
    ld a,(GAP_MASK)
    or e
    ld (GAP_MASK),a
gap_operand_next:
    inc hl
    sla e
    djnz gap_operand
    ld a,(GAP_MASK)
    or a
    jr z,gap_next
    ld hl,GEOMENABLE
    cp (hl)
    jr z,gap_next
    ; Prefer the highest valid gap: less work before the new raster.
    ; The actual physical cost gate still decides admission.
    ld a,(GAP_BEST)
    ld hl,GAP_Y
    cp (hl)
    jr nc,gap_next
    ld a,(hl)
    ld (GAP_BEST),a
    ld a,(GAP_MASK)
    ld (GAP_BEST_MASK),a
    ld a,(GAP_EARLY)
    ld (GAP_BEST_EARLY),a
gap_next:
    ld hl,GAP_INDEX
    inc (hl)
    ld a,(hl)
    cp 4
    jp c,gap_candidate
    ld a,(GAP_BEST)
    or a
    jp z,geom_overlap_fallback
    ld a,(GAP_BEST_MASK)
    ; Comparator may not be armed too close to the split. Delay early
    ; admission (never advance it), and move the pre fence earlier.
    ld (PHASEMASK),a
    call geom_count_bits
    ld a,c
    ld (PRECOUNT),a
    ld a,(GAP_BEST)
    ld (PREMIN),a
    ld (PRESPLIT),a
    ld a,(GAP_BEST_EARLY)
    cp 105
    jr c,gap_early_ready
    cp 113
    jr nc,gap_early_after
    ld a,112
    jr gap_early_ready
gap_early_after:
    cp 120
    jr nc,gap_early_ready
    ld a,120
gap_early_ready:
    ld (EARLYLINE),a
    ld a,PRESLOT
    ld (OVSLOT),a
    ld a,3
    ld (COSTMODE),a
    ld a,8
    ld (POSTBAND),a
    ld a,(GAP_BEST)
    sub 8
    jp geom_cost_deadline_normalize

; No true horizontal gap: restore both old footprints in current
; raster, defer both new draws in painter order. Full-page provisional
; state is pristine background. Require pre budget for both draws;
; actual old restoration cost is checked after victim invalidation.
geom_overlap_fallback:
    ld a,(GEOMENABLE)
    cp 15
    jp nz,stage_reject
    ld a,(OVY0)
    ld hl,OVY1
    cp (hl)
    jr c,overlap_min
    ld a,(hl)
overlap_min:
    cp 104
    jp c,stage_reject
    ld (PREMIN),a
    ld a,12
    ld (PHASEMASK),a
    ld a,2
    ld (PRECOUNT),a
    xor a
    ld (PRESPLIT),a
    ld a,PRESLOT
    ld (OVSLOT),a
    ld a,4
    ld (COSTMODE),a
    ld a,7
    ld (POSTBAND),a
    ld a,(GEOMY)
    ld hl,GEOMY+1
    cp (hl)
    jr nc,overlap_max
    ld a,(hl)
overlap_max:
    add a,16
    cp 96
    jr nc,overlap_normalize
    ld a,96
overlap_normalize:
    cp 105
    jr c,overlap_line_ready
    cp 113
    jr nc,overlap_after_split
    ld a,112
    jr overlap_line_ready
overlap_after_split:
    cp 120
    jr nc,overlap_line_ready
    ld a,120
overlap_line_ready:
    ld (EARLYLINE),a
    ld a,(PREMIN)
    sub 8
    jp geom_cost_deadline_normalize

; A=draw Y, E=mask bit. Preserve E, compare to deferred restore Ys.
geom_draw_dep:
    ld d,a
    ld a,(PHASEMASK)
    bit 0,a
    jr z,geom_dep_r1
    ld a,d
    ld hl,GEOMY
    call geom_overlap
    jr c,geom_dep_set
geom_dep_r1:
    ld a,(PHASEMASK)
    bit 1,a
    ret z
    ld a,d
    ld hl,GEOMY+1
    call geom_overlap
    ret nc
geom_dep_set:
    ld a,(PHASEMASK)
    or e
    ld (PHASEMASK),a
    ret
; A and (HL) top, carry iff |dy| < 16.
geom_overlap:
    sub (hl)
    jr nc,geom_overlap_abs
    neg
geom_overlap_abs:
    cp 16
    ret
geom_count_bits:
    ld b,4
    ld c,0
geom_count_loop:
    rrca
    jr nc,geom_count_next
    inc c
geom_count_next:
    djnz geom_count_loop
    ld a,c
    ret
 arm_early:
    xor a
    ld (PLANREADY),a
    ld a,1
    ld (OVPENDING),a
    ld (EARLYARM),a
    ld a,(EARLYLINE)
    cp SPLITLINE
    jr c,arm_early_line
    ld a,2
    ld (EARLYARM),a
    ld a,SPLITLINE
arm_early_line:
    out ($99),a
    ld a,$93
    out ($99),a
ov_stage_marker:
    nop
    jp hold_pace
stage_reject:
    ld hl,(OVREJECTS)
    inc hl
    ld (OVREJECTS),hl
reject_marker:
    nop
    jp hold_pace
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

snapshot_live:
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
    ret
update_sat:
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
    ld hl,(PUBLISHED_DESIRED)
    ld bc,112
    add hl,bc
    or a
    sbc hl,de
    ld a,l
    ld (SATBUF+65),a
    ld a,(PUBLISHED_Y)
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
    ld hl,(PUBLISHED_TARGET)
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
    ld a,(PUBLISHED_TICK)
    ld c,a
    push ix
    ld ix,FINE
    ld b,8
drone_loop:
    ld a,(PUBLISHED_LOAD)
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
    call sat_64
    call sat_64
top_marker:
    nop
    ; Bottom SAT is inactive until line IRQ, so its preparation and upload
    ; may extend into the first visible lines without touching active SAT.
    ld hl,SATBOTTOM+1
    call mask_table
    ld a,7
    ld h,$76
    call write_addr
    ld hl,SATBOTTOM
    ld bc,$8098
    call sat_64
    ld hl,SATBUF+64
    call sat_64
    ret
; OUTI is 16 T versus 21 T for each repeated OTIR iteration.
; Fixed-size straight-line transfer, tested byte-for-byte in VRAM.
sat_64:
    REPT 64
    outi
    ENDR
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
    BINARY "world.rle"
tilemap:
IFNDEF ASCII8
    BINARY "map.bin"
ENDIF
sprite_colors:
    BINARY "colors.bin"
sprite_patterns:
    BINARY "patterns.bin"
sat_template:
    BINARY "sat.bin"
bitmap_art:
IFNDEF ASCII8
    BINARY "bitmap.bin"
ENDIF
defs $8000-$,0
