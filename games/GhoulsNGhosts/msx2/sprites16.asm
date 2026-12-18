; Bank 32, lower window. R#1.SI applies to every entry in the SAT.
IFDEF GNG_SPRITE_STAGE
org $8000
defc stage_active=$e7a1
defc cached_alt=$e7a3
ELSE
IFDEF GNG_CELL_SPLIT
org $8000
defc split_ready=$e7a1
ELSE
IFDEF GNG_LANCE_SHARED
org $8000
ELSE
IFDEF GNG_SPRITE_BURSTS
org $8000
ELSE
IFDEF GNG_SOURCE_CACHE
org $8000
defc source_valid=$e7a1
ELSE
org $8400
ENDIF
ENDIF
ENDIF
ENDIF
ENDIF
defc active=$e78e
defc cached=$e78d
defc sat=$fb00
defc temp=$fb80
IFDEF GNG_PLAYER_STAGE
defc player_stage=$e7a3
ENDIF
    ld a,($e760)
    or a
    jr z,check_zone
IFDEF GNG_SPRITE_STAGE
    ld a,(stage_active)
    bit 7,a
    jr nz,stage_ready
    ld a,$ff
    ld (cached),a
    ld (cached_alt),a
stage_ready:
ENDIF
    ld a,($c031)
    dec a
    jr nz,normal_mode
    ld a,($c317)
    and 127
    sub 75
    cp 6
    jr nc,legacy_sat
normal_mode:
IFDEF GNG_CELL_SPLIT
    call split_init
ENDIF
    call $9f80
    jr game_sat
check_zone:
    ld a,($e74b)
    or a
    jr nz,game_sat
legacy_sat:
IFDEF GNG_PLAYER_STAGE
    xor a
    ld (player_stage),a
ENDIF
IFDEF GNG_SOURCE_CACHE
    xor a
    ld (source_valid),a
ENDIF
IFDEF GNG_SPRITE_STAGE
    call primary_tables
ENDIF
    xor a
    ld (active),a
    dec a
    ld (cached),a
    ld a,7
    ld b,0
    jp mode
game_sat:
IFDEF GNG_LANCE_SHARED
    ld a,$ff
    ld ($e7a3),a
ENDIF
    ld a,1
    ld (active),a
    ld de,sat
    ld hl,$c200
    ld a,(hl)
    cp $d0
    jp z,finish
    call $87c0
    ld l,a
    ld h,0
    add hl,hl
    add hl,hl
    ld bc,$8800
    ld a,($e760)
    or a
    jr nz,dir_ready
    ld b,$8c
dir_ready:
    add hl,bc
    ld a,(hl)
    or a
IFDEF GNG_SOURCE_CACHE
    jp z,no_player
ELSE
    jr z,no_player
ENDIF
    ld ($7800),a
    inc hl
    ld a,(hl)
    inc hl
    ld c,(hl)
    inc hl
    ld b,(hl)
    ld h,c
    ld l,a
    ld a,($c202)
    cp (hl)
IFDEF GNG_SOURCE_CACHE
    jp nz,no_player
ELSE
    jr nz,no_player
ENDIF
    push bc ; SMS descriptor cell count in B, saved across uploads
    inc hl
    ld b,(hl)
    inc hl
IFDEF GNG_PLAYER_STAGE
    call choose_player_bank
ENDIF
    ld a,($c03b)
    and 7
    ld c,a
    ld a,($c200)
    add a,c
    ld c,a
    ld a,b
    push af
    push bc
    ld a,($c201)
    call adjust
    pop bc
    ld b,a
coordinates:
    ld a,(hl)
    add a,c
    ld (de),a
    inc hl
    inc e
    ld a,(hl)
    add a,b
    ld (de),a
    inc hl
    inc e
IFDEF GNG_PLAYER_STAGE
    ld a,(player_stage)
    and $c0
    or e
    and $fc
ELSE
    ld a,e
    and $fc
ENDIF
    ld (de),a
    inc e
IFDEF GNG_SOURCE_CACHE
    ld a,$ff
    ld (de),a
ENDIF
    inc e
    pop af
    dec a
    push af
    jr nz,coordinates
    pop af
    call $87c0
    ld b,a
IFDEF GNG_SPRITE_STAGE
    call get_cached
ELSE
    ld a,(cached)
