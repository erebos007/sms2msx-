; PERF-37: global restore-before-draw for conflicting offscreen receipts.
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
defc PATCH0=$c2e8 ; six union indices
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
defc OVOPS=$c2dc ; nine ops: 0..2 first restore, 4..6 second, 8..10 draw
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
defc GEOMMAX=$c2b1 ; new-only upper footprint bound before old receipt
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
defc PREBUILT_N=$c2c5 ; prefix of immutable ready/consumed overlay descriptors
defc PREBUILT_HITS=$c2c6 ; word (commands sent directly)
defc PREBUILT_BUF=$c500 ; nine 16-byte slots at C500, outside ASCII8 resources
defc STREAM_N=$c2c8 ; next unprepared band part (part 0 always live)
defc STREAM_HITS=$c2c9 ; word
defc STREAM_BUF=$c600 ; eight 16-byte slots, independent of bitmap queue
defc OVX2=$c2cb
defc OVY2=$c2cc
defc OVOLDX2=$c2cd
defc OVOLDY2=$c2ce
defc ACT_X=$c2d0 ; three new X values
defc ACT_Y=$c2d3
defc OLD_X=$c2d6 ; immutable old receipt
defc OLD_Y=$c2d9
defc DIRTY_X2=$c2f0 ; per physical page
defc DIRTY_Y2=$c2f3
defc PLAN_ZONE=$c2f6
defc PLAN_KIND=$c2f7
defc MERGE_FIRST=$c2f8 ; lowest actor id in merged old pair
defc EARLY_DRAWS=$c2f9
defc DEEP_RESTORES=$c2fa
defc DEEP_DRAWS=$c2fb
defc MERGE_MASK=$c2fc
defc MERGE_X=$c2fd
defc MERGE_Y=$c2fe
defc MERGE_H=$c2ff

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
    ld bc,512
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
    ; Three 16x16 bitmap tiles, immutable page-2 tail, 24 bytes/row.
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
    ld bc,$1898
    otir
    ld a,e
    add a,128
    ld e,a
    jr nc,bitmap_next
    inc d
bitmap_next:
    pop bc
    djnz upload_bitmap
    ; Two transparent 16x20 immutable pair variants, X48..79.
    ld hl,pair_art
    ld de,$3018
    ld b,20
upload_pair:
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
    jr nc,pair_next
    inc d
pair_next:
    pop bc
    djnz upload_pair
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
    ; Runtime contract: S#2 outside IRQ; handler explicitly acknowledges S#0/S#1.
    ld a,2
    out ($99),a
    ld a,$8f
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
    ld a,(COST_EARLY)
IFDEF NTSC
    cp 83
    ld b,10
ELSE
    cp 83
    ld b,12
ENDIF
    jr c,cap_band
    cp 112
IFDEF NTSC
    ld b,7
ELSE
    ld b,10
ENDIF
    jr c,cap_band
    cp 160
IFDEF NTSC
    ld b,6
ELSE
    ld b,5
ENDIF
    jr c,cap_band
    ld b,4
    jr cap_band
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
    ld a,(PRESLICE)
    or a
    jp z,zone_cap_stage
    ld a,(COST_PRE)
    cp 120
    jp nc,zone_post_heavy
    cp 96
    jp nc,zone_post_mid
IFDEF NTSC
    ld a,(PATCHCOUNT)
    cp 3
    ld b,6
    jp nc,zone_apply_cap
    cp 2
    ld b,7
    jp nc,zone_apply_cap
    cp 1
    ld b,8
    jp nc,zone_apply_cap
    ld a,(COST_PRE)
    cp 80
    ld b,9
    jp nc,zone_apply_cap
    ld b,10
    jp zone_apply_cap
ELSE
    ld b,12
    jp zone_apply_cap
ENDIF
zone_post_heavy:
    ld a,(COST_PRE)
    cp 145
    jr nc,zone_post_very_heavy
IFDEF NTSC
    cp 129
    jr nc,zone_post_separate
    ld a,(PATCHCOUNT)
    cp 3
    ld b,3
    jp nc,zone_apply_cap
    cp 2
    ld b,4
    jp nc,zone_apply_cap
    cp 1
    ld b,5
    jp nc,zone_apply_cap
    ld b,6
    jp zone_apply_cap
zone_post_separate:
ENDIF
    ld a,(PATCHCOUNT)
    cp 3
IFDEF NTSC
    ld b,2
ELSE
    ld b,5
ENDIF
    jp nc,zone_apply_cap
    cp 2
IFDEF NTSC
    ld b,3
ELSE
    ld b,6
ENDIF
    jp nc,zone_apply_cap
    cp 1
IFDEF NTSC
    ld b,4
ELSE
    ld b,7
ENDIF
    jp nc,zone_apply_cap
IFDEF NTSC
    ld a,(COST_PRE)
    cp 129
    ld b,6
    jp c,zone_apply_cap
    ld b,5
