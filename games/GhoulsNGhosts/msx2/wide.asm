; Bank 32, first ASCII8 window. The second window selects one of the
; two packed 256-tile sets for the zone. Interrupts are already disabled.
org $8000
wide_start:
defc dirty=$e704
defc oldx=$e705
defc oldy=$e706
defc zone=$e74b
defc page=$e74c
defc target=$e74d
defc left=$e74f
defc dx=$e761
defc dy=$e762
defc row=$e763
defc column=$e764
defc force=$e765
defc xedge=$e766
defc yedge=$e767
defc lastbank=$e768
defc source=$e769
defc command=$e790
IFDEF GNG_WIDE_ASYNC
defc pending_copy=$e76a
IFDEF GNG_WIDE_MULTI
defc xlimit=$e76b
defc ylimit=$e76c
ENDIF
IFDEF GNG_WIDE_DEFER
defc published_x=$e76d
defc published_y=$e76e
defc sprite_y_delta=$e778
ENDIF
ENDIF

    ld a,(zone)
    or a
    jp z,legacy
IFDEF GNG_WIDE_ASYNC
IFDEF GNG_WIDE_DEFER
    ld a,(pending_copy)
    cp 2
    jr nz,start_wide
    ld a,(page)
    or a
    jp nz,pending_service
    call select_status2
    call wait_ce
start_wide:
ENDIF
    xor a
    ld (pending_copy),a
ENDIF
    ld a,($c03b)
    and 7
IFDEF GNG_WIDE_DEFER
    ld (sprite_y_delta),a
ENDIF
    out ($99),a
    ld a,$97
    out ($99),a
    ld a,($c037)
    and 7
    ld ($e777),a
    out ($99),a
    ld a,$92
    out ($99),a
    ld a,($c037)
    and $f8
    ld b,a
    ld a,(oldx)
    ld c,a
    ld a,b
    ld (oldx),a
    sub c
    ld (dx),a
    ld a,($c03b)
    and $f8
    cp 224
    jr c,normalized
    sub 224
normalized:
    ld b,a
    ld a,(oldy)
    ld c,a
    ld a,b
    ld (oldy),a
    sub c
IFDEF GNG_WIDE_MULTI
    jr nc,positive_dy
    cp 144
    jr nc,vertical
    sub 32
    jr vertical
positive_dy:
    cp 113
    jr c,vertical
    add a,32
ELSE
    cp 216
    jr nz,not_up
    ld a,-8
not_up:
    cp 40
    jr nz,vertical
    ld a,b
    or a
    ld a,40
    jr nz,vertical
    ld a,8
ENDIF
vertical:
    ld (dy),a
    ld c,a
    ld a,(dx)
    or c
    ld c,a
    ld a,(page)
    or a
    jr z,first
    ld (target),a
    ld a,c
    or a
    jr nz,scroll
    ld a,(dirty)
    or a
    ret z
    ld a,255
    ld (xedge),a
    ld (yedge),a
    xor a
    ld (force),a
    jr render
first:
    ; Select 64K DRAM chips before uploading the first hidden page.
    ; R8.VR=0 aliases the bitmap with the SAT and sprite patterns.
    ld a,$28
    out ($99),a
    ld a,$88
    out ($99),a
    ld a,2
    ld (target),a
redraw:
    ld a,1
    ld (force),a
    jr render
scroll:
    ld a,(page)
    xor 1
    ld (target),a
    call overlap
    jr c,redraw
    xor a
    ld (force),a
render:
    xor a
    ld (dirty),a
    ld (row),a
    ld (lastbank),a
    ld a,(zone)
    add a,a
    add a,64
    ld (source),a
    ld a,(oldx)
    rrca
    rrca
    rrca
    ld (left),a
    ld a,(oldy)
    ld l,a
    ld h,0
    add hl,hl
    add hl,hl
    add hl,hl
    ld a,h
    add a,$e0
    ld h,a
    ld a,(left)
    or l
    ld l,a
IFDEF GNG_WIDE_ASYNC
    ld a,(pending_copy)
    or a
    call nz,render_exposed
IFDEF GNG_WIDE_DEFER
    ret c
