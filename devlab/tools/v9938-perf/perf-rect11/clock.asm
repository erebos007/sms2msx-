; Native line-IRQ timing fixture (original synthetic PSG events).
IFNDEF LINE
defc LINE=0
ENDIF
IFNDEF LIMIT
defc LIMIT=16
ENDIF
IFNDEF WORK_COUNT
defc WORK_COUNT=1000
ENDIF
defc FRAME=$c000
defc TICKS=$c002
defc INDEX=$c004
defc NEXTLINE=$c006
defc WORK=$c007
defc LAST=$c008
defc ACTIVE=$c00a
defc HEIGHT=$c00b
defc COLOUR=$c00c
defc SUB=$c00d
defc COMPLETE=$c00f
defc SCROLLVAL=$c011
defc QUOTAIDX=$c012
defc LASTTICKS=$c014
defc FAULTS=$c016
defc ARMED=$c018
defc EXPECTED=$c019
defc OBSERVED=$c01a
defc INJECTED=$c01b
defc MUTECLOCK=$c01c
defc DROPFLAG=$c01d
defc DEFERRED=$c01e
defc CMD=$c020
defc FRONT=$c030
defc BACK=$c031
defc SNAP=$c032
defc LASTGEN=$c033
defc READY=$c034
defc BUILDING=$c035
defc PENDING=$c036
defc BAND=$c037
defc DISPLAYGEN=$c038
defc LOGIC=$c039
defc STARTED=$c03a
defc PUBLISHED=$c03b
defc SKIPPED=$c03c
defc POLLS=$c03d
defc YPOS=$c03f
defc TAGS=$c060 ; 2 physical pages x 16 word identities, invalid FFFF
defc TAGPTR=$c0a0
defc IDENTITY=$c0a2
defc HITS=$c0a4
defc RECIPE=$c0a6
defc REMAIN=$c0a8
defc OVERFLOW=$c0a9
defc FULLFLAG=$c0aa
defc MISSES=$c0ab
defc FULLTAG=$c0ac
defc SATBUF=$c0b0
org $4000
defb "AB"
defw start,0,0,0
defs 6,0
start:
    ld a,5
    call $005f
    di
    ld sp,$f000
    xor a
    ld hl,FRAME
    ld de,FRAME+1
    ld bc,239
    ld (hl),a
    ldir
    ; IM2 vector table for all possible vector bytes.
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
    ; Initialization owns display registers, R23=0.
    xor a
    out ($99),a
    ld a,$97
    out ($99),a
    ld a,LINE
    call set_line
    ld a,$1f
    out ($99),a
    ld a,$82
    out ($99),a
    ld hl,TAGS
    ld b,64
    ld a,$ff
init_tags:
    ld (hl),a
    inc hl
    djnz init_tags
    ; Fixed sprite pattern and colour tables in VRAM >= 64 KiB.
    ; R11=2, R5=7/15 selects SAT 10200h/10600h;
    ; mode-2 colour tables are 10000h/10400h.
    ld a,2
    out ($99),a
    ld a,$8b
    out ($99),a
    ld a,7
    out ($99),a
    ld a,$85
    out ($99),a
    ld a,$24
    out ($99),a
    ld a,$86
    out ($99),a
    ; R14=4, write offset 0: first 16 colour bytes;
    ; repeat for second table offset 400h.
    ld h,0
    call sprite_address
    ld b,160
    ld a,15
init_col0:
    out ($98),a
    djnz init_col0
    ld h,4
    call sprite_address
    ld b,160
    ld a,15
init_col1:
    out ($98),a
    djnz init_col1
    ; Initially both SATs terminated; no sprite published.
    ld h,2
    call sprite_address
    ld a,216
    out ($98),a
    ld h,6
    call sprite_address
    ld a,216
    out ($98),a
    ; Pattern at 12000h, eight solid rows.
    ld h,$20
    call sprite_address
    ld b,8
    ld a,$ff
init_pat:
    out ($98),a
    djnz init_pat
    ld a,$60
    out ($99),a
    ld a,$81
    out ($99),a
    ; Clear any pending S1 and S0 before enabling the line IRQ.
    call read_s1
    in a,($99)
    ld a,$06 ; line IRQ armed at first VBlank
    out ($99),a
    ld a,$80
    out ($99),a