ELSE
    ld b,9
ENDIF
    jp zone_apply_cap
zone_post_very_heavy:
    ld a,(PATCHCOUNT)
    cp 3
    ld b,1
    jp nc,zone_apply_cap
    cp 2
    ld b,2
    jp nc,zone_apply_cap
    cp 1
    ld b,3
    jp nc,zone_apply_cap
    ld b,4
    jp zone_apply_cap
zone_post_mid:
    ld a,(PATCHCOUNT)
    cp 3
IFDEF NTSC
    ld b,3
ELSE
    ld b,6
ENDIF
    jp nc,zone_apply_cap
    cp 2
IFDEF NTSC
    ld b,4
ELSE
    ld b,7
ENDIF
    jp nc,zone_apply_cap
    cp 1
IFDEF NTSC
    ld b,5
ELSE
    ld b,8
ENDIF
    jp nc,zone_apply_cap
IFDEF NTSC
    ld b,7
ELSE
    ld b,10
ENDIF
    jp zone_apply_cap
zone_cap_stage:
    ld a,(OVPENDING)
    or a
    jp z,zone_cap_done
    ld a,(COST_EARLY)
    cp 83
    jp c,zone_stage_light
    cp 112
    jp c,zone_stage_mid
    ld a,(PATCHCOUNT)
    cp 2
    ld b,2
    jp nc,zone_apply_cap
    cp 1
IFDEF NTSC
    ld b,4
ELSE
    ld b,3
ENDIF
    jp nc,zone_apply_cap
    ld a,(COST_EARLY)
    cp 160
    ld b,4
    jp nc,zone_apply_cap
IFDEF NTSC
    ld b,6
ELSE
    ld b,5
ENDIF
    jp zone_apply_cap
zone_stage_mid:
    ld a,(PATCHCOUNT)
    cp 2
IFDEF NTSC
    ld b,3
ELSE
    ld b,6
ENDIF
    jp nc,zone_apply_cap
    cp 1
IFDEF NTSC
    ld b,5
ELSE
    ld b,8
ENDIF
    jp nc,zone_apply_cap
IFDEF NTSC
    ld b,7
ELSE
    ld b,10
ENDIF
    jp zone_apply_cap
zone_stage_light:
    ld a,(PATCHCOUNT)
    cp 3
IFDEF NTSC
    ld b,5
ELSE
    ld b,7
ENDIF
    jp nc,zone_apply_cap
    cp 2
IFDEF NTSC
    ld b,7
ELSE
    ld b,9
ENDIF
    jp nc,zone_apply_cap
    cp 1
IFDEF NTSC
    ld b,8
ELSE
    ld b,10
ENDIF
    jp nc,zone_apply_cap
IFDEF NTSC
    ld b,10
ELSE
    ld b,12
ENDIF
zone_apply_cap:
    ld a,(HEIGHT_N)
    cp b
    jp c,zone_cap_done
    jp z,zone_cap_done
    ld a,b
    ld (HEIGHT_N),a
    call prepare_patches
zone_cap_done:
    ld a,(OVPENDING)
    or a
    jp nz,band_cost_mode
    ld a,(PRESLICE)
    or a
    jp nz,band_cost_mode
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
    jr z,band_cost_check
    cp 7
    jr z,band_cost_check
    cp 8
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
    cp 3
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
    ld hl,PREBUILT_N
    cp (hl)
    jr c,pre_prefix_ready
    ld (hl),a
pre_prefix_ready:
    ld a,(OVCOUNT)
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
    jp pump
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
    outi
    outi
    outi
    outi
    outi
    outi
    outi
    outi
    outi
    outi
    outi
    outi
    outi
    outi
    outi
    ld hl,(SUBMITS)
    inc hl
    ld (SUBMITS),hl