ENDIF
    cp b
    jr nz,refresh_player
    ld a,b
    and 127
    sub 75
    cp 6
    jr nc,player_ready
    ; Six spell poses share the cached pattern, but colours may animate.
    push de
    ld d,0
    ex de,hl
    add hl,hl
    add hl,hl
    add hl,hl
    add hl,de
    pop de
    call upload_colours
    jr player_ready
refresh_player:
    call upload
player_ready:
    pop bc
    ld hl,$c200
skip_player:
    ld a,(hl)
    cp $d0
    jr z,finish
    inc hl
    inc hl
    ld a,(hl)
    cp 28
    jr nc,first_object
    inc hl
    djnz skip_player
    jr objects
first_object:
    dec hl
    dec hl
    jr objects
no_player:
    ld hl,$c200
    ld a,$ff
IFDEF GNG_SPRITE_STAGE
    call set_cached
ELSE
    ld (cached),a
ENDIF
objects:
    ld a,(hl)
    cp $d0
    jr z,finish
    ld a,($c03b)
    and 7
    add a,(hl)
    ld (de),a
    inc hl
    inc e
    ld a,(hl)
    call adjust
    ld (de),a
    inc hl
    inc e
    ld a,e
    and $fc
    ld (de),a
    ld a,(hl)
    inc hl
IFDEF GNG_LANCE_SHARED
    call $8400
ELSE
IFDEF GNG_SOURCE_CACHE
    call $8400
ELSE
    call $8381 ; compact compatible lance cells, otherwise ordinary live cell
ENDIF
ENDIF
    nop
    nop
    nop
    nop
    ld a,e
    add a,4
    ld e,a
    cp 128
    jr c,objects
finish:
    ld a,e
    ld ($e736),a
    ld b,a
    cp 128
    jr z,full
    ld a,$d8
    ld (de),a
    inc b
full:
IFDEF GNG_SPRITE_STAGE
    call colour_page
ENDIF
    xor a
    out ($99),a
    ld a,$5e
    out ($99),a
    ld hl,sat
    ld c,$98
IFDEF GNG_SPRITE_BURSTS
    ld a,b
    and 3
    jr z,sat_full_burst
    dec b
    jr z,sat_terminator
sat_short_burst:
    rept 4
    outi
    endr
    jr nz,sat_short_burst
sat_terminator:
    ld a,(hl)
    out ($98),a
    jr sat_sent
sat_full_burst:
    rept 4
    outi
    endr
    jr nz,sat_full_burst
sat_sent:
ELSE
    otir
ENDIF
IFDEF GNG_SPRITE_STAGE
commit_tables:
    xor a
    call page
    call stage_bank
    or a
publish_tables:
    jr z,commit_primary
    ld a,$81
    ld (stage_active),a
    ld a,$bf
    out ($99),a
    ld a,$85
    out ($99),a
    ld a,1
    out ($99),a
    ld a,$8b
    out ($99),a
    ld a,24
    ld b,2
    jr mode
commit_primary:
    call primary_tables
    ld a,($e760)
    or a
    jr z,primary_mode
    ld a,$80
    ld (stage_active),a
primary_mode:
ENDIF
IFDEF GNG_PLAYER_STAGE
    ld a,(player_stage)
IFDEF GNG_PLAYER_DOUBLE_CACHE
    and $f0
ELSE
    and $c0
ENDIF
    ld (player_stage),a
ENDIF
IFDEF GNG_SOURCE_CACHE
    ld a,($e760)
IFDEF GNG_RANGE_CACHE
    or a
    jr z,invalid_source
    ld a,3
invalid_source:
ENDIF
    ld (source_valid),a
ENDIF
    ld a,8
    ld b,2
mode:
    out ($99),a
    ld a,$86
    out ($99),a
    ld a,($e731)
    or b
    out ($99),a
    ld a,$81
    out ($99),a
    ret
adjust:
    ld c,a
    ld a,($e760)
    or a
    ld a,($e777)
    jr z,add_x
    sub 8
add_x:
    add a,c
    ret
upload:
    ld a,b
IFDEF GNG_SPRITE_STAGE
    call set_cached
ELSE
    ld (cached),a
ENDIF
IFDEF GNG_PLAYER_STAGE
    ld a,(player_stage)
    bit 1,a
IFDEF GNG_PLAYER_DOUBLE_CACHE
    jr nz,skip_player_masks
    call player_mask_cached
    jr nz,upload_player_masks
skip_player_masks:
ELSE
    jr z,upload_player_masks