IFDEF STRESS
    ld hl,template
    ld de,CMD
    ld bc,11
    ldir
ENDIF
start_marker:
    nop
    ei
main:
    ld a,(BUILDING)
    or a
    jp nz,render_work
    ld a,(READY)
    or a
    jp nz,wait_irq
    ld a,(FRAME)
    ld b,a
    ld a,(LASTGEN)
    cp b
    jp z,wait_irq
IFDEF LATEST
    ld a,b
ELSE
    inc a
ENDIF
    ld (SNAP),a
    ld b,a
    ld a,(LASTGEN)
    inc a
    ld c,a
    ld a,b
    sub c
    ld hl,SKIPPED
    add a,(hl)
    ld (hl),a
    ld a,b
    ld (LASTGEN),a
    ld a,(FRONT)
    xor 1
IFDEF BAD_FRONT
    xor 1
ENDIF
    ld (BACK),a
    ld (CMD+3),a
    xor a
    ld (BAND),a
    ld (YPOS),a
    ld (REMAIN),a
    ld a,BANDS
    ld (PENDING),a
IFDEF ADAPTIVE
    call choose_render
ENDIF
    ld a,1
    ld (BUILDING),a
    ld hl,STARTED
    inc (hl)
start_render:
    nop
render_work:
    call pump
    ld bc,WORK_COUNT
work_loop:
    dec bc
    ld a,b
    or c
    jr nz,work_loop
    jp main
wait_irq:
    halt
    jp main

pump:
    ld a,(ACTIVE)
    or a
    jr z,pump_next
    call poll_ce
    ret c
    call complete_cmd
pump_next:
    ld a,(REMAIN)
    or a
    jp nz,submit_rect
    ld a,(PENDING)
    or a
    jr nz,next_cell
    call build_sprite
    di
    xor a
    ld (BUILDING),a
    inc a
    ld (READY),a
ready_marker:
    nop
    ei
    ret
next_cell:
    dec a
    ld (PENDING),a
    ld a,(BAND)
    inc a
    ld (BAND),a
    ld b,a
IFDEF ADAPTIVE
    ld a,(FULLFLAG)
    or a
    jr z,dirty_lookup
    ld a,(SNAP)
    ld l,a
    ld h,0
    add hl,hl
    ld de,full_scene
    add hl,de
    ld e,(hl)
    inc hl
    ld d,(hl)
    ld (IDENTITY),de
    ld hl,FULLTAG
    ld (TAGPTR),hl
    jr dirty_miss
dirty_lookup:
ENDIF
    ld a,(SNAP)
    ld l,a
    ld h,0
IFDEF DIRTY
    ; 16 word pointers per generation.
    add hl,hl
    add hl,hl
    add hl,hl
    add hl,hl
ENDIF
    ld a,b
    dec a
    ld e,a
    ld d,0
    add hl,de
    add hl,hl
    ld de,scene
    add hl,de
    ld e,(hl)
    inc hl
    ld d,(hl)
    ld (IDENTITY),de
    ld a,(BACK)
IFDEF BAD_SHARED
    xor a
ENDIF
    add a,a
    add a,a
    add a,a
    add a,a
    add a,b
    dec a
    add a,a
    ld l,a
    ld h,0
    ld bc,TAGS
    add hl,bc
    ld (TAGPTR),hl
IFDEF DIRTY
    ld a,(hl)
    cp e
    jr nz,dirty_miss
    inc hl
    ld a,(hl)
    cp d
    jr nz,dirty_miss
    ld hl,(HITS)
    inc hl
    ld (HITS),hl
hit_marker:
    nop
    jp pump_next
dirty_miss:
ELSE
    jr dirty_miss
hit_marker:
    nop
dirty_miss:
ENDIF
    ex de,hl
    ld a,(hl)
    inc hl
IFDEF BAD_ERASE
    cp 2
    jr c,no_erase_skip
    dec a
    ld de,6
    add hl,de
no_erase_skip:
ENDIF
    ld (REMAIN),a
    ld (RECIPE),hl
    ; A miss opens a recipe. Tag remains old until final command is complete.