submit_marker:
    nop
    ei
    ret
 ; Each 16px actor footprint touches one or two atlas strips.
 ; Union shifted surviving indices, deduplicating up to six entries.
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
    push bc
    ld hl,DIRTY_X1
    add hl,bc
    ld e,(hl)
    call patch_actor
    pop bc
    ld hl,DIRTY_Y2
    add hl,bc
    ld a,(hl)
    ld hl,DIRTY_X2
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
    ld (OLD_X),a
    ld hl,DIRTY_Y0
    add hl,bc
    ld a,(hl)
    ld (OVOLDY0),a
    ld (OLD_Y),a
    ld hl,DIRTY_X1
    add hl,bc
    ld a,(hl)
    ld (OVOLDX1),a
    ld (OLD_X+1),a
    ld hl,DIRTY_Y1
    add hl,bc
    ld a,(hl)
    ld (OVOLDY1),a
    ld (OLD_Y+1),a
    ld hl,DIRTY_X2
    add hl,bc
    ld a,(hl)
    ld (OVOLDX2),a
    ld (OLD_X+2),a
    ld hl,DIRTY_Y2
    add hl,bc
    ld a,(hl)
    ld (OVOLDY2),a
    ld (OLD_Y+2),a
    xor a
    ld (MERGE_MASK),a
    ld a,(OVOLDVALID)
    or a
    call nz,find_merge
    xor a
    ld (OVCOUNT),a
    ld (PREBUILT_N),a
    ld (OVPHASE),a
    ld (OVLATEOLD),a
    ld (COST_EARLY),a
    ld (COST_PRE),a
    ld (PLAN_ZONE),a
    ld hl,OVOPS
    ld a,(COSTMODE)
    cp 8
    jp z,plan_global
    call plan_zone
    ld a,c
    ld (COST_EARLY),a
    ld a,l
    sub OVOPS & 255
    ld (OVCUT),a
    ld a,1
    ld (PLAN_ZONE),a
    call plan_zone
    ld a,c
    ld (COST_PRE),a
    ld a,l
    sub OVOPS & 255
    ld (OVCOUNT),a
    ; Admission uses the actual old/new footprint fences.
    ld a,(COST_EARLY)
    ld hl,EARLYLINE
    add a,(hl)
    jp c,plan_bad
    cp 209
    jp nc,plan_bad
    ld a,(PREDEAD)
    ld hl,COST_PRE
    cp (hl)
    jp c,plan_bad
    ld a,(OVCOUNT)
    cp 10
    jp nc,plan_bad
IFNDEF NO_FULL_OFFSCREEN
    ; Upgrade only after the existing split plan has passed admission.
    ; Target must be reserved and invisible. Keep order of operations,
    ; merge both phase costs, and require the original early budget.
    ld a,(OVFRONT)
    ld hl,OVPAGE
    cp (hl)
    jr z,plan_split_ready
    ld a,(COST_EARLY)
    ld hl,COST_PRE
    add a,(hl)
    jr c,plan_split_ready
    ld b,a
    ld hl,EARLYLINE
    add a,(hl)
    jr c,plan_split_ready
    cp 209
    jr nc,plan_split_ready
    ld a,b
    ld (COST_EARLY),a
    xor a
    ld (COST_PRE),a
    ld a,(OVCOUNT)
    ld (OVCUT),a
    ld a,7
    ld (COSTMODE),a
plan_split_ready:
ENDIF
    jr plan_budget_ready
plan_global:
    ; All old restores first, then all draws in ascending identity.
    ld a,2
    ld (PLAN_ZONE),a
    ld c,0
    ld a,(OVOLDVALID)
    or a
    jr z,global_draw
    ld d,0
    ld b,1
    ld a,(OLD_X)
    ld e,a
    call plan_old_emit
    ld d,1
    ld b,2
    ld a,(OLD_X+1)
    ld e,a
    call plan_old_emit
    ld d,2
    ld b,4
    ld a,(OLD_X+2)
    ld e,a
    call plan_old_emit
global_draw:
    call plan_draw_zone
    ld a,c
    ld (COST_EARLY),a
    ld a,l
    sub OVOPS & 255
    ld (OVCOUNT),a
    ld (OVCUT),a
    cp 10
    jp nc,plan_bad
    ld a,(COST_EARLY)
    add a,32
    jp c,plan_bad
    cp 209
    jp nc,plan_bad
plan_budget_ready:
    ; Decide maximum post rows BEFORE calculating the repair union.
    ; Avoid computing the same union twice on clean bands.
    ld a,(COST_PRE)
    cp 145
    ld b,4
    jr nc,zone_post_store
    cp 120
    jr c,zone_post_not_heavy
IFDEF NTSC
    cp 129
    ld b,6
    jr c,zone_post_store
    ld b,5
ELSE
    ld b,9
ENDIF
    jr zone_post_store
zone_post_not_heavy:
    cp 96
IFDEF NTSC
    ld b,7
ELSE
    ld b,10
ENDIF
    jr nc,zone_post_store
IFDEF NTSC
    cp 80
    ld b,9
    jr nc,zone_post_store
    ld b,10
ELSE
    ld b,12
ENDIF
zone_post_store:
    ld a,b
    ld (POSTBAND),a
    ld a,1
    ld (PLANREADY),a
plan_marker:
    nop
    ret
plan_bad:
    ld a,1
    ld (COST_BAD),a
    ret
; Restore all old operands of this zone before drawing any new one.
; Actor identity is independent of zone; order is stable ascending index.
plan_zone:
    ; HL is a single write cursor; C accumulates cost.  Direct operands
    ; eliminate repeated RAM indices and append subroutine traffic.
    ld c,0
    ld a,(OVOLDVALID)
    or a
    jr z,plan_draw_zone
    ld d,0
    ld b,1
    ld a,(OLD_X)
    ld e,a
    ld a,(OLD_Y)
    call plan_old_actor
    ld d,1
    ld b,2
    ld a,(OLD_X+1)
    ld e,a
    ld a,(OLD_Y+1)
    call plan_old_actor
    ld d,2
    ld b,4
    ld a,(OLD_X+2)
    ld e,a
    ld a,(OLD_Y+2)
    call plan_old_actor
