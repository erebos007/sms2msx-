; SCREEN 4 ring transactions. Prepare copies the row or tile into the
; transfer buffer. Only commit may advance the camera or acknowledge edits.
SECTION CODE_4
PUBLIC _pl_pnt_frame_scheduler_init, _pl_pnt_frame_prepare
PUBLIC _pl_pnt_frame_commit, _pl_pnt_frame_abort_partial
EXTERN banked_call, _pl_postmap_stage_row, _pl_pnt_dirty_reset
EXTERN pl_world_tile_offset_regs, pl_world_ring_address_regs

defc SCROLL = 0
defc PENDING = 1
defc REC_ACTIVE = 2
defc REC_NEXT = 3
defc REC_SCROLL = 4
defc REC_REVISION = 5
defc REC_PREPARED = 7
defc REC_ROW = 8
defc TX_KIND = 9
defc TX_SCROLL = 10
defc TX_ADDRESS = 11
defc TX_SIZE = 13
defc TX_BYTES = 14
defc TX_REV = 46
defc TX_X = 48
defc TX_Y = 49
defc Q_COUNT = 32
defc Q_RESYNC = 33
defc Q_REV = 34

_pl_pnt_frame_scheduler_init:
    ld hl,2
    add hl,sp
    ld c,(hl)
    inc hl
    inc hl
    ld e,(hl)
    inc hl
    ld d,(hl)
    ld a,d
    or e
    ret z
    ex de,hl
    ld (hl),c
    inc hl
    ld b,9
    xor a
scheduler_zero:
    ld (hl),a
    inc hl
    djnz scheduler_zero
    ret

_pl_pnt_frame_prepare:
    push ix
    push iy
    ld ix,6
    add ix,sp
    ld a,(ix+0)
    cp 99
    jp nc,scheduler_invalid
    ld (requested_scroll),a
    inc ix
    inc ix
    call scheduler_args
    jp nc,scheduler_invalid
    ld (prepared_world),de
    ld a,(ix+PENDING)
    or a
    jp nz,scheduler_invalid
    ld a,(ix+SCROLL)
    cp 99
    jp nc,scheduler_invalid
    ld (ix+TX_SCROLL),a
    ld (ix+TX_KIND),0
    ld (ix+TX_SIZE),0
    ld c,(iy+Q_REV)
    ld b,(iy+Q_REV+1)
    ld (ix+TX_REV),c
    ld (ix+TX_REV+1),b
    ld a,(iy+Q_RESYNC)
    or a
    jr nz,prepare_recovery
    ld a,(requested_scroll)
    cp (ix+SCROLL)
    jp z,prepare_dirty
    dec a
    cp (ix+SCROLL)
    jp nz,scheduler_invalid
    inc a
    ld (ix+TX_SCROLL),a
    add a,31
    ld (ix+TX_KIND),1
    jr prepare_row

prepare_recovery:
    ld a,(ix+REC_ACTIVE)
    or a
    jr z,restart_recovery
    ld a,(ix+SCROLL)
    cp (ix+REC_SCROLL)
    jr nz,restart_recovery
    ld a,(ix+REC_REVISION)
    cp c
    jr nz,restart_recovery
    ld a,(ix+REC_REVISION+1)
    cp b
    jr z,recovery_cursor
restart_recovery:
    ld (ix+REC_ACTIVE),1
    ld (ix+REC_NEXT),0
    ld a,(ix+SCROLL)
    ld (ix+REC_SCROLL),a
    ld (ix+REC_REVISION),c
    ld (ix+REC_REVISION+1),b
recovery_cursor:
    ld a,(ix+REC_NEXT)
    cp 32
    jp nc,scheduler_invalid
    ld (ix+REC_PREPARED),1
    ld (ix+REC_ROW),a
    add a,(ix+SCROLL)
    ld (ix+TX_KIND),3
prepare_row:
    push af
    and 31
    ld b,a
    ld c,0
    call pl_world_tile_offset_regs
    set 7,h
    ld (ix+TX_ADDRESS),l
    ld (ix+TX_ADDRESS+1),h
    ld (ix+TX_SIZE),32
    push ix
    pop hl
    ld de,TX_BYTES
    add hl,de
    ex de,hl
    pop af
    cp 110
    jr nc,prepare_postmap
    ld b,a
    ld c,0
    call pl_world_tile_offset_regs
    ld bc,(prepared_world)
    add hl,bc
    ld bc,32
    ldir
    jr prepare_done
prepare_postmap:
    push ix
    push iy
    ld l,a
    ld h,0
    push hl
    push de
    call banked_call
    defw _pl_postmap_stage_row,6
    pop de
    pop de
    pop iy
    pop ix
    jr prepare_done

prepare_dirty:
    ld a,(iy+Q_COUNT)
    or a
    jr z,prepare_done
    ld e,a
    push iy
    pop hl
dirty_next:
    ld c,(hl)
    inc hl
    ld b,(hl)
    inc hl
    push hl
    ld a,(ix+SCROLL)
    call pl_world_ring_address_regs
    jr c,prepare_dirty_byte
    pop hl
    dec e
    jr nz,dirty_next
    jr prepare_done
prepare_dirty_byte:
    ld (ix+TX_ADDRESS),l
    ld (ix+TX_ADDRESS+1),h
    pop hl
    ld (ix+TX_X),c
    ld (ix+TX_Y),b
    call pl_world_tile_offset_regs
    ld de,(prepared_world)
    add hl,de
    ld a,(hl)
    ld (ix+TX_BYTES),a
    ld (ix+TX_KIND),2
    ld (ix+TX_SIZE),1