cell_marker:
    nop
submit_rect:
    ld hl,(RECIPE)
    ld a,(hl)
    ld (CMD),a
    inc hl
    ld a,(hl)
    ld (CMD+2),a
    inc hl
    ld a,(hl)
    ld (CMD+4),a
    inc hl
    ld a,(hl)
    ld (CMD+5),a
    inc hl
    ld a,(hl)
    ld (CMD+6),a
    ld (HEIGHT),a
    inc hl
    ld a,(hl)
    ld (CMD+8),a
    ld (COLOUR),a
    inc hl
    ld (RECIPE),hl
    ld hl,(SUB)
    inc hl
    ld (SUB),hl
    di
    ld a,36
    out ($99),a
    ld a,$91
    out ($99),a
    ld hl,CMD
    ld bc,$0b9b
    otir
    ld a,1
    ld (ACTIVE),a
    ei
submit_marker:
    nop
    ret
poll_ce:
    ld hl,(POLLS)
    inc hl
    ld (POLLS),hl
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
complete_cmd:
    xor a
    ld (ACTIVE),a
    ld hl,(COMPLETE)
    inc hl
    ld (COMPLETE),hl
    ld hl,REMAIN
    dec (hl)
    jr nz,partial_cell
    ld hl,(TAGPTR)
    ld de,(IDENTITY)
    ld (hl),e
    inc hl
    ld (hl),d
IFDEF ADAPTIVE
    ld a,(FULLFLAG)
    or a
    call nz,refresh_tags
ENDIF
partial_cell:
cmd_marker:
    nop
    ret
template:
    defw 0,256,256,0
    defb 0,0,$c0

; Called only from VBlank ISR. No EI within this transaction.
publish:
    ld a,(READY)
    or a
    ret z
    ld a,(BACK)
    ld (FRONT),a
    add a,a
    add a,a
    add a,a
    add a,a
    add a,a
    or $1f
    out ($99),a
    ld a,$82
    out ($99),a
IFNDEF BAD_SAT
    ld a,(FRONT)
    add a,a
    add a,a
    add a,a
    add a,7
    out ($99),a
    ld a,$85
    out ($99),a
ENDIF
    ld a,(SNAP)
    ld (DISPLAYGEN),a
    ld hl,PUBLISHED
    inc (hl)
    xor a
    ld (READY),a
flip_marker:
    nop
    ret

; H = address high byte within the 16 KiB block beginning at 10000h.
; Caller owns VDP (DI). Leaves R14=4; no CPU VRAM client assumes R14.
sprite_address:
    ld a,4
    out ($99),a
    ld a,$8e
    out ($99),a
    xor a
    out ($99),a
    ld a,h
    or $40
    out ($99),a
    ret

; Publish one 8-byte SAT entry+terminator for the hidden page.
; Sprite X=3*generation mod 256; Y=40+(generation mod 32).
build_sprite:
    ld hl,SATBUF
    ld a,(SNAP)
    ld b,a
    add a,a
    add a,b
    ld c,a ; x
    ld a,(SNAP)
    and 31
    add a,40
    ld d,a ; y
    ld b,10
sprite_loop:
    ld (hl),d
    inc hl
    ld (hl),c
    inc hl
    xor a
    ld (hl),a
    inc hl
    ld (hl),a
    inc hl
    ld a,c
    add a,19
    ld c,a
IFNDEF CLUSTER
    ld a,d
    add a,12
    ld d,a
ENDIF
    djnz sprite_loop
    ld (hl),216
    inc hl
    xor a
    ld (hl),a
    inc hl
    ld (hl),a
    inc hl
    ld (hl),a
    ld a,(BACK)
    add a,a
    add a,a
    add a,2
    ld h,a
    di
    call sprite_address
    ld hl,SATBUF
    ld bc,$2c98
    otir
    ei
sprite_marker:
    nop
    ret

IFDEF ADAPTIVE
tile_ptrs:
    ld a,(SNAP)
    ld l,a
    ld h,0
    add hl,hl
    add hl,hl
    add hl,hl
    add hl,hl
    add hl,hl
    ld de,scene
    add hl,de
    ld a,(BACK)
    rlca
    rlca
    rlca
    rlca
    rlca
    ld e,a
    ld d,0
    push hl
    ld hl,TAGS
    add hl,de
    ex de,hl
    pop hl
    ret