ENDIF
    ; The inactive patterns were filled before the painter. Only SCT
    ; remains to upload now; skip exactly the staged mask payload.
    push de
    ld d,0
    ex de,hl
    add hl,hl
    add hl,hl
    add hl,hl
    add hl,de
    pop de
    ld c,$98
    jr upload_colours
upload_player_masks:
    call player_masks
    jr upload_colours
player_masks:
ENDIF
    call patterns
    xor a
    out ($99),a
IFDEF GNG_PLAYER_STAGE
    ld a,(player_stage)
    and $c0
    rept 5
    rrca
    endr
    or $40
ELSE
    ld a,$40
ENDIF
    out ($99),a
    ld a,e
    ld c,$98
write_block:
    ld b,32
IFDEF GNG_SPRITE_BURSTS
    rept 32
    outi
    endr
ELSE
    otir
ENDIF
    sub 4
    jr nz,write_block
IFDEF GNG_PLAYER_STAGE
IFDEF GNG_PLAYER_DOUBLE_CACHE
    call remember_player_mask
ENDIF
    ret
ENDIF
upload_colours:
IFDEF GNG_SPRITE_STAGE
    call colour_page
ELSE
    xor a
    call page
ENDIF
    xor a
    out ($99),a
    ld a,$5c
    out ($99),a
    ld a,e
    add a,a
    add a,a
    ld b,a
    ld a,($e760)
    or a
    jr z,zone_inks
    ld a,($c317)
    and 127
    sub 75
    cp 6
IFDEF GNG_SPRITE_STAGE
    jr nc,static_upload
    call $9f00
    jr source_page
static_upload:
ELSE
    jp c,$9f00
ENDIF
    otir
IFDEF GNG_SPRITE_STAGE
    jr source_page
ELSE
    ret
ENDIF
zone_inks:
    ; The second directory keeps SMS indices. Use this zone's sprite map.
    push de
    ld a,($e74b)
    ld e,a
    ld d,0
    ex de,hl
    add hl,hl
    add hl,hl
    add hl,hl
    add hl,hl
    ld a,h
    add a,$86
    ld h,a
    ex de,hl
    ld c,e
line_ink:
    ld a,(hl)
    inc hl
    or c
    ld e,a
    ld a,(de)
    out ($98),a
    djnz line_ink
    pop de
IFDEF GNG_SPRITE_STAGE
    jr source_page
ELSE
    ret
ENDIF
patterns:
IFDEF GNG_SPRITE_STAGE
    call stage_bank
    or a
    ld a,1
    jr z,page
    ld a,3
    jr page
colour_page:
    call stage_bank
    or a
    jr z,page
    ld a,3
    jr page
source_page:
    xor a
ELSE
    ld a,1
ENDIF
page:
    out ($99),a
    ld a,$8e
    out ($99),a
    ret
; Expand a live 8x16 SMS object into the left column of one slot.
cell:
IFDEF GNG_SPRITE_STAGE
    push af
    call source_page
    pop af
ENDIF
    and $fe
IFDEF GNG_SOURCE_CACHE
    ; Mode 2 ignores the fourth SAT byte. Store the source cell ID there.
    ; Reuse only slots present in the last SAT of the same source generation.
    ld c,a
    inc e
    inc e
    inc e
    ld (de),a
    dec e
    dec e
    dec e
    ld a,(source_valid)
    or a
    jr z,cache_miss
IFDEF GNG_RANGE_CACHE
    bit 0,a
    jr nz,cache_range_valid
    ; Packed player writes touch only IDs 0..27 and 44..59.
    ld a,c
    cp 28
    jr c,cache_miss
    cp 44
    jr c,cache_range_valid
    cp 60
    jr c,cache_miss
cache_range_valid:
ENDIF
    ld a,($e736)
    cp e
    jr c,cache_miss
    jr z,cache_miss
    ld a,e
    add a,3
    out ($99),a
    ld a,$1e
    out ($99),a
    nop
    nop
    in a,($98)
    cp c
    ret z
cache_miss:
    ld a,c
ENDIF
    ld l,a
    ld h,0
    add hl,hl
    add hl,hl
    add hl,hl
    ld a,l
    out ($99),a
    ld a,h
    add a,$38
    out ($99),a
    ld bc,$ef00
    add hl,bc
    push hl
    ld hl,temp
    ld bc,$1098
IFDEF GNG_SPRITE_BURSTS
    rept 16
    ini
    endr
ELSE
    inir
