; GNG13F experimental hidden-page cleanup. No front erase before stripe.
; All work serialized under DI. E7A3 owns the backup list until the
; pending copy and reverse-order cleanup commands have drained.
; 0=idle, 1..16=next backup (reverse index+1), 80h=last cleanup in flight.
org $aa00
defc state=$e7a3
defc used=$e790
defc owner=$e7a4
defc front=$e761
defc part=$e769
defc command=$ff15
defc cmd=$e792
defc ce_status=$ff45
defc issue=$ff5c
defc init=$a45d
IFDEF SNAPSHOT
; GNG13I: a stripe owns its saved pixels, not the current front generation.
; VRAM page 1 tail: F7E0..F7FF records, F800..FFFF alternate backups.
; The original backup pool remains at 1F800..1FFFF.
defc snapshot_pool=$e7ae
defc live_pool=$e7af      ; bit 1 selects pool; bit 7 suppresses SAT this IRQ
ENDIF
scroll_entry:
IFDEF ZONE1_ONLY
    ld a,($c06b)
    cp 1
    jr z,async_scroll
    ld a,(part)
    jp $a803
async_scroll:
ENDIF
    ld a,(state)
    or a
IFDEF SNAPSHOT
    jp nz,snapshot_service
ELSE
    jp nz,clean_service
ENDIF
    ld a,(part)
    or a
    jr nz,continue_copy
    ld ($e778),a
    ld (command+2),a
    ld (command+6),a
    ld a,(front)
    ld (command+3),a
    xor 1
    ld (command+7),a
    ld a,1
    ld (part),a
continue_copy:
    ld a,(command+2)
    cp 192
    ret nc
    call ce_status
    ret nz
IFDEF RESERVE
    ; Give a requested presentation a window only when an existing bitmap
    ; actor generation would lock the backup list, and camera lag is small.
    ld a,(used)
    or a
    jr z,reserve_done
    ld a,($c143)
    or a
    jr z,reserve_done
    ld a,($e762)
    ld b,a
    ld a,($c05e)
    sub b
    jp p,reserve_positive
    neg
reserve_positive:
    cp RESERVE
    ret c
reserve_done:
ENDIF
    ; Existing HUD compensation still owns the two strips on commit.
    ; No need to erase actor overlays from the visible source page.
    ld a,(used)
    or a
    jr z,hud_mark
    ld a,(front)
    ld b,a
    ld a,(owner)
    cp b
    jr z,hud_mark
    ; Ownership mismatch: original erase discards the obsolete record list.
    call $a469
hud_mark:
    ld a,($e791)
    or a
    jr z,adjust
    ld a,($e7a5)
    or a
    jr z,adjust
    ld a,1
    ld ($e7a6),a
adjust:
    call $fee1
    ld a,($e762)
    ld b,a
    ld a,($c05e)
    sub b
    jp p,positive
    neg
positive:
    cp 6
    ld b,16
    jr c,chosen
    ld b,48
chosen:
    ld a,(command+2)
    ld c,a
    ld a,192
    sub c
    cp b
    jr c,tail_size
    ld a,b
tail_size:
    ld (command+10),a
IFDEF HYBRID
    cp HYBRID
    jr nc,submit_stripe
    ; Small stripes: retain original synchronous overlay erase. No pending
    ; backup lock. Long stripes: let the logic proceed during the HMMM.
    call $a469
submit_stripe:
ENDIF
IFDEF SNAPSHOT
    call snapshot_begin
ENDIF
    ld hl,command
    call issue
IFDEF SNAPSHOT_EMPTY
    ld a,(snapshot_pool)
    and $80
    jr z,advance_stripe
ENDIF
    ld a,(used)
    or a
    jr z,advance_stripe
    ld (state),a
    ret
advance_stripe:
    ld a,(command+10)
    ld hl,command+2
    add a,(hl)
    ld (command+2),a
    ld (command+6),a
    ret

; Called from IRQ scroll and painter entry. Never spins on CE. One
; cleanup command maximum, but may discard multiple nonintersecting records.
clean_service:
    ld a,(state)
    or a
    ret z
    call ce_status
    ret nz
    ld a,(state)
    cp $80
    jp z,clean_finish
clean_next:
    call init
    ld a,(state)
    dec a
IFDEF SNAPSHOT
    call snapshot_read_record
ELSE
    ld l,a
    ld h,0
    add hl,hl
    ld de,$e7b0
    add hl,de
    ld a,(hl)
    and $fe
    ld c,a                 ; orig X (even HMMM alignment)
    inc hl
    ld a,(hl)
    ld b,a                 ; orig Y
ENDIF
    ld a,(state)
    dec a
    rlca
    rlca
    rlca
    rlca
    ld (cmd),a             ; backup slot X
    ld a,(command)
    or a
    jr z,clip_right
    ; SX=16, DX=0: intersect actor with [16,256).
    ld a,c
    sub 16
    jr nc,x_full
    neg
    cp 10
    jp nc,clean_skip
    ld e,a                 ; clipped left pixels (even)
    ld a,(cmd)
    add a,e
    ld (cmd),a
    ld a,10
    sub e
    ld (cmd+8),a
    xor a
    ld (cmd+4),a
    jr clip_y
x_full:
    ld (cmd+4),a
    ld a,10
    ld (cmd+8),a
    jr clip_y
clip_right:
    ; SX=0, DX=16: intersect actor with [0,240).
    ld a,c
    cp 240
    jp nc,clean_skip
    add a,16
    ld (cmd+4),a
    ld a,240
    sub c
    cp 10
    jr c,right_width
    ld a,10
