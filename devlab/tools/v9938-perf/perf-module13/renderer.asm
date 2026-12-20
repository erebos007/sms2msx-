; Runtime exact opaque rectangle recipes, even X, signed origins.
; Work area is private foreground RAM. ISR preserves AF/BC/DE/HL and
; never touches IX or these buffers. All recipes immutable until publication.

; A * 25 -> HL
mul25:
    ld l,a
    ld h,0
    add hl,hl
    add hl,hl
    add hl,hl
    ld d,h
    ld e,l
    add hl,hl
    add hl,de
    ld e,a
    ld d,0
    add hl,de
    ret
cell_ptr:
    call mul25
    ld de,TILERECS
    add hl,de
    ret
 ; API: initialize two invalid page snapshots. No VDP I/O.
renderer_init:
    xor a
    ld (VALID),a
    ld (VALID+1),a
    ret
; A=page (0/1), invalidate before external writes. Clobbers DE/HL.
renderer_invalidate:
    ld e,a
    ld d,0
    ld hl,VALID
    add hl,de
    ld (hl),0
    ret
; A=page, HL=27 stable input bytes, B=threshold (0=always full).
; Copies input into private storage; returns A=1 or 16 recipe slots.
renderer_begin:
    ld (RENDERPAGE),a
    ld a,b
    ld (POLICY),a
    ld de,PRIVATE_RAW
    ld bc,27
    ldir
    ld hl,PRIVATE_RAW
    ld (RAWPTR),hl
    ld a,(POLICY)
    or a
    jr nz,adaptive_begin
    ld a,1
    ld (FULLFLAG),a
    ld a,16
    ld (MISSES),a
    call full_recipe
    ld a,1
    ret
adaptive_begin:
    ; One signed clip against the screen, reused by every tile.
    call full_recipe
    call footprint_admit
    ld a,(FULLFLAG)
    or a
    jr z,partial_begin
    ld a,1
    ret
partial_begin:
    xor a
    ld (BUILDINDEX),a
build_tiles:
    ld a,(BUILDINDEX)
    ld e,a
    ld d,0
    ld hl,MASK
    add hl,de
    ld a,(hl)
    or a
    jr z,tile_built
    ld a,(BUILDINDEX)
    call cell_ptr
    ld (RECBASE),hl
    inc hl
    ld (OUTPTR),hl
    ld a,(BUILDINDEX)
    and 3
    rrca
    rrca
    ld l,a
    ld h,0
    ld (BX0),hl
    ld de,64
    add hl,de
    ld (BX1),hl
    ld a,(BUILDINDEX)
    rrca
    rrca
    and 3
    ld e,a
    ld d,0
    ld hl,0
    or a
    jr z,y_ready
    ld b,a
    ld de,53
y_mul:
    add hl,de
    djnz y_mul
y_ready:
    ld (BY0),hl
    ld de,53
    add hl,de
    ld (BY1),hl
    call build_tile_fast
tile_built:
    ld hl,BUILDINDEX
    inc (hl)
    ld a,(hl)
    cp 16
    jr nz,build_tiles
    ld a,16
    ret
full_recipe:
    ld hl,FULLREC
    ld (RECBASE),hl
    inc hl
    ld (OUTPTR),hl
    ld hl,0
    ld (BX0),hl
    ld (BY0),hl
    ld hl,256
    ld (BX1),hl
    ld hl,212
    ld (BY1),hl
    jp build_recipe

build_recipe:
    ld hl,(RECBASE)
    ld (hl),0
    ; First operation restores the entire cell/background.
    ld hl,(BX0)
    ld (CLIPX),hl
    ld de,(BX1)
    ex de,hl
    or a
    sbc hl,de
    ld (CLIPW),hl
    ld hl,(BY0)
    ld (CLIPY),hl
    ld de,(BY1)
    ex de,hl
    or a
    sbc hl,de
    ld (CLIPH),hl
    ld a,17
    call append_rect
    ld ix,(RAWPTR)
    ld b,3
object_loop:
    push bc
    ld l,(ix+0)
    ld h,(ix+1)
    ld e,(ix+4)
    ld d,(ix+5)
    ld bc,(BX0)
    push hl
    ld hl,(BX1)
    ld (AXMAX),hl
    pop hl
    call clip_axis
    jr c,object_next
    ld (CLIPX),hl
    ld (CLIPW),de
    ld l,(ix+2)
    ld h,(ix+3)
    ld e,(ix+6)
    ld d,(ix+7)
    ld bc,(BY0)
    push hl
    ld hl,(BY1)
    ld (AXMAX),hl
    pop hl
    call clip_axis
    jr c,object_next
    ld (CLIPY),hl
    ld (CLIPH),de
    ld a,(ix+8)
    call append_rect
