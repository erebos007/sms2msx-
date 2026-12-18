; GNG13L: an immutable snapshot of the GNG13K overlay generation.
; E7A3: low 5 bits remaining records, bit5 live pool, bit6 locked pool,
; bit7 presentation window offered. E7A2 bit7 is a transient SAT skip.
; VRAM F7DE..F7DF holds snapshot pair markers, F7E0..F7FF coordinates,
; F800..FFFF is the alternate backup pool. Original pool is 1F800..1FFFF.
org $aa00
defc state=$e7a3
defc clip=$e7a2
defc used=$e790
defc owner=$e7a4
defc front=$e761
defc part=$e769
defc command=$ff15
defc cmd=$e792
defc ce_status=$ff45
defc issue=$ff5c
defc init=$a45d
defc wait_ce=$a406
IFDEF PRESENT_DEADLINE
defc last_sat=$e7a1
ENDIF
IFDEF DIRTY_SCROLL
defc dirty_plan=$e7a1
defc BANKED_TABLES=1
defc GENERAL_X=1
defc target=$e764
defc edge=$e768
ENDIF

scroll_entry:
    call pending_count
    jp nz,snapshot_service
    ld a,(part)
    or a
    jr nz,continue_copy
IFDEF DIRTY_SCROLL
    call set_dirty_plan
    xor a
ENDIF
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
IFDEF PRESENT_DEADLINE
    ; A new copy must not consume the last idle window before a requested
    ; presentation. Offer at most one window, even if the request vanishes.
    ld hl,state
    bit 7,(hl)
    jr nz,launch_stripe
    ld a,($c143)
    or a
    jr z,launch_stripe
    call deadline_near
    jr c,launch_stripe
    ld hl,state
    set 7,(hl)
    ret
launch_stripe:
ENDIF
    ld a,(used)
    or a
    jr z,hud_mark
    ld a,(front)
    ld hl,owner
    cp (hl)
    call nz,PAIR_ERASE_ADDR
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
    jr c,tail
    ld a,b
tail:
    ld (command+10),a
IFDEF DIRTY_SCROLL
    ld a,(dirty_plan)
    or a
    jr z,dirty_decision
    call dirty_bounds
    ld a,d
    cp $ff
    jr nz,narrow
    xor a
    ld (command+8),a
    jr dirty_decision
narrow:
    ld a,e
    sub d
    inc a
    rlca
    rlca
    rlca
    rlca
    ld (command+8),a
    ld a,d
    rlca
    rlca
    rlca
    rlca
    ld b,a
    ld a,(command)
    add a,b
    ld (command),a
    ld a,(command+4)
    add a,b
    ld (command+4),a
dirty_decision:
    ld a,(command+8)
    or a
    jr z,advance_stripe
ENDIF
    call snapshot_begin
    ld hl,command
    call issue
    call pending_count
    ret nz
advance_stripe:
IFDEF DIRTY_SCROLL
    ld a,(dirty_plan)
    or a
    jr z,advance_y
    ld a,(edge)
    or a
    ld a,16
    jr nz,reset_x
    xor a
reset_x:
    ld (command),a
    xor 16
    ld (command+4),a
    ld a,240
    ld (command+8),a
advance_y:
ENDIF
    ld a,(command+10)
    ld hl,command+2
    add a,(hl)
    ld (command+2),a
    ld (command+6),a
    ret

pending_count:
    ld a,(state)
    and 31
    ret

; Allow one idle paint opportunity before running grouped cleanup.
snapshot_service:
    call ce_status
    ret nz
IFDEF COOPERATIVE
    call pending_count
    cp 31
    jr z,clean_service
ENDIF
IFDEF FOREGROUND
    ld a,($e7a1)
    or a
    jr nz,clean_service
ELSE
    ld hl,state
    bit 7,(hl)
    jr nz,clean_service
ENDIF
    ld a,($c143)
    or a
    jr z,clean_service
IFDEF PRESENT_DEADLINE
    call deadline_near
    jr c,clean_service
    ld hl,state
ENDIF
IFDEF FOREGROUND
    ld a,1
    ld ($e7a1),a
ELSE
    set 7,(hl)
ENDIF
    ret

; Snapshot only stripes whose source intersects backed actor rectangles.
snapshot_begin:
IFDEF FOREGROUND
    xor a
    ld ($e7a1),a