choose_render:
    call tile_ptrs
    ld b,16
    ld c,0
tile_scan:
    ld a,(de)
    cp (hl)
    jr nz,tile_miss
    inc hl
    inc de
    ld a,(de)
    cp (hl)
    jr z,tile_next
    dec hl
    dec de
tile_miss:
    inc c
    inc hl
    inc de
tile_next:
    inc hl
    inc de
    djnz tile_scan
    ld a,c
    ld (MISSES),a
    xor a
    ld (FULLFLAG),a
    ld a,c
    cp THRESHOLD
    ret c
    ld a,1
    ld (FULLFLAG),a
    ld (PENDING),a
    ret
refresh_tags:
    ; The full-frame composition is equivalent to all tile recipes.
    ; Only reached after last command CE=0.
    call tile_ptrs
    ld bc,32
    ldir
    ret
ENDIF

set_line:
    ld (NEXTLINE),a
IFDEF SCROLL
    ld b,a
    ld a,(SCROLLVAL)
    add a,b
ENDIF
    out ($99),a
    ld a,$93
    out ($99),a
    ret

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
    ; Both sources acknowledged, neither event inferred from the other.
    in a,($99)
    ld b,a
    call read_s1
    ld c,a
    bit 7,b
    jp z,no_frame
    bit 6,b
    jr z,no_overflow
    ld hl,OVERFLOW
    inc (hl)
no_overflow:
    ld hl,(FRAME)
    inc hl
    ld (FRAME),hl
    ld a,(LOGIC)
    add a,3
    ld (LOGIC),a
frame_marker:
    nop
    ; Stop at identical observation boundary, before any new publication.
    ld a,l
    cp LIMIT+1
    jr nz,frame_continue
done:
    jr done
frame_continue:
    call publish
    ; Scroll changes only in VBlank. Keep R19 corrected for R23.
    ld a,(SCROLLVAL)
    ; fixed R23 in this fixture: bitmap oracle is unscrolled
    ld (SCROLLVAL),a
    out ($99),a
    ld a,$97
    out ($99),a
    ld a,(ARMED)
    or a
    jr z,first_anchor
quota_begin:
    nop
IFNDEF NO_MONITOR
    call check_quota
    jr c,frame_rearmed
ENDIF
quota_end:
    nop
    ld a,(NEXTLINE)
    call set_line
    jr frame_rearmed
first_anchor:
    call arm_clock
frame_rearmed:
IFDEF MASK_SOURCE
    ld hl,(FRAME)
    ld de,100
    or a
    sbc hl,de
    jr z,inject_mask
    ld hl,(FRAME)
    ld de,300
    or a
    sbc hl,de
    jr nz,no_mask
inject_mask:
    ld a,1
    ld (MUTECLOCK),a
    ld a,$06
    out ($99),a
    ld a,$80
    out ($99),a
    ld hl,INJECTED
    inc (hl)
inject_marker:
    nop
    res 0,c
no_mask:
ENDIF
no_frame:
    bit 0,c
    jp z,no_line
    ld a,(MUTECLOCK)
    or a
    jp nz,no_line
IFDEF DROP_ONCE
    ld hl,(TICKS)
    ld de,100
    or a
    sbc hl,de
    jr nz,not_drop
    ld a,(DROPFLAG)
    or a
    jr nz,not_drop
    inc a
    ld (DROPFLAG),a
    ld hl,INJECTED
    inc (hl)
drop_marker:
    nop
    jp no_line
not_drop:
ENDIF
    ld hl,(TICKS)
    inc hl
    ld (TICKS),hl
    ; Synthetic six-register producer: deterministic data, no existing music.
    ld a,0
    out ($a0),a
    ld a,l
    out ($a1),a
    ld a,2
    out ($a0),a
    ld a,l
    xor $55
    out ($a1),a
    ld a,4
    out ($a0),a
    ld a,l
    add a,37
    out ($a1),a
    ld a,8
    out ($a0),a
    ld a,l
    and 15
    out ($a1),a
    ld a,9
    out ($a0),a
    ld a,l
    add a,4
    and 15
    out ($a1),a
    ld a,10
    out ($a0),a
    ld a,l
    add a,8
    and 15
    out ($a1),a