right_width:
    ld (cmd+8),a
clip_y:
    ld a,(command+2)
    ld c,a                 ; stripe top
    ld a,b
    add a,16
    cp c
    jp c,clean_skip
    jp z,clean_skip
    ld e,a                 ; actor bottom exclusive
    ld a,(command+10)
    add a,c                ; stripe bottom exclusive
    cp b
    jp c,clean_skip
    jp z,clean_skip
    cp e
    jr c,bottom_ok
    ld a,e
bottom_ok:
    ld e,a                 ; intersect bottom
    ld a,b
    cp c
    jr nc,top_ok
    ld a,c
top_ok:
    ld (cmd+6),a           ; intersect top, destination Y
    ld d,a
    ld a,e
    sub d
    ld (cmd+10),a          ; nonzero intersect height
    ld a,d
    sub b
    add a,$f0
    ld (cmd+2),a           ; backup Y=1008+offset (03F0)
IFDEF SNAPSHOT
    ld a,(snapshot_pool)
    and 2
    xor 3
ELSE
    ld a,3
ENDIF
    ld (cmd+3),a
    ld a,(front)
    xor 1
    ld (cmd+7),a
    ld a,$d0
    ld (cmd+14),a
    ld hl,cmd
cleanup_issue:
    call issue
    ld hl,state
    dec (hl)
IFDEF FAST_CLEAN
    jr z,clean_last
    call $a406
    jp clean_next
clean_last:
    call $a406
    jr clean_finish
ELSE
    ret nz
    ld (hl),$80
    ret
ENDIF
clean_skip:
    ld hl,state
    dec (hl)
    jp nz,clean_next
clean_finish:
    ; The original stripe is now complete and clean. Publish progress
    ; only after CE=0, so swap cannot commit a partly restored back page.
    call advance_stripe
    xor a
    ld (state),a
    jp init

; Paint must not overwrite the backup list during cleanup. Keep previous
; bitmap and SAT as a coherent old generation; EC4B wrapper skips SAT too.
draw_guard:
IFDEF SNAPSHOT
    ld hl,live_pool
    res 7,(hl)
    ld a,(state)
    or a
    jr z,draw_original
    call ce_status
    jr z,draw_original
IFDEF SNAPSHOT_DEBT
    ld a,(live_pool)
    and $70
    cp SNAPSHOT_DEBT*16
    jr nc,snapshot_present_wait
    ld a,(live_pool)
    add a,$10
    ld (live_pool),a
ENDIF
    ld hl,live_pool
    set 7,(hl)
    ret
IFDEF SNAPSHOT_DEBT
snapshot_present_wait:
    call $a406
    jr draw_original
ENDIF
ELSE
    ld a,(state)
    or a
    jr z,draw_original
    call clean_service
    ld a,(state)
    or a
IFDEF LAYERED
    jp nz,filter_pending
ELSE
    ret nz
ENDIF
ENDIF
draw_original:
IFDEF SNAPSHOT
    ld a,(live_pool)
    and 2
    ld (live_pool),a
ENDIF
    jp $a900

; Plant mutation and any explicit erase need a synchronous conflict fence.
; The regular paint/scroll paths never use this wait when a job is pending.
erase_guard:
    ld a,(state)
    or a
    jr z,erase_original
    push de
fence:
    call $a406
    call clean_service
    ld a,(state)
    or a
    jr nz,fence
    pop de
erase_original:
    ld a,(used)
    jp $a46c

IFDEF SNAPSHOT
include "snapshot_helpers.inc"
ENDIF

IFDEF LAYERED
; The bitmap generation is retained. Publish only the hardware layer;
; remove new bitmap candidates and HUD from the source list without
; touching resident overlays, HUD state or their backup records.
filter_pending:
    push ix
    ld ix,0
    ld hl,$c200
    ld de,$c200
filter_loop:
    ld a,(hl)
    cp $d0
    jr z,filter_done
    cp 177
    jr nc,filter_keep
    inc hl
    ld a,($e777)
    sub 8
    add a,(hl)
    ld c,a
    inc hl
    ld a,(hl)
    dec hl
    dec hl
    cp $2c
    jr c,filter_keep
    cp $3c
    jr c,filter_hud
    cp $78
    jr c,filter_keep
    cp $f8
    jr nc,filter_keep
    ld b,a
    ld a,($c06b)
    or a
    ld a,b
    jr z,filter_actor
    cp 210
    jr nc,filter_keep
filter_actor:
    ld a,c
    cp 247
    jr c,filter_visible
    inc hl
    ld a,(hl)
    dec hl
    cp 16
    jr nc,filter_keep
    ld a,c
    neg
    cp 8
    jr nc,filter_hide
filter_visible:
    ld a,ixl
    cp 16
    jr nc,filter_keep
    inc ixl
    jr filter_hide
filter_hud:
    inc hl
    ld a,(hl)
    dec hl
    cp 248
    jr z,filter_hide
    cp 24
    jr nz,filter_keep
    ld a,(hl)
    cp 80
    jr nc,filter_keep
filter_hide:
    inc hl
    inc hl
    inc hl
    jr filter_next
filter_keep:
    ldi
    ldi
    ldi
filter_next:
    ld a,l
    cp $c0
    jr c,filter_loop
filter_done:
    ld a,$d0
    ld (de),a
    pop ix
    ret
ENDIF