ENDIF
    call patterns
    ld l,e
    ld h,0
    add hl,hl
    add hl,hl
    push hl
    add hl,hl
    ld a,l
    out ($99),a
    ld a,h
IFDEF GNG_CELL_SPLIT
    push af
    ld a,($e760)
    or a
    jr z,cell_legacy
    inc e
    inc e
    ld a,(de)
    or $80
    ld (de),a
    dec e
    dec e
    pop af
    or 4
    jr cell_address
cell_legacy:
    pop af
cell_address:
ENDIF
    or $40
    out ($99),a
    ld hl,temp
    ld b,16
IFDEF GNG_SPRITE_BURSTS
    rept 16
    outi
    endr
ELSE
    otir
ENDIF
IFDEF GNG_CELL_SPLIT
    ld a,($e760)
    or a
    jr z,blank_cell
    xor a
    jr colour_tail
blank_cell:
ENDIF
    xor a
    ld b,16
blank:
IFDEF GNG_SPRITE_BURSTS
    ld hl,zero_mask
    rept 16
    outi
    endr
ELSE
    out ($98),a
    djnz blank
ENDIF
colour_tail:
IFDEF GNG_SPRITE_STAGE
    call colour_page
ELSE
    call page
ENDIF
    pop hl
    ld a,l
    out ($99),a
    ld a,h
    add a,$5c
    out ($99),a
    pop hl
    ; A clipped player can use the live-cell fallback. Strip accent
    ; nibbles so they cannot enable EC or CC on the V9938.
IFDEF GNG_SPRITE_BURSTS
live_ink:
    rept 16
    ld a,(hl)
    inc l
    and 15
    out ($98),a
    endr
ELSE
    ld b,16
live_ink:
    ld a,(hl)
    inc hl
    and 15
    out ($98),a
    djnz live_ink
ENDIF
IFDEF GNG_SPRITE_STAGE
    jp source_page
ELSE
    ret
ENDIF

IFDEF GNG_SPRITE_STAGE
; Stage bank 0 uses the original tables; stage bank 1 uses C000/DC00.
; Keep the active bank unchanged until the SAT and its dependent data are
; complete. Each buffer has its own resident player-pose key.
stage_bank:
    ld a,($e760)
    or a
    ret z
    ld a,(stage_active)
    and 1
    xor 1
    ret
get_cached:
    call stage_bank
    or a
    ld a,(cached)
    ret z
    ld a,(cached_alt)
    ret
set_cached:
    push af
    call stage_bank
    or a
    jr nz,cache_alternate
    pop af
    ld (cached),a
    ret
cache_alternate:
    pop af
    ld (cached_alt),a
    ret
primary_tables:
    xor a
    ld (stage_active),a
    out ($99),a
    ld a,$8b
    out ($99),a
    ld a,$3f
    out ($99),a
    ld a,$85
    out ($99),a
    ret
ENDIF

IFDEF GNG_CELL_SPLIT
; Upper 32 slots are reserved for single-column cells. Their right halves
; are initialized once per SCREEN5 entry; player and merged lance keep
; using the original lower 32 slots.
split_init:
    ld a,(split_ready)
    or a
    ret nz
    call patterns
    xor a
    out ($99),a
    ld a,$44
    out ($99),a
    ld hl,$0400
    xor a
split_zero:
    out ($98),a
    dec hl
    ld a,h
    or l
    ld a,0
    jr nz,split_zero
    call page
    inc a
    ld (split_ready),a
    ret
ENDIF
IFDEF GNG_SPRITE_BURSTS
zero_mask: defs 16,0
ENDIF
IFDEF GNG_PLAYER_STAGE
; The dedicated player banks start at pattern 128 and 192. Object cells
; keep using patterns 0..127. R14 is reset to zero before the SAT read.
read_player_bank:
    xor a
    call page
    ld a,2
    out ($99),a
    ld a,$1e
    out ($99),a
    nop
    nop
    in a,($98)
    and $c0
    bit 7,a
    ret nz
    xor a
    ret

; The painter may use the SAT shadow as scratch, so inspect the actual
; published pattern index rather than FB02. Preserve descriptor registers.
choose_player_bank:
    push bc
    ld a,($e760)
    or a
    jr z,legacy_player_bank
    ld a,(player_stage)
    bit 1,a
    jr nz,player_bank_ready
    call $87c0
    ld b,a
    ld a,(player_stage)
    and $c0
    jr nz,known_player_bank
    call read_player_bank
    jr z,first_player_bank