plan_draw_zone:
    ld a,(OVLOAD)
    or a
    ret z
    ; Pair acceleration: only aligned, same X, two upper identities
    ; 0/1 with exactly four lines vertical separation. Third is deep.
    ld a,(PLAN_ZONE)
    cp 1
    jr z,plan_draw_regular
    ld a,(ACT_Y)
    cp 112
    jr nc,plan_draw_regular
    ld a,(ACT_Y+1)
    cp 112
    jr nc,plan_draw_regular
    ld a,(ACT_X)
    and 15
    jr nz,plan_draw_regular
    ld a,(ACT_X)
    ld d,a
    ld a,(ACT_X+1)
    cp d
    jr nz,plan_draw_regular
    ld a,(ACT_Y)
    ld d,a
    ld a,(ACT_Y+1)
    sub d
    cp 4
    jr z,plan_pair
    cp 252
    jr nz,plan_draw_regular
plan_pair:
    ld (hl),13
    inc hl
    ld a,60
    call plan_add_cost
    ld a,(PLAN_ZONE)
    cp 2
    ret nz
    ld d,10
    ld a,(ACT_Y+2)
    jr plan_draw_emit
plan_draw_regular:
    ld a,(PLAN_ZONE)
    cp 2
    jr z,plan_draw_all
    ld d,8
    ld a,(ACT_Y)
    call plan_draw_actor
    ld d,9
    ld a,(ACT_Y+1)
    call plan_draw_actor
    ld d,10
    ld a,(ACT_Y+2)
plan_draw_actor:
    cp 112
    ld a,(PLAN_ZONE)
    adc a,0
    dec a
    ret nz
plan_draw_emit:
    ld (hl),d
    inc hl
    ld a,48
    jr plan_add_cost
plan_draw_all:
    ld d,8
    call plan_draw_emit
    ld d,9
    call plan_draw_emit
    ld d,10
    jr plan_draw_emit
plan_old_actor:
    cp 112
    ld a,(PLAN_ZONE)
    adc a,0
    dec a
    ret nz
plan_old_emit:
    ld a,(MERGE_MASK)
    and b
    jr z,plan_old_regular
    ld a,(MERGE_FIRST)
    cp d
    ret nz
    ld (hl),12
    inc hl
    ld a,(MERGE_H)
    add a,8
    jr plan_add_cost
plan_old_regular:
    ld (hl),d
    inc hl
    ld a,e
    and 15
    ld a,24
    jr z,plan_add_cost
    ld a,d
    add a,4
    ld (hl),a
    inc hl
    ld a,e
    and 1
    add a,a
    add a,32
plan_add_cost:
    add a,c
    ld c,a
    ret
; Only merge two old, aligned same-strip rectangles whose vertical
; intervals touch or overlap. Their union is a single exact rectangle.
; At most one pair exists because there are only three actors.
find_merge:
    ld a,(OLD_X)
    and 15
    jr nz,merge_pair_12
    ld a,(OLD_X)
    ld hl,OLD_X+1
    cp (hl)
    jr nz,merge_pair_02
    ld hl,OLD_Y
    ld de,OLD_Y+1
    ld b,3
    ld c,0
    call merge_vertical
    ret c
merge_pair_02:
    ld a,(OLD_X)
    ld hl,OLD_X+2
    cp (hl)
    jr nz,merge_pair_12
    ld hl,OLD_Y
    ld de,OLD_Y+2
    ld b,5
    ld c,0
    call merge_vertical
    ret c
merge_pair_12:
    ld a,(OLD_X+1)
    and 15
    ret nz
    ld a,(OLD_X+1)
    ld hl,OLD_X+2
    cp (hl)
    ret nz
    ld hl,OLD_Y+1
    ld de,OLD_Y+2
    ld b,6
    ld c,1
; A common X, HL/DE old Y, B mask, C lowest actor id.
merge_vertical:
    ld (MERGE_X),a
    ld a,(de)
    sub (hl)
    jr nc,merge_ordered
    neg
    ex de,hl
merge_ordered:
    cp 17
    jr nc,merge_no
    add a,16
    ld (MERGE_H),a
    ld a,(hl)
    ld (MERGE_Y),a
    ld a,b
    ld (MERGE_MASK),a
    ld a,c
    ld (MERGE_FIRST),a
    scf
    ret
merge_no:
    or a
    ret