prepare_done:
    ld (ix+PENDING),1
    ld l,(ix+TX_KIND)
    ld h,0
    jp scheduler_return

_pl_pnt_frame_commit:
    push ix
    push iy
    ld ix,6
    add ix,sp
    call scheduler_args
    jp nc,scheduler_invalid
    ld a,(ix+PENDING)
    or a
    jp z,scheduler_invalid
    ld (ix+PENDING),0
    ld a,(ix+TX_REV)
    cp (iy+Q_REV)
    jr nz,stale_commit
    ld a,(ix+TX_REV+1)
    cp (iy+Q_REV+1)
    jr nz,stale_commit
    ld a,(ix+TX_KIND)
    cp 3
    jr z,commit_recovery
    ld b,a
    ld a,(iy+Q_RESYNC)
    or a
    jp nz,scheduler_invalid
    ld a,b
    cp 1
    jp z,commit_row
    cp 2
    jp z,commit_dirty
    jp scheduler_success
stale_commit:
    ld a,(ix+TX_KIND)
    cp 3
    jp nz,scheduler_invalid
    ld (ix+REC_ACTIVE),0
    jp scheduler_invalid
commit_recovery:
    ld a,(ix+REC_ACTIVE)
    and (ix+REC_PREPARED)
    and (iy+Q_RESYNC)
    jp z,scheduler_success
    ld (ix+REC_PREPARED),0
    ld a,(ix+REC_SCROLL)
    cp (ix+SCROLL)
    jr nz,abort_recovery
    ld a,(ix+REC_REVISION)
    cp (iy+Q_REV)
    jr nz,abort_recovery
    ld a,(ix+REC_REVISION+1)
    cp (iy+Q_REV+1)
    jr nz,abort_recovery
    ld a,(ix+REC_ROW)
    cp (ix+REC_NEXT)
    jr nz,abort_recovery
    inc a
    ld (ix+REC_NEXT),a
    cp 32
    jp nz,scheduler_success
    push iy
    call _pl_pnt_dirty_reset
    pop de
abort_recovery:
    ld (ix+REC_ACTIVE),0
    jp scheduler_success

commit_row:
    ld a,(ix+TX_SCROLL)
    ld (ix+SCROLL),a
    ld b,(iy+Q_COUNT)
    ld a,b
    or a
    jp z,scheduler_success
    ld c,0
    push iy
    pop hl
    push hl
    pop de
prune_row:
    inc hl
    ld a,(hl)
    sub (ix+SCROLL)
    jr c,prune_drop
    cp 31
    jr nc,prune_drop
    dec hl
    ld a,(hl)
    ld (de),a
    inc hl
    inc de
    ld a,(hl)
    ld (de),a
    inc de
    inc c
prune_drop:
    inc hl
    djnz prune_row
    ld (iy+Q_COUNT),c
    jp scheduler_success

commit_dirty:
    ld b,(iy+Q_COUNT)
    ld a,b
    or a
    jp z,scheduler_success
    push iy
    pop hl
scan_committed_tile:
    ld a,(hl)
    inc hl
    cp (ix+TX_X)
    jr nz,scan_next
    ld a,(hl)
    cp (ix+TX_Y)
    jr z,remove_committed_tile
scan_next:
    inc hl
    djnz scan_committed_tile
    jp scheduler_success
remove_committed_tile:
    dec (iy+Q_COUNT)
    dec b
    jp z,scheduler_success
    ld a,b
    add a,a
    ld c,a
    ld b,0
    ld d,h
    ld e,l
    dec de
    inc hl
    ldir
    jp scheduler_success

_pl_pnt_frame_abort_partial:
    push ix
    push iy
    ld ix,6
    add ix,sp
    ld e,(ix+0)
    ld d,(ix+1)
    ld a,d
    or e
    jp z,scheduler_invalid
    push de
    pop iy
    ld l,(ix+2)
    ld h,(ix+3)
    ld a,h
    or l
    jp z,scheduler_invalid
    push hl
    pop ix
    ld a,(ix+PENDING)
    or a
    jp z,scheduler_invalid
    ld (iy+Q_RESYNC),1
    ld (ix+PENDING),0
    ld (ix+TX_KIND),0
    ld (ix+REC_ACTIVE),0
    ld (ix+REC_PREPARED),0
scheduler_success:
    ld hl,1
    jp scheduler_return
scheduler_invalid:
    ld hl,0
scheduler_return:
    pop iy
    pop ix
    ret

; Stack cursor IX points to WORLD, dirty queue and scheduler, respectively.
; On success IX/IY are the scheduler and queue, DE is the WORLD byte plane.
scheduler_args:
    ld l,(ix+0)
    ld h,(ix+1)
    ld a,h
    or l
    ret z
    ld e,(hl)
    inc hl
    ld d,(hl)
    ld a,d
    or e
    ret z
    ld l,(ix+2)
    ld h,(ix+3)
    ld a,h
    or l
    ret z
    push hl
    pop iy
    ld l,(ix+4)
    ld h,(ix+5)
    ld a,h
    or l
    ret z
    push hl
    pop ix
    scf
    ret

SECTION bss_compiler
requested_scroll: defb 0
prepared_world: defw 0