ENDIF
    ld a,(state)
    and $20
    ld (state),a
    ld a,(used)
    or a
    ret z
    call clean_prefix
    ld hl,used
    cp (hl)
    ret z
    ld a,(state)
    add a,a
    or (hl)
    ld hl,state
    or (hl)
    ld (hl),a
    ; Copy mask followed by the contiguous coordinates. Pixel backups are
    ; already in the locked pool: there is no duplicate HMMM for them.
    ld a,3
    out ($99),a
    ld a,$8e
    out ($99),a
    ld a,$de
    out ($99),a
    ld a,$77
    out ($99),a
    ld hl,$e7ae
    ld a,(used)
    add a,a
    add a,2
    ld b,a
    ld c,$98
    otir
    jp reset_r14

; Decode the immutable pair mask once. Align the last record to bit 15.
; The grouped cleanup is serialized and waits locally only for small HMMM.
clean_service:
    call pending_count
    ret z
    call ce_status
    ret nz
IFDEF COOPERATIVE
    call pending_count
    cp 31
    jr nz,decode_mask
    ld a,(state)
    and $e0
    ld (state),a
    jp clean_publish
decode_mask:
ENDIF
    push ix
    call read_pair_mask
    call pending_count
    ld b,a
    ld a,16
    sub b
    jr z,clean_next
align_mask:
    add ix,ix
    dec a
    jr nz,align_mask
clean_next:
    call init
    call pending_count
    dec a
    call read_record        ; C = even X, B = Y of final record
    add ix,ix
    ld a,10
    jr nc,single_record
    add ix,ix               ; paired final record consumes both slots
    ld hl,state
    dec (hl)
    ld a,18
single_record:
    ld (cmd+8),a
    ld hl,state
    dec (hl)
    ld a,(hl)
    and 31                  ; remaining count = first slot of this backup
    rlca
    rlca
    rlca
    rlca
    ld (cmd),a
IFDEF DIRTY_SCROLL
    ; Intersect an even-aligned backup with arbitrary source SX/NX. The
    ; target starts at DX plus the clipped offset within the source.
    ld a,(command)
    ld d,a
    ld a,c
    sub d
    jr nc,right_of_start
    neg
    ld e,a
    ld a,(cmd+8)
    cp e
    jp c,clean_skip
    jp z,clean_skip
    sub e
    ld (cmd+8),a
    ld a,(cmd)
    add a,e
    ld (cmd),a
    ld a,(command+4)
    ld (cmd+4),a
    ld a,(command+8)
    jr check_right_width
right_of_start:
    ld e,a
    ld a,(command+8)
    sub e
    jp c,clean_skip
    jp z,clean_skip
    ld d,a
    ld a,(command+4)
    add a,e
    ld (cmd+4),a
    ld a,d
check_right_width:
    ld e,a
    ld a,(cmd+8)
    cp e
    jr c,clip_y
    ld a,e
    ld (cmd+8),a
ELSE
    ld a,(command)
    or a
    jr z,clip_right
    ; SX=16, DX=0: intersect rectangle with [16,256).
    ld a,c
    sub 16
    jr nc,x_full
    neg
    ld e,a
    ld a,(cmd+8)
    cp e
    jp c,clean_skip
    jp z,clean_skip
    sub e
    ld (cmd+8),a
    ld a,(cmd)
    add a,e
    ld (cmd),a
    xor a
    ld (cmd+4),a
    jr clip_y
clip_right:
    ; SX=0, DX=16: intersect rectangle with [0,240).
    ld a,c
    cp 240
    jp nc,clean_skip
    add a,16
    ld (cmd+4),a
    ld a,240
    sub c
    ld e,a
    ld a,(cmd+8)
    cp e
    jr c,clip_y
    ld a,e
    ld (cmd+8),a
    jr clip_y
x_full:
    ld (cmd+4),a
ENDIF
clip_y:
    ld a,(command+2)
    ld c,a
    ld a,b
    add a,16
    cp c
    jr c,clean_skip
    jr z,clean_skip
    ld e,a
    ld a,(command+10)
    add a,c
    cp b
    jr c,clean_skip
    jr z,clean_skip
    cp e
    jr c,bottom_ok
    ld a,e
bottom_ok:
    ld e,a
    ld a,b
    cp c
    jr nc,top_ok
    ld a,c