actor_bits:
    defb 1,2,4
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
; Append op A to nine-byte plan.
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
    jp pump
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
    ld hl,DIRTY_X2
    add hl,bc
    ld a,(OVX2)
    ld (hl),a
    ld hl,DIRTY_Y2
    add hl,bc
    ld a,(OVY2)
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
    cp 12
    jp z,ov_merge_restore
    cp 13
    jp z,ov_pair_draw
    and 3
    ld e,a
    ld d,0
    ld a,(OVOP)
    bit 3,a
    jr nz,ov_draw_generic
    ld hl,OLD_Y
    add hl,de
    ld a,(hl)
    ld (OVRAWY),a
    ld hl,OLD_X
    add hl,de
    ld a,(hl)
    ld (OVRAWX),a
    and $f0
    ld b,a
    ld a,(OVOP)
    bit 2,a
    ld a,b
    jr z,ov_restore_tile
    add a,16
ov_restore_tile:
    rrca
    rrca
    rrca
    rrca
    ld hl,OVCOARSE
    call strip_descriptor
    ld a,(OVOP)
    bit 2,a
    jr nz,ov_second_strip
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
ov_draw_generic:
    ld hl,ACT_X
    add hl,de
    ld a,(hl)
    ld (OVRAWX),a
    ld hl,ACT_Y
    add hl,de
    ld a,(hl)
    ld (OVRAWY),a
    ld a,e
    add a,a
    add a,a
    add a,a
    add a,a
    ld l,a
    ld h,0
    ld (CMD),hl
    ld hl,OVATLAS_Y
    ld (CMD+2),hl
    ld a,(OVRAWX)
    ld l,a
    ld h,0
    ld (CMD+4),hl
    ld hl,16
    ld (CMD+8),hl
    ld a,$98
    jp ov_common
ov_pair_draw:
    ; Geometry rederived from immutable snapshot. Source preserves alpha
    ; and the stable actor-ID compositing order in both Y orientations.
    ld a,(ACT_Y)
    ld b,a
    ld a,(ACT_Y+1)
    cp b
    ld a,b
    ld hl,48
    jr nc,pair_source_ready
    ld a,(ACT_Y+1)
    ld hl,64
pair_source_ready:
    ld (OVRAWY),a
    ld (CMD),hl
    ld hl,OVATLAS_Y
    ld (CMD+2),hl
    ld a,(ACT_X)
    ld l,a
    ld h,0
    ld (CMD+4),hl
    ld hl,16
    ld (CMD+8),hl
    ld a,$98
    call ov_common
    ld a,20
    ld (CMD+10),a
    ret
ov_merge_restore:
    ld a,(MERGE_X)
    rrca
    rrca
    rrca
    rrca
    ld hl,OVCOARSE
    call strip_descriptor
    ld a,(MERGE_Y)
    ld (OVRAWY),a
    ld l,a
    ld h,3
    ld (CMD+2),hl
    ld a,$d0
    call ov_common
    ld a,(MERGE_H)
    ld (CMD+10),a
    ret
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
    ; IRQ preserves AF and restores S#2 before RETI.
    in a,($99)
    rra
    ret
boot_ce_read:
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
    call boot_ce_read
    jr c,boot_poll
    ld hl,BOOTPART
    inc (hl)
    ld a,(hl)
    cp 16
    jr c,boot_strip
    call mark_valid
    ret

; Boot-only S#1 acknowledgement restores S#0; runtime handler below.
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
    xor a
    out ($99),a
    ld a,$8f
    out ($99),a
    in a,($99)
    ld b,a
    ld a,1
    out ($99),a
    ld a,$8f
    out ($99),a
    in a,($99)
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
    ; q=t/2, stable lane geometry; swap identities every 128 ticks.
    ld a,l
    srl h
    rra
    ld b,a
    and 127
    add a,48
    ld (ACT_X),a
    ld a,b
    and 112
    add a,48
    ld (ACT_X+1),a
    ld a,b
    add a,40
    and 112
    add a,48
    ld (ACT_X+2),a
    ld a,b
    and 7
    ld (ACT_Y),a
    add a,8
    ld (ACT_Y+1),a
    ld a,b
    and 31
    add a,136
    ld (ACT_Y+2),a
    ld hl,(OVTICK)
    bit 0,h
    jr z,zone_route_ready
    ; One upper and two lower when t bit 8 is set. Only upper
    ; moving actor is unaligned, so lower pair is bounded.
    ld a,b
    and 15
    add a,40
    ld (ACT_Y),a
    ld a,b
    and 7
    add a,168
    ld (ACT_Y+1),a
    ld a,b
    and 7
    add a,176
    ld (ACT_Y+2),a
    ld a,b
    and 15
    cp 12
    jr nc,zone_route_ready
    ld a,(ACT_X+1)
    ld (ACT_X+2),a
zone_route_ready:
    bit 7,l
    jr z,three_swap_one
    ld hl,ACT_X
    ld de,ACT_X+2
    call swap_positions
    ld hl,ACT_Y
    ld de,ACT_Y+2
    call swap_positions
    jr three_route_ready