line_marker:
    nop
    ld hl,(INDEX)
    inc hl
    ld de,313
    or a
    sbc hl,de
    jr z,wrap_index
    add hl,de
    jr index_ok
wrap_index:
    ld hl,0
index_ok:
    ld (INDEX),hl
    ld de,schedule
    add hl,de
    ld a,(hl)
    call set_line
no_line:
    pop hl
    pop de
    pop bc
    pop af
irq_end:
    ei
    reti

; Independent VBlank quota, not derived from progress of the line IRQ.
; Returns carry set after rearm. C holds S1 captured on entry.
check_quota:
    ld hl,(QUOTAIDX)
    ld de,quota
    add hl,de
    ld a,(hl)
    ld (EXPECTED),a
    ld hl,(TICKS)
    ld de,(LASTTICKS)
    or a
    sbc hl,de
    ld a,l
    ld (OBSERVED),a
    ld a,h
    or a
    jr nz,quota_fault
    ld a,(EXPECTED)
    cp l
    jr nz,quota_fault
    ; A line flag at VBlank violates the guard contract.
    bit 0,c
    jr nz,quota_fault
    ld hl,(TICKS)
    ld (LASTTICKS),hl
    ld hl,(QUOTAIDX)
    inc hl
    ld de,262
    or a
    sbc hl,de
    jr z,quota_wrap
    add hl,de
    jr quota_save
quota_wrap:
    ld hl,0
quota_save:
    ld (QUOTAIDX),hl
    or a
    ret
quota_fault:
    ld hl,(FAULTS)
    inc hl
    ld (FAULTS),hl
fault_marker:
    nop
IFDEF DEFER_ALL
    jr defer_clock
ELSE
IFDEF DEFER_PENDING
    bit 0,c
    jr nz,defer_clock
ENDIF
ENDIF
    call arm_clock
    scf
    ret
defer_clock:
    ; The IRQ may be a late/coalesced VBlank. Do not anchor to it.
    ; Wait for next VBlank with line source disabled; no fake ticks.
    ld hl,DEFERRED
    inc (hl)
    xor a
    ld (ARMED),a
    ld a,1
    ld (MUTECLOCK),a
    ld a,$06
    out ($99),a
    ld a,$80
    out ($99),a
    res 0,c
defer_marker:
    nop
    scf
    ret

arm_clock:
    ; Preserve already-produced ticks; never invent or replay missed audio.
    xor a
    ld (MUTECLOCK),a
    ld hl,0
    ld (INDEX),hl
    ld (QUOTAIDX),hl
    ld hl,(TICKS)
    ld (LASTTICKS),hl
    xor a
    call set_line
    ld a,$16
    out ($99),a
    ld a,$80
    out ($99),a
    ld a,1
    ld (ARMED),a
    res 0,c
arm_marker:
    nop
    ret

IFDEF SPARSE
IFDEF DIRTY
IFDEF ADAPTIVE
include "sparse_adaptive.inc"
ELSE
include "sparse_dirty.inc"
ENDIF
ELSE
include "sparse_full.inc"
ENDIF
ELSE
IFDEF OVERLAP
IFDEF DIRTY
IFDEF ADAPTIVE
include "overlap_adaptive.inc"
ELSE
include "overlap_dirty.inc"
ENDIF
ELSE
include "overlap_full.inc"
ENDIF
ELSE
IFDEF DIRTY
IFDEF ADAPTIVE
include "dense_adaptive.inc"
ELSE
include "dense_dirty.inc"
ENDIF
ELSE
include "dense_full.inc"
ENDIF
ENDIF
ENDIF
include "quota.inc"
IFDEF SCHEDULE
IFDEF GUARDED
include "guarded.inc"
ELSE
IFDEF OPTIMIZED
include "optimized.inc"
ELSE
IFDEF NOMINAL
include "nominal.inc"
ELSE
include "nearest.inc"
ENDIF
ENDIF
ENDIF
ENDIF
defs $8000-$,0