object_next:
    ld de,9
    add ix,de
    pop bc
    djnz object_loop
    ret

; Clip preclipped screen objects in byte-pair X units (0..128),
; and unsigned Y (0..212). No per-tile signed 16-bit clipping.
build_tile_fast:
    ld hl,(RECBASE)
    ld (hl),0
    ld hl,(BX0)
    ld (CLIPX),hl
    ld a,l
    srl a
    ld (XLO),a
    add a,32
    ld (XHI),a
    ld hl,64
    ld (CLIPW),hl
    ld hl,(BY0)
    ld (CLIPY),hl
    ld a,l
    ld (YLO),a
    add a,53
    ld (YHI),a
    ld hl,53
    ld (CLIPH),hl
    ld a,17
    call append_rect
    ld a,(FULLREC)
    dec a
    ret z
    ld b,a
    ld ix,FULLREC+7
fast_loop:
    push bc
    ld a,(ix+0)
    srl a
    ld e,a
    ld l,(ix+2)
    ld h,(ix+3)
    srl h
    rr l
    add a,l
    ld d,a
    ld a,(XLO)
    ld b,a
    ld a,(XHI)
    ld c,a
    ld a,e
    call clip_unsigned
    jr c,fast_next
    add a,a
    ld (CLIPX),a
    ld a,e
    add a,a
    ld (CLIPW),a
    ld a,(ix+1)
    ld e,a
    add a,(ix+4)
    ld d,a
    ld a,(YLO)
    ld b,a
    ld a,(YHI)
    ld c,a
    ld a,e
    call clip_unsigned
    jr c,fast_next
    ld (CLIPY),a
    ld a,e
    ld (CLIPH),a
    ld a,(ix+5)
    call append_rect
fast_next:
    ld de,6
    add ix,de
    pop bc
    djnz fast_loop
    ret

; A=start, D=end, B=lower, C=upper. Return A=max(start,lower),
; E=min(end,upper)-A. Carry indicates empty.
clip_unsigned:
    cp b
    jr nc,fast_start_ok
    ld a,b
fast_start_ok:
    ld e,a
    ld a,d
    cp c
    jr c,fast_end_ok
    ld a,c
fast_end_ok:
    sub e
    jr c,fast_empty
    jr z,fast_empty
    ld d,a
    ld a,e
    ld e,d
    or a
    ret
fast_empty:
    scf
    ret

; HL signed origin, DE nonnegative size, BC minimum (nonnegative),
; AXMAX exclusive max. Returns HL=start, DE=length, carry if empty.
; Contract: origin+size fits signed 16-bit, bounds <=256.
clip_axis:
    push hl
    add hl,de
    ld (ENDPT),hl
    pop hl
    bit 7,h
    jr nz,clip_low
    push hl
    or a
    sbc hl,bc
    pop hl
    jr nc,start_ok
clip_low:
    ld h,b
    ld l,c
start_ok:
    push hl
    ld hl,(ENDPT)
    bit 7,h
    jr nz,empty_pop
    ld de,(AXMAX)
    push hl
    or a
    sbc hl,de
    pop hl
    jr c,end_ok
    ex de,hl
end_ok:
    pop de
    or a
    sbc hl,de
    jr c,empty
    ld a,h
    or l
    jr z,empty
    ex de,hl
    or a
    ret
empty_pop:
    pop hl
empty:
    scf
    ret

append_rect:
    ld c,a
    ld hl,(OUTPTR)
    ld a,(CLIPX)
    ld (hl),a
    inc hl
    ld a,(CLIPY)
    ld (hl),a
    inc hl
    ld a,(CLIPW)
    ld (hl),a
    inc hl
    ld a,(CLIPW+1)
    ld (hl),a
    inc hl
    ld a,(CLIPH)
    ld (hl),a
    inc hl
    ld (hl),c
    inc hl
    ld (OUTPTR),hl
    ld hl,(RECBASE)
    inc (hl)
    ret

 ; A=slot index (0..15), returns NZ and HL=recipe on miss, Z on hit.
renderer_cell:
    ld e,a
    ld a,(FULLFLAG)
    or a
    jr z,partial_cell_get
    ld hl,FULLREC
    ret