ENDIF
ENDIF
next_row:
    push hl
    ld a,(target)
    add a,a
    ld b,a
    ld a,(row)
    rlca
    and 1
    or b
    call set14
    xor a
    ld (column),a
    ld a,(row)
    ld b,a
    ld a,(yedge)
    cp b
    jr z,all
    ld a,(force)
    or a
    jr nz,all
    ld a,(xedge)
    jr walk
all:
    ld a,254
walk:
    ld c,a
    ld b,32
IFDEF GNG_WIDE_WALK_FAST
    set 5,l
ENDIF
next_tile:
IFNDEF GNG_WIDE_WALK_FAST
    set 5,l
ENDIF
    ld a,(hl)
    bit 7,a
    jr nz,paint
    bit 0,c
    jr nz,skip
    ld a,c
    cp 254
    jr z,paint
IFDEF GNG_WIDE_WALK_FAST
    ld a,32
    sub b
    rlca
    rlca
    rlca
ELSE
    ld a,(column)
ENDIF
    cp c
    jr nz,skip
paint:
    res 7,(hl)
    ld a,(hl)
    res 5,l
    push hl
    push bc
IFDEF GNG_WIDE_WALK_FAST
    push af
    ld a,32
    sub b
    rlca
    rlca
    rlca
    ld (column),a
    pop af
ENDIF
    call tile
    pop bc
    pop hl
IFDEF GNG_WIDE_WALK_FAST
    set 5,l
ENDIF
skip:
IFDEF GNG_WIDE_WALK_FAST
    inc l
    bit 5,l
    jr nz,walk_next
    ld a,l
    sub 32
    ld l,a
walk_next:
ELSE
    res 5,l
    inc l
    res 5,l
    ld a,(column)
    add a,8
    ld (column),a
ENDIF
    djnz next_tile
    pop hl
    ld a,l
    add a,64
    ld l,a
    jr nc,no_wrap
    inc h
    ld a,h
    cp $e7
    jr c,no_wrap
    ld h,$e0
no_wrap:
    ld a,(row)
    add a,8
    ld (row),a
    cp 200
IFDEF GNG_WIDE_WALK_FAST
    jp nz,next_row
ELSE
    jr nz,next_row
ENDIF
    xor a
    call set14
    ld a,(page)
    or a
    jr nz,flip
    ld a,6
    out ($99),a
    ld a,$80
    out ($99),a
flip:
IFDEF GNG_WIDE_DEFER
    ld a,(oldx)
    ld (published_x),a
    ld a,(oldy)
    ld (published_y),a
ENDIF
    ld a,(target)
    ld (page),a
    rrca
    rrca
    rrca
    or 31
    out ($99),a
    ld a,$82
    out ($99),a
    ret
set14:
    out ($99),a
    ld a,$8e
    out ($99),a
    ret
tile:
    ld c,a
    and 1
    ld b,a
    ld a,(source)
    or b
    ld b,a
    ld a,(lastbank)
    cp b
    jr z,mapped
    ld a,b
    ld ($7800),a
    ld (lastbank),a
mapped:
    ld a,(hl)
    rrca
    rrca
    rrca
    ld h,a
    and $e0
    ld l,a
    ld a,h
    and 31
    or $a0
    ld h,a
    ld a,(column)
    rrca
    ld e,a
    ld a,(row)
    rrca
    and $3f
    or $40
    ld d,a
    ld a,c
    and 14
    jr nz,special
    ld bc,$2098
fast_line:
    ld a,e
    out ($99),a
    ld a,d
    out ($99),a
    rept 4
    outi
    endr
IFDEF GNG_WIDE_TILE_PAIR_LINES
    ; The two scanlines share their high address byte. E stays in the
    ; lower half, avoiding a toggle and test on each transferred line.
    ld a,e
    or $80
    out ($99),a
    ld a,d
    out ($99),a
    rept 4
    outi
    endr
ELSE
    ld a,e
    xor $80
    ld e,a
    bit 7,e
    jr nz,fast_line
ENDIF
    inc d
    ld a,b
    or a
    jr nz,fast_line
    ret
special:
IFDEF GNG_WIDE_TILE_FAST
    ; Palette selection is constant for all eight scanlines of a tile.
    push iy
    push de
    ld a,$90
    bit 3,c
    jr z,tile_palette_ready
    ld a,(zone)
    add a,$60
    ld e,a
    ld d,$87
    ld a,(de)
tile_palette_ready:
    ld iyh,a
    pop de