three_swap_one:
    bit 0,h
    jr z,three_route_ready
    ld hl,ACT_X+1
    ld de,ACT_X+2
    call swap_positions
    ld hl,ACT_Y+1
    ld de,ACT_Y+2
    call swap_positions
three_route_ready:
IFDEF PAIR_SWEEP
    ld hl,(OVTICK)
    ld a,h
    or a
    jr nz,pair_route_done
    ld a,l
    cp 64
    jr c,pair_route_done
IFDEF REVISIT_SWEEP
    cp 126
ELSE
    cp 180
ENDIF
    jr nc,pair_route_done
    and 12
    add a,a
    add a,a
    add a,64
    ld (ACT_X),a
    ld (ACT_X+1),a
    ld a,l
    cp 80
    jr c,pair_route_low
    cp 112
    jr nc,pair_route_low
    srl a
    and 3
    add a,97
    jr pair_route_y
pair_route_low:
    ld a,8
pair_route_y:
    ld d,a
    add a,4
    ld e,a
    bit 1,l
    jr z,pair_route_order
    ld a,d
    ld d,e
    ld e,a
pair_route_order:
    ld a,d
    ld (ACT_Y),a
    ld a,e
    ld (ACT_Y+1),a
    ld a,160
    ld (ACT_X+2),a
    ld a,176
    ld (ACT_Y+2),a
pair_route_done:
ENDIF
IFDEF CROSS_SWEEP
    ld hl,(OVTICK)
    ld a,h
    or a
    jr nz,cross_route_done
    ld a,l
    cp 64
    jr c,cross_route_done
    cp 180
    jr nc,cross_route_done
    and 12
    add a,a
    add a,a
    add a,64
    ld (ACT_X),a
    ld (ACT_X+1),a
    ld a,8
    ld (ACT_Y),a
    ld a,12
    ld (ACT_Y+1),a
    ld a,160
    ld (ACT_X+2),a
    ld a,176
    ld (ACT_Y+2),a
    ld a,l
    cp 94
    jr nz,cross_not_old
    ld a,112
    ld (ACT_Y+2),a
cross_not_old:
    ld a,l
    cp 146
    jr nz,cross_route_done
    ld a,160
    ld (ACT_X),a
    ld (ACT_X+1),a
    ld a,100
    ld (ACT_Y),a
    ld a,104
    ld (ACT_Y+1),a
cross_route_done:
ENDIF
IFDEF MIDDLE_SWEEP
    ; After the 2->1 upper transition, align the single upper actor
    ; and sweep Y=89..104 across the fixed SAT seam.
    ld hl,(OVTICK)
    ld a,h
    cp 1
    jr nz,middle_route_done
    ld a,l
    cp 6
    jr c,middle_route_done
    cp 46
    jr nc,middle_route_done
    srl a
    and 15
    add a,89
    ld (ACT_Y),a
    ld a,96
    ld (ACT_X),a
    ; Repeat positive lower order at heights 19 and 27, so the
    ; physical page transition cannot skip all copies of either.
    ld a,l
    cp 10
    jr c,middle_route_done
    cp 18
    ld d,171
    jr c,middle_lower_pair
    cp 26
    jr c,middle_route_done
    cp 34
    jr nc,middle_route_done
    ld d,179
middle_lower_pair:
    ld a,112
    ld (ACT_X+1),a
    ld (ACT_X+2),a
    ld a,168
    ld (ACT_Y+1),a
    ld a,d
    ld (ACT_Y+2),a
middle_route_done:
ENDIF
IFDEF UNION_SWEEP
    ld hl,(OVTICK)
    ld a,h
    or a
    jr nz,union_route_done
    ld a,l
    cp 64
    jr c,union_route_done
    cp 132
    jr c,union_upper
    cp 162
    jr c,union_route_done
    cp 230
    jr nc,union_route_done
    sub 162
    srl a
    srl a
    add a,168
    ld d,a
    ld e,168
    ld a,l
    bit 1,a
    jr z,union_lower_order
    ld a,d
    ld d,e
    ld e,a
union_lower_order:
    ld a,d
    ld (ACT_Y+1),a
    ld a,e
    ld (ACT_Y+2),a
    ld a,40
    ld (ACT_Y),a
    ld a,96
    ld (ACT_X+1),a
    ld (ACT_X+2),a
    ld a,49
    ld (ACT_X),a
    jr union_route_done
union_upper:
    sub 64
    srl a
    srl a
    add a,8
    ld d,a
    ld e,8
    ld a,l
    bit 1,a
    jr z,union_upper_order
    ld a,d
    ld d,e
    ld e,a
union_upper_order:
    ld a,d
    ld (ACT_Y),a
    ld a,e
    ld (ACT_Y+1),a
    ld a,176
    ld (ACT_Y+2),a
    ld a,96
    ld (ACT_X),a
    ld (ACT_X+1),a
    ld a,160
    ld (ACT_X+2),a