partial_cell_get:
    ld d,0
    ld hl,MASK
    add hl,de
    ld a,(hl)
    or a
    ret z
    ld a,e
    call cell_ptr
    ld a,1
    or a
    ret
; Snapshot cache: unchanged object slots have identical coverage;
; changed slots conservatively dirty the union of old and new clipped bounds.
; Page snapshot is updated only after all bitmap commands complete.
page_raw_ptr:
    ld hl,OLDRAW
    ld a,(RENDERPAGE)
    or a
    ret z
    ld de,27
    add hl,de
    ret
page_valid_ptr:
    ld a,(RENDERPAGE)
    ld e,a
    ld d,0
    ld hl,VALID
    add hl,de
    ret
renderer_commit:
    call page_raw_ptr
    ex de,hl
    ld hl,(RAWPTR)
    ld bc,27
    ldir
    call page_valid_ptr
    ld (hl),1
    ret
footprint_admit:
    xor a
    ld (FULLFLAG),a
    ld (MISSES),a
    ld hl,MASK
    ld (hl),a
    ld de,MASK+1
    ld bc,15
    ldir
    call page_valid_ptr
    ld a,(hl)
    or a
    jr nz,valid_snapshot
    ld a,16
    ld (MISSES),a
    jr footprint_full
valid_snapshot:
    call page_raw_ptr
    ld (OLDPTR),hl
    ld hl,(RAWPTR)
    ld (NEWPTR),hl
    ld b,3
slot_loop:
    push bc
    ld hl,(OLDPTR)
    ld de,(NEWPTR)
    ld b,9
slot_compare:
    ld a,(de)
    cp (hl)
    jr nz,slot_changed
    inc de
    inc hl
    djnz slot_compare
    jr slot_next
slot_changed:
IFNDEF BAD_OLD
    ld ix,(OLDPTR)
    call mark_object
ENDIF
    ld ix,(NEWPTR)
    call mark_object
slot_next:
    ld hl,(OLDPTR)
    ld de,9
    add hl,de
    ld (OLDPTR),hl
    ld hl,(NEWPTR)
    add hl,de
    ld (NEWPTR),hl
    pop bc
    djnz slot_loop
    ld hl,MASK
    ld b,16
    ld c,0
count_mask:
    ld a,(hl)
    add a,c
    ld c,a
    inc hl
    djnz count_mask
    ld a,c
    ld (MISSES),a
    ld b,a
    ld a,(POLICY)
    ld c,a
    ld a,b
    cp c
    ret c
footprint_full:
    ld a,1
    ld (FULLFLAG),a
    ret

; Mark coverage of one raw object after signed screen clip.
mark_object:
    ld l,(ix+0)
    ld h,(ix+1)
    ld e,(ix+4)
    ld d,(ix+5)
    ld bc,0
    push hl
    ld hl,256
    ld (AXMAX),hl
    pop hl
    call clip_axis
    ret c
    ld a,l
    rlca
    rlca
    and 3
    ld (COLSTART),a
    add hl,de
    dec hl
    ld a,l
    rlca
    rlca
    and 3
    ld (COLEND),a
    ld l,(ix+2)
    ld h,(ix+3)
    ld e,(ix+6)
    ld d,(ix+7)
    ld bc,0
    push hl
    ld hl,212
    ld (AXMAX),hl
    pop hl
    call clip_axis
    ret c
    push hl
    add hl,de
    dec hl
    ld a,l
    call div53
    ld (ROWEND),a
    pop hl
    ld a,l
    call div53
    ld (ROWSTART),a
    ld (MARKROW),a
mark_row:
    ld a,(MARKROW)
    add a,a
    add a,a
    ld b,a
    ld a,(COLSTART)
    add a,b
    ld e,a
    ld d,0
    ld hl,MASK
    add hl,de
    ld a,(COLEND)
    ld b,a
    ld a,(COLSTART)
    ld c,a
    ld a,b
    sub c
    inc a
    ld b,a
mark_col:
    ld (hl),1
    inc hl
    djnz mark_col
    ld a,(MARKROW)
    ld hl,ROWEND
    cp (hl)
    ret z
    inc a
    ld (MARKROW),a
    jr mark_row
div53:
    ld b,0
div_loop:
    cp 53
    jr c,div_done
    sub 53
    inc b
    jr div_loop
div_done:
    ld a,b
    ret