ENDIF
    ld b,8
    bit 2,c
    jr z,slow_line
    ld a,l
    add a,28
    ld l,a
slow_line:
    ld a,e
    out ($99),a
    ld a,d
    out ($99),a
    push bc
    push de
    push hl
IFDEF GNG_WIDE_TILE_FAST
    ld d,iyh
ELSE
    ld a,(zone)
    add a,$60
    ld e,a
    ld d,$87
    ld a,(de)
    bit 3,c
    jr nz,alt
    ld a,$90
alt:
    ld d,a
ENDIF
IFNDEF GNG_WIDE_TILE_FAST
    ld b,4
ENDIF
    bit 1,c
    jr z,forward
    inc l
    inc l
    inc l
backward:
IFDEF GNG_WIDE_TILE_FAST
    rept 4
ENDIF
    ld a,(hl)
    rlca
    rlca
    rlca
    rlca
    ld e,a
    ld a,(de)
    out ($98),a
    dec l
IFDEF GNG_WIDE_TILE_FAST
    endr
ELSE
    djnz backward
ENDIF
    jr finish_line
forward:
IFDEF GNG_WIDE_TILE_FAST
    rept 4
ENDIF
    ld e,(hl)
    ld a,(de)
    out ($98),a
    inc l
IFDEF GNG_WIDE_TILE_FAST
    endr
ELSE
    djnz forward
ENDIF
finish_line:
    pop hl
    pop de
    pop bc
    ld a,4
    bit 2,c
    jr z,down
    neg
down:
    add a,l
    ld l,a
    ld a,e
    add a,128
    ld e,a
    jr nc,same
    inc d
same:
    djnz slow_line
IFDEF GNG_WIDE_TILE_FAST
    pop iy
ENDIF
    ret

; Shift the overlapping rectangle to the hidden page. Only the newly
; exposed strip(s) and SMS writes need CPU transfers on the next pass.
overlap:
    ld hl,params
    ld de,command
    ld bc,15
    ldir
    ld a,(page)
    ld (command+3),a
    xor 1
    ld (command+7),a
    ld a,255
    ld (xedge),a
    ld (yedge),a
    ld a,(dx)
    or a
    jr z,vertical_move
IFDEF GNG_WIDE_MULTI
    jp m,multi_right
    ld (command),a
    neg
    ld (xedge),a
    ld l,a
    ld h,0
    ld (command+8),hl
    ld a,248
    ld (xlimit),a
    jr vertical_move
multi_right:
    neg
    ld (command+4),a
    ld b,a
    xor a
    ld (xedge),a
    ld a,b
    sub 8
    ld (xlimit),a
    ld a,b
    neg
    ld l,a
    ld h,0
    ld (command+8),hl
ELSE
    ld hl,248
    ld (command+8),hl
    cp 8
    jr nz,right
    ld (command),a
    ld a,248
    ld (xedge),a
    jr vertical_move
right:
    cp -8
    jr nz,large_move
    ld a,8
    ld (command+4),a
    xor a
    ld (xedge),a
ENDIF
vertical_move:
    ld a,(dy)
    or a
    jr z,copy
IFDEF GNG_WIDE_MULTI
    jp m,multi_up
    ld (command+2),a
    ld b,a
    ld a,200
    sub b
    ld (yedge),a
    ld l,a
    ld h,0
    ld (command+10),hl
    ld a,192
    ld (ylimit),a
    jr copy
multi_up:
    neg
    ld (command+6),a
    ld b,a
    xor a
    ld (yedge),a
    ld a,b
    sub 8
    ld (ylimit),a
    ld a,200
    sub b
    ld l,a
    ld h,0
    ld (command+10),hl
ELSE
    ld hl,192
    ld (command+10),hl
    cp 8
    jr nz,up
    ld (command+2),a
    ld a,192
    ld (yedge),a
    jr copy
up:
    cp -8
    jr nz,large_move
    ld a,8
    ld (command+6),a
    xor a
    ld (yedge),a
ENDIF
copy:
    ld a,32
    out ($99),a
    ld a,$91
    out ($99),a
    ld hl,command
    ld bc,$0f9b
    otir
IFDEF GNG_WIDE_ASYNC
    ld a,1
    ld (pending_copy),a
    or a
    ret