union_route_done:
ENDIF
IFDEF EDGE_CASES
    ; Bounded extreme X values and distinct strip residues.
    ld hl,(OVTICK)
    ld a,h
    or a
    jr nz,three_edge_end
    ld a,l
    cp 100
    jr nz,three_edge_102
    ld a,0
    ld (ACT_X),a
    ld a,240
    ld (ACT_X+1),a
    ld a,239
    ld (ACT_X+2),a
three_edge_102:
    ld a,l
    cp 102
    jr nz,three_edge_104
    ld a,1
    ld (ACT_X),a
    ld a,15
    ld (ACT_X+1),a
    ld a,240
    ld (ACT_X+2),a
three_edge_104:
    ld a,l
    cp 104
    jr nz,three_edge_106
    ld a,112
    ld (ACT_Y+2),a
three_edge_106:
    ld a,l
    cp 106
    jr nz,three_edge_end
    ld a,120
    ld (ACT_Y+2),a
three_edge_end:
ENDIF
    ld a,(ACT_X)
    ld (OVX),a
    ld a,(ACT_X+1)
    ld (OVX1),a
    ld a,(ACT_X+2)
    ld (OVX2),a
    ld a,(ACT_Y)
    ld (OVY0),a
    ld a,(ACT_Y+1)
    ld (OVY1),a
    ld a,(ACT_Y+2)
    ld (OVY2),a
IFDEF BAD_BOUNDS
    ; Six invalid producer requests (bounds and zone contract).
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
    jr nz,bounds_middle
    ld a,198
    ld (OVY2),a
bounds_middle:
    ld a,l
    cp 208
    jr nz,bounds_two_deep
    ; Individually legal positions, but no guarded cut between phases.
    ld a,100
    ld (ACT_Y+1),a
    ld (OVY1),a
    ld a,120
    ld (ACT_Y),a
    ld (OVY0),a
bounds_two_deep:
    ld a,l
    cp 224
    jr nz,bounds_end
    ld a,176
    ld (ACT_Y+1),a
    ld (OVY1),a
    ld (ACT_Y+2),a
    ld (OVY2),a
    ld (ACT_Y),a
    ld (OVY0),a
bounds_end:
ENDIF
    ; Contract: all three pixel-positioned actors have bottom <=212.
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
    ld a,(OVX2)
    cp 241
    jp nc,stage_reject
    ld a,(OVY2)
    cp 197
    jp nc,stage_reject
    ; Logical operand class is by top Y. Upper can straddle the
    ; fixed physical SAT seam; the actual guarded cut is below.
    ld hl,ACT_Y
    ld b,3
    ld c,0
zone_validate:
    ld a,(hl)
    cp 105
    jr c,zone_validate_next
    cp 112
    jp c,stage_reject
    inc c
zone_validate_next:
    inc hl
    djnz zone_validate
    ld a,c
    or a
    jp z,stage_reject
    cp 3
    jp z,stage_reject
    ld hl,(DESIRED)
    ld (OVDES),hl
    ld hl,(TARGET_X)
    ld (OVTARGET),hl
    ld a,(PLAYER_Y)
    ld (OVY),a
    ld a,(LOAD)
    ld (OVLOAD),a
    ; Derive raster fences from both enabled old and new receipts.
    xor a
    ld (COST_BAD),a
    ld (COST_EARLY),a
    ld (COST_PRE),a
    ld (GEOMENABLE),a
    ld (PHASEMASK),a
    ld a,6
    ld (COSTMODE),a
    ld a,32
    ld (EARLYLINE),a
    ld a,255
    ld (PREMIN),a
    ld a,(OVLOAD)
    or a
    jr z,zone_old_receipt
    ld hl,ACT_Y
    ld b,3
zone_new_loop:
    ld a,(hl)
    call fence_operand
    inc hl
    djnz zone_new_loop
zone_old_receipt:
    ld a,(EARLYLINE)
    ld (GEOMMAX),a
    ld a,(PREMIN)
    ld (GEOMCUT),a
    ld a,(OVPAGE)
    ld c,a
    ld b,0
    ld hl,DIRTY
    add hl,bc
    ld a,(hl)
    or a
    jr z,zone_fences_ready
    ld hl,DIRTY_Y0
    add hl,bc
    ld a,(hl)
    call fence_operand
    ld hl,DIRTY_Y1
    add hl,bc
    ld a,(hl)
    call fence_operand
    ld hl,DIRTY_Y2
    add hl,bc
    ld a,(hl)
    call fence_operand
zone_fences_ready:
    ; Preserve >=8 lines between consecutive comparator events.
    ; Early fence may move later, never earlier than a footprint.
    ld a,(EARLYLINE)
    cp 105
    jr c,zone_early_ok
    cp 113
    ld a,112
    jr c,zone_early_store
    ld a,120