top_ok:
    ld (cmd+6),a
    ld d,a
    ld a,e
    sub d
    ld (cmd+10),a
    ld a,d
    sub b
    add a,$f0
    ld (cmd+2),a
    ld a,(state)
    and $40
    rrca
    rrca
    rrca
    rrca
    rrca
    xor 3
    ld (cmd+3),a
    ld a,(front)
    xor 1
    ld (cmd+7),a
    ld a,$d0
    ld (cmd+14),a
    ld hl,cmd
cleanup_issue:
    call issue
IFDEF COOPERATIVE
    call pending_count
    jr nz,cleanup_yield
    ; 31 is the final command still in flight. No page progression until
    ; a later CE=0 service clears this sentinel.
    ld a,(state)
    or 31
    ld (state),a
cleanup_yield:
    pop ix
    ret
ELSE
    call wait_ce
ENDIF
clean_skip:
    call pending_count
    jp nz,clean_next
clean_finish:
    pop ix
clean_publish:
    call advance_stripe
    ld a,(state)
    and $20
    ld (state),a
    jp init

draw_guard:
IFDEF FOREGROUND
    ld hl,state
ELSE
    ld hl,clip
ENDIF
    res 7,(hl)
    call pending_count
    jr z,draw_original
    call ce_status
    jr z,draw_original
IFDEF PRESENT_DEADLINE
    call presentation_age
    cp PRESENT_DEADLINE
    jr c,skip_draw
    call wait_ce
    jr draw_original
skip_draw:
ENDIF
IFDEF FOREGROUND
    ld hl,state
ELSE
    ld hl,clip
ENDIF
    set 7,(hl)
    ret
draw_original:
IFDEF PRESENT_DEADLINE
    call pending_count
    jr nz,stamp_present
    ld hl,state
    res 7,(hl)
stamp_present:
    ld a,($c141)
    ld (last_sat),a
ENDIF
    jp $a900

IFDEF FOREGROUND
foreground_service:
    ld a,($e760)
    or a
    ret z
    jp clean_service
ENDIF

IFDEF PRESENT_DEADLINE
deadline_near:
    call presentation_age
    cp PRESENT_DEADLINE-2
    ret
presentation_age:
    ld a,($c141)
    ld hl,last_sat
    sub (hl)
    ret
ENDIF

; Explicit mutations and page commits use the fence. The regular painter
; restores its own generation without fencing the independently saved one.
erase_guard:
    call pending_count
    jr z,erase_original
    push de
fence:
    call wait_ce
    call clean_service
    call pending_count
    jr nz,fence
    pop de
erase_original:
    jp PAIR_ERASE_ADDR
paint_erase:
    call PAIR_ERASE_ADDR
    call pending_count
    ret z
    ld a,(state)
    ld b,a
    and $20
    add a,a
    xor b
    and $40
    ret nz
    ld a,b
    xor $20
    ld (state),a
    ret
live_backup_y:
    ld a,(state)
    and $20
    rrca
    rrca
    rrca
    rrca
    xor 3
    ld h,a
    ld l,$f0
    ret

read_pair_mask:
    ld a,$de
    call snapshot_read_address
    in a,($98)
    ld ixl,a
    nop
    in a,($98)
    ld ixh,a
    jp reset_r14
read_record:
    add a,a
    add a,$e0
    call snapshot_read_address
    in a,($98)
    and $fe
    ld c,a
    nop
    in a,($98)
    ld b,a
reset_r14:
    xor a
    out ($99),a
    ld a,$8e
    out ($99),a
    ret
snapshot_read_address:
    ld e,a
    ld a,3
    out ($99),a
    ld a,$8e
    out ($99),a
    ld a,e
    out ($99),a
    ld a,$37
    out ($99),a
    ret

; The union of the two rectangles is exactly the merged pair backup.
include "selective_prefix.inc"

IFDEF DIRTY_SCROLL
; Use the static table only in zone 1 and when the previous page still
; owns the adjacent clean origin. Zone 0 is excluded from this experiment.
set_dirty_plan:
    xor a
    ld (dirty_plan),a
    ld a,($c06b)
    cp 1
    ret nz
    ld a,(cached_origin)
    or a
    ret z
    ld b,a
    ld a,(edge)
    or a
    ld a,($e762)
    jr z,old_right
    sub 16
    jr check_previous
old_right:
    add a,16
check_previous:
    cp b
    ret nz
    ld a,1
    ld (dirty_plan),a
    ret
defc cached_origin=$e778
include "dirty_bounds.inc"
ENDIF