ENDIF
    ld a,2
    out ($99),a
    ld a,$8f
    out ($99),a
wait_ce:
    in a,($99)
    rra
    jr c,wait_ce
    xor a
    out ($99),a
    ld a,$8f
    out ($99),a
    ret
large_move:
    scf
    ret
params:
    defw 0,0,0,0,256,200
    defb 0,0,$d0
legacy:
    ld a,($c03b)
    and 7
    out ($99),a
    ld a,$97
    out ($99),a
    ld a,($c037)
    and 7

    ld ($e777),a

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

IFDEF GNG_WIDE_ASYNC
; The HMMM covers only the overlap of the two viewports. The newly
; exposed column/row is disjoint from its destination. Paint it while
; CE is active, then fence and handle the remaining dirty interior tiles.
; All coordinates and names come from the general circular PNT.
render_exposed:
    push hl
    ld a,(xedge)
    cp 255
    jr z,exposed_row
    ld (column),a
IFDEF GNG_WIDE_MULTI
exposed_column_begin:
    pop hl
    push hl
    ld a,(column)
ENDIF
    rrca
    rrca
    rrca
    add a,l
    and 31
    ld b,a
    ld a,l
    and $c0
    or b
    ld l,a
    xor a
    ld (row),a
exposed_column_loop:
    call exposed_tile
    ld a,l
    add a,64
    ld l,a
    jr nc,exposed_row_wrap
    inc h
    ld a,h
    cp $e7
    jr c,exposed_row_wrap
    ld h,$e0
exposed_row_wrap:
    ld a,(row)
    add a,8
    ld (row),a
    cp 200
    jr nz,exposed_column_loop
IFDEF GNG_WIDE_MULTI
    ld a,(column)
    ld b,a
    ld a,(xlimit)
    cp b
    jr z,exposed_row
    ld a,b
    add a,8
    ld (column),a
    jr exposed_column_begin
ENDIF
exposed_row:
    pop hl
    push hl
    ld a,(yedge)
    cp 255
    jr z,exposed_fence
    ld (row),a
IFDEF GNG_WIDE_MULTI
exposed_row_begin:
    pop hl
    push hl
    ld a,(row)
    ld e,a
    ld d,0
    rept 3
    sla e
    rl d
    endr
    add hl,de
    ld a,h
ELSE
    or a
    jr z,exposed_row_start
    ld a,h
    add a,6
ENDIF
    cp $e7
    jr c,exposed_row_address
    sub 7
exposed_row_address:
    ld h,a
exposed_row_start:
    xor a
    ld (column),a
exposed_row_loop:
    ld a,(xedge)
    ld b,a
    ld a,(column)
    cp b
IFDEF GNG_WIDE_MULTI
    jr c,paint_exposed_row
    ld b,a
    ld a,(xlimit)
    cp b
    jr nc,skip_exposed_row
paint_exposed_row:
    call exposed_tile
skip_exposed_row:
ELSE
    call nz,exposed_tile
ENDIF
    inc l
    res 5,l
    ld a,(column)
    add a,8
    ld (column),a
    jr nz,exposed_row_loop
IFDEF GNG_WIDE_MULTI
    ld a,(row)
    ld b,a
    ld a,(ylimit)
    cp b
    jr z,exposed_fence
    ld a,b
    add a,8
    ld (row),a
    jr exposed_row_begin
ENDIF
exposed_fence:
IFDEF GNG_WIDE_DEFER
    ; Scan only the remaining visible names, which the HMMM would copy.
    ; If the exposed writes cleared every dirty bit, this page is an
    ; immutable complete snapshot apart from the autonomous copy.
    pop hl
    push hl
IFDEF GNG_WIDE_DIRTY_QUEUE
    call plan_dirty_queue
ELSE
    call has_dirty_interior
ENDIF
    jr c,exposed_sync
    call select_status2
    in a,($99)
    rra
IFDEF GNG_WIDE_REPLAY_QUOTA
    jr c,keep_pending
    ld a,(queue_count)
    or a
    jr z,exposed_sync
keep_pending:
ELSE
    jr nc,exposed_sync
ENDIF
    xor a
    out ($99),a
    ld a,$8f
    out ($99),a
    ld a,($c037)
    and 7
    ld (xlimit),a
    ld a,($c03b)
    and 7
    ld (ylimit),a
    ld a,2
    ld (pending_copy),a