zone_early_store:
    ld (EARLYLINE),a
zone_early_ok:
    ld a,(PREMIN)
    cp 255
    jp z,stage_reject
    sub 8
    ld hl,EARLYLINE
    cp (hl)
    jp c,zone_conflict
    ; Preserve split comparator guard: move earlier, never later.
    cp 105
    jr c,zone_deadline_ready
    cp 112
    jr nc,zone_deadline_after
    ld a,104
    jr zone_deadline_ready
zone_deadline_after:
    cp 120
    jr nc,zone_deadline_ready
    ld a,112
zone_deadline_ready:
    ld (PREDEAD),a
    ld a,(EARLYLINE)
    cp 112
    jr nc,zone_cut_ready
    ld a,112
zone_cut_ready:
    ld (PRESPLIT),a
IFNDEF NO_OFFSCREEN_ADVANCE
    ; The geometric proof above is unchanged. Only the early comparator
    ; may advance, when stale old upper footprints cross the seam and the
    ; proposed upper footprints do not. Offscreen destination remains
    ; reserved until provisional publication, so no visible scan hazard.
    cp 112
    jr c,zone_timing_ready
    ld a,(EARLYLINE)
    cp 112
    jr c,zone_timing_ready
    ld a,(GEOMMAX)
    cp 105
IFNDEF NO_CLEAN_ADVANCE
    jr nc,zone_clean_advance
ELSE
    jr nc,zone_timing_ready
ENDIF
    ld a,(OVFRONT)
    ld hl,OVPAGE
    cp (hl)
    jr z,zone_timing_ready
    ld a,64
    ld (EARLYLINE),a
zone_timing_ready:
ENDIF
    jr zone_stage_common
IFNDEF NO_CLEAN_ADVANCE
zone_clean_advance:
    ; The combined guarded cut already passed. A clean invisible page
    ; needs at most three 48-line draws, so full cost + 32 <=176.
    ; Existing receipt bounds remain unchanged. No dirty-page shortcut.
    ld a,(OVFRONT)
    ld hl,OVPAGE
    cp (hl)
    jr z,zone_stage_common
    ld c,(hl)
    ld b,0
    ld hl,DIRTY
    add hl,bc
    ld a,(hl)
    or a
    jr nz,zone_stage_common
    ld a,(OVLOAD)
    or a
    jr z,zone_stage_common
    jr zone_global_admit
ENDIF
zone_conflict:
IFNDEF NO_GLOBAL_OFFSCREEN
    ; Combined old/new guard failed. Only an invisible reserved page
    ; with an independently safe new receipt can be fully composed.
    ld a,(OVFRONT)
    ld hl,OVPAGE
    cp (hl)
    jp z,stage_reject
    ld a,(OVLOAD)
    or a
    jp z,stage_reject
    ld a,(GEOMMAX)
    cp 105
    jr c,zone_new_bound
    cp 113
    ld a,112
    jr c,zone_new_bound
    ld a,120
zone_new_bound:
    ld b,a
    ld a,(GEOMCUT)
    sub 8
    cp b
    jp c,stage_reject
ELSE
    jp stage_reject
ENDIF
zone_global_admit:
    ; No provisional publication in this mode. The full planner must
    ; admit the whole global sequence before any command is launched.
    ld a,8
    ld (COSTMODE),a
    ld a,32
    ld (EARLYLINE),a
    xor a
    ld (PREDEAD),a
    ld (PRESPLIT),a
    jr zone_stage_common
zone_stage_common:
    ld a,2
    ld (PRECOUNT),a
    ld a,12
    ld (POSTBAND),a
    ld a,PRESLOT
    ld (OVSLOT),a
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
; A operand Y; BC and HL preserved. Receipt admission ensures no seam crossing.
fence_operand:
    cp 112
    jr nc,fence_deep
    add a,16
    ld d,a
    ld a,(EARLYLINE)
    cp d
    ret nc
    ld a,d
    ld (EARLYLINE),a
    ret
fence_deep:
    ld d,a
    ld a,(PREMIN)
    cp d
    ret c
    ld a,d
    ld (PREMIN),a
    ret
swap_positions:
    ld a,(de)
    ld b,(hl)
    ld (hl),a
    ld a,b
    ld (de),a
    ret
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
    ld a,2
IFDEF BAD_STATUS_SELECT
    ; Fault injection for the selector oracle only. Terminated by the probe
    ; at the first main-domain marker with the wrong selection.
    ld hl,(VB)
    ld de,80
    or a
    sbc hl,de
    ld a,2
    jr nz,bad_selector_ready
    dec a
bad_selector_ready:
ENDIF
    out ($99),a
    ld a,$8f
    out ($99),a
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
pair_art:
    BINARY "pair.bin"
defs $8000-$,0