known_player_bank:
    ld c,a
    ld a,(cached)
    cp b
    ld a,c
    jr z,set_player_bank
    xor $40
    jr set_player_bank
first_player_bank:
    ld a,$ff
    ld (cached),a
    ld a,$80
    jr set_player_bank
legacy_player_bank:
    ld a,(player_stage)
    and $c0
    jr z,legacy_pattern_ready
    ld a,$ff
    ld (cached),a
legacy_pattern_ready:
    xor a
IFDEF GNG_PLAYER_DOUBLE_CACHE
    ld (player_stage),a
    jr player_bank_ready
ENDIF
set_player_bank:
IFDEF GNG_PLAYER_DOUBLE_CACHE
    ld c,a
    ld a,(player_stage)
    and $30
    or c
ENDIF
    ld (player_stage),a
player_bank_ready:
    pop bc
    ret

; Called while CE is active, before the painter (no SAT, colours, or
; cached-key write). The raw player prefix and pose directory are the
; same ones used by game_sat. Casting uses the ordinary upload path.
prewarm_entry:
    call prewarm_player
    ; The wrapper lives in bank33's upper window. Restore that physical
    ; bank after reading a pose payload, before returning to the wrapper.
    ld a,67
    ld ($7800),a
    ret
prewarm_player:
    ld a,($c031)
    dec a
    ret z
    ld a,($c200)
    cp $d0
    ret z
    call $87c0
    ld b,a
    ld a,(cached)
    cp b
    ret z
    ld l,b
    ld h,0
    add hl,hl
    add hl,hl
    ld de,$8800
    add hl,de
    ld a,(hl)
    or a
    ret z
    ld ($7800),a
    inc hl
    ld a,(hl)
    inc hl
    ld h,(hl)
    ld l,a
    ld a,($c202)
    cp (hl)
    ret nz
    inc hl
    ld a,(hl)
    or a
    ret z
    cp 17
    ret nc
    ld e,a
    add a,a
    ld c,a
    ld b,0
    inc hl
    add hl,bc
    sla e
    sla e
    ; Select the nonvisible player bank, leaving the active SAT intact.
    ld a,(player_stage)
    and $c0
    jr nz,select_other_player
    call read_player_bank
    jr nz,select_other_player
    ld a,$c0
select_other_player:
    xor $40
IFDEF GNG_PLAYER_DOUBLE_CACHE
    ld c,a
    ld a,(player_stage)
    and $30
    or c
ENDIF
    ld (player_stage),a
IFDEF GNG_PLAYER_DOUBLE_CACHE
    call player_mask_cached
    jr z,prewarm_done
ENDIF
    call player_masks
prewarm_done:
    xor a
    call page
    ld a,(player_stage)
    or 2
    ld (player_stage),a
    ret
ENDIF
IFDEF GNG_PLAYER_DOUBLE_CACHE
; Each dedicated bank has at least two unused slots. Its final byte is a
; pose key; bits 4/5 of player_stage validate those immutable ROM poses.
; SCREEN5 entry and legacy rendering clear the validity bits.
player_mask_cached:
    push bc
    ld a,(player_stage)
    bit 7,a
    jr z,player_mask_miss
    bit 6,a
    jr nz,check_second_marker
    bit 4,a
    jr z,player_mask_miss
    jr read_player_marker
check_second_marker:
    bit 5,a
    jr z,player_mask_miss
read_player_marker:
    call $87c0
    ld b,a
    call patterns
    ld a,$ff
    out ($99),a
    ld a,(player_stage)
    bit 6,a
    ld a,5
    jr z,read_marker_address
    ld a,7
read_marker_address:
    out ($99),a
    nop
    nop
    in a,($98)
    cp b
    pop bc
    ret
player_mask_miss:
    ld a,1
    or a
    pop bc
    ret

remember_player_mask:
    ld a,(player_stage)
    bit 7,a
    ret z
    call $87c0
    ld b,a
    ld a,$ff
    out ($99),a
    ld a,(player_stage)
    bit 6,a
    jr nz,remember_second
    ld a,$45
    out ($99),a
    ld a,b
    out ($98),a
    ld a,(player_stage)
    or $10
    jr set_marker_valid
remember_second:
    ld a,$47
    out ($99),a
    ld a,b
    out ($98),a
    ld a,(player_stage)
    or $20
set_marker_valid:
    ld (player_stage),a
    ret
ENDIF