defer_copy:
    xor a
    call set14
    call update_sprite_delta
    pop hl
    scf
    ret
exposed_sync:
ENDIF
    ld a,2
    out ($99),a
    ld a,$8f
    out ($99),a
    call wait_ce
IFDEF GNG_WIDE_DIRTY_QUEUE
    call drain_dirty_queue
ENDIF
    xor a
    ld (row),a
    ld (pending_copy),a
    dec a
    ld (xedge),a
    ld (yedge),a
    pop hl
    or a
    ret
exposed_tile:
    push hl
    ld a,(target)
    add a,a
    ld b,a
    ld a,(row)
    rlca
    and 1
    or b
    call set14
    set 5,l
    ld a,(hl)
    res 7,(hl)
    res 5,l
    call tile
    pop hl
    ret
ENDIF

IFDEF GNG_WIDE_DEFER
; HL points to the first name in the planned viewport. Exposed tiles
; already consumed their dirty flags. A dirty overlapping cell requires
; the synchronous fallback; no unrecorded write is published.
IFNDEF GNG_WIDE_REPLAY_QUOTA
has_dirty_interior:
    ld b,25
dirty_row:
    push hl
    set 5,l
    ld c,32
dirty_column:
    bit 7,(hl)
    jr nz,dirty_found
    res 5,l
    inc l
    res 5,l
    set 5,l
    dec c
    jr nz,dirty_column
    pop hl
    ld a,l
    add a,64
    ld l,a
    jr nc,dirty_wrap
    inc h
    ld a,h
    cp $e7
    jr c,dirty_wrap
    ld h,$e0
dirty_wrap:
    djnz dirty_row
    or a
    ret
dirty_found:
    pop hl
    scf
    ret
ENDIF
select_status2:
    ld a,2
    out ($99),a
    ld a,$8f
    out ($99),a
    ret
pending_service:
    call select_status2
    in a,($99)
    and 1
    ld b,a
    xor a
    out ($99),a
    ld a,$8f
    out ($99),a
    ld a,b
    or a
    jr nz,update_sprite_delta
    ; CE complete, the hidden page is the previously prepared snapshot.
IFDEF GNG_WIDE_DIRTY_QUEUE
IFDEF GNG_WIDE_REPLAY_QUOTA
    call drain_dirty_slice
    push af
    xor a
    call set14
    pop af
    jp nz,update_sprite_delta
ELSE
    call drain_dirty_queue
    xor a
    call set14
ENDIF
ENDIF
    xor a
    ld (pending_copy),a
    ld a,(xlimit)
    out ($99),a
    ld a,$92
    out ($99),a
    ld a,(ylimit)
    out ($99),a
    ld a,$97
    out ($99),a
    call flip
update_sprite_delta:
    ld a,($c037)
    ld hl,published_x
    sub (hl)
    ld ($e777),a
    ld a,($c03b)
    cp 224
    jr c,delta_normalized
    sub 224
delta_normalized:
    ld hl,published_y
    sub (hl)
    jr nc,delta_positive
    cp 144
    jr nc,delta_ready
    sub 32
    jr delta_ready
delta_positive:
    cp 113
    jr c,delta_ready
    add a,32
delta_ready:
    ld (sprite_y_delta),a
    ret
ENDIF

IFDEF GNG_WIDE_DIRTY_QUEUE
wide_main_end:
; Physical64 no longer executes the player directory/renderer, which
; resides in physical65. Keep the palette tables at 8600/8700/9000 intact.
defs $800-(wide_main_end-wide_start)
; A bounded immutable tile job in wide-only VRAM page 1. Each four-byte
; descriptor holds tile ID, flags, destination X and Y. Clear dirty bits
; when recording, not when replaying: later PNT writes remain dirty.
; E766/E767 are free after the exposed edges were handled.
defc queue_count=$e766
defc queue_cursor=$e767

generic_queue_page:
    ld a,2
    jp set14
plan_dirty_queue:
    push hl
    xor a
    ld (queue_count),a
IFDEF GNG_WIDE_REPLAY_QUOTA
    ld (queue_cursor),a
ENDIF
    ld (row),a
    call generic_queue_page
    xor a
    out ($99),a
    ld a,$40
    out ($99),a
plan_row:
    push hl
IFDEF GNG_WIDE_PLAN_FAST
    set 5,l
ELSE
    xor a
    ld (column),a
ENDIF
    ld c,32
plan_column:
IFNDEF GNG_WIDE_PLAN_FAST
    set 5,l
ENDIF
    bit 7,(hl)
    jr z,plan_advance
    ld a,(queue_count)
    cp 128
    jr nc,queue_overflow
    inc a
    ld (queue_count),a
    ld a,(hl)
    and 127
    res 7,(hl)
    ld b,a
    res 5,l
    ld a,(hl)
    out ($98),a
    ld a,b
    out ($98),a
IFDEF GNG_WIDE_PLAN_FAST
    ; Remaining columns encode the destination X without maintaining a
    ; second RAM counter for the much more common clean-cell path.
    ld a,32
    sub c
    rlca
    rlca
    rlca
    set 5,l
ELSE
    ld a,(column)
ENDIF
    out ($98),a
    ld a,(row)
    out ($98),a
plan_advance:
IFDEF GNG_WIDE_PLAN_FAST
    inc l
    bit 5,l
    jr nz,plan_next
    ld a,l
    sub 32
    ld l,a
plan_next:
ELSE
    res 5,l
    inc l
    res 5,l
    ld a,(column)
    add a,8
    ld (column),a
ENDIF
    dec c
    jr nz,plan_column
    pop hl
    ld a,l
    add a,64
    ld l,a
    jr nc,plan_wrapped
    inc h
    ld a,h
    cp $e7
    jr c,plan_wrapped
    ld h,$e0
plan_wrapped:
    ld a,(row)
    add a,8
    ld (row),a
    cp 200
    jr nz,plan_row
    pop hl
    or a
    ret
queue_overflow:
    pop hl
    pop hl
    scf
    ret

; The source descriptor stream is read in chunks of eight into FB80..
; FB9F, which is scratch only during this callback. Tiles are written
; after CE completes; new dirty cells are not consumed by this replay.
drain_dirty_queue:
IFDEF GNG_WIDE_REPLAY_QUOTA
    call drain_dirty_slice
    jr nz,drain_dirty_queue
    ret
; Each invocation handles at most one chunk, keeping the cursor across
; VBlank callbacks. The bank mapping is owned by individual callbacks.
drain_dirty_slice:
IF GNG_WIDE_REPLAY_QUOTA > 8
    ; A larger per-callback budget may consume several eight-record
    ; scratch chunks. Stop as soon as the immutable job is complete.
    rept GNG_WIDE_REPLAY_QUOTA/8-1
    call drain_chunk
    ret z
    endr
drain_chunk:
ENDIF
ELSE
    ld a,(queue_count)
    or a
    ret z
    xor a
    ld (queue_cursor),a
ENDIF
IFDEF GNG_WIDE_REPLAY_QUOTA
    xor a
ENDIF
    ld (lastbank),a
    ld a,(zone)
    add a,a
    add a,64
    ld (source),a
defc VDPJ_COUNT=queue_count
defc VDPJ_CURSOR=queue_cursor
IFDEF GNG_WIDE_REPLAY_QUOTA
IF GNG_WIDE_REPLAY_QUOTA > 8
defc VDPJ_CHUNK=8
ELSE
defc VDPJ_CHUNK=GNG_WIDE_REPLAY_QUOTA
ENDIF
ELSE
defc VDPJ_CHUNK=8
ENDIF
defc VDPJ_SET_PAGE=generic_queue_page
defc VDPJ_SCRATCH=$fb80
next_chunk:
    include "src/backend/msx2/vdp_vram_job_read.inc"
replay_tile:
    push bc
    push hl
    inc hl
    ld a,(hl)
    push af
    inc hl
    ld a,(hl)
    ld (column),a
    inc hl
    ld a,(hl)
    ld (row),a
    ld a,(target)
    add a,a
    ld b,a
    ld a,(row)
    rlca
    and 1
    or b
    call set14
    pop af
    pop hl
    push hl
    call tile
    pop hl
    rept 4
    inc hl
    endr
    pop bc
    djnz replay_tile
IFDEF GNG_WIDE_REPLAY_QUOTA
    ld a,(queue_cursor)
    ld hl,queue_count
    cp (hl)
    ret
ELSE
    jr next_chunk
ENDIF
ENDIF
