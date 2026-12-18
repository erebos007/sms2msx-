; Transfer the short immutable record list before the overlap HMMM.
; Both pools have identical slot geometry. No saved pixel transfer is needed.
snapshot_begin:
IFDEF SNAPSHOT_EMPTY
    xor a
    ld (snapshot_pool),a
ENDIF
    ld a,(used)
    or a
    ret z
IFDEF SNAPSHOT_EMPTY
    call intersects_stripe
    ret z
ENDIF
    ld a,(live_pool)
    and 2
IFDEF SNAPSHOT_EMPTY
    or $80
ENDIF
    ld (snapshot_pool),a
    ld a,3
    out ($99),a
    ld a,$8e
    out ($99),a
    ld a,$e0
    out ($99),a
    ld a,$77
    out ($99),a
    ld hl,$e7b0
    ld a,(used)
    add a,a
    ld b,a
    ld c,$98
    otir
    jp snapshot_reset_r14

IFDEF SNAPSHOT_EMPTY
; Return NZ iff at least one backed-up 10x16 rectangle overlaps the
; 240-pixel source stripe. For an empty intersection no pool is reserved.
intersects_stripe:
    ld b,a
    ld hl,$e7b0
    ld a,(command)
    ld c,a
    ld a,(command+2)
    ld d,a
    ld a,(command+10)
    add a,d
    ld e,a
intersect_next:
    ld a,(hl)
    and $fe
    inc hl
    bit 4,c
    jr z,intersect_right
    cp 8
    jr c,intersect_skip
    jr intersect_y
intersect_right:
    cp 240
    jr nc,intersect_skip
intersect_y:
    ld a,(hl)
    cp e
    jr nc,intersect_skip
    add a,16
    cp d
    jr z,intersect_skip
    jr nc,intersect_hit
intersect_skip:
    inc hl
    djnz intersect_next
    xor a
    ret
intersect_hit:
    or 1
    ret
ENDIF

; Read record A (X,Y) into C,B without touching the live list.
snapshot_read_record:
    add a,a
    add a,$e0
    ld e,a
    ld a,3
    out ($99),a
    ld a,$8e
    out ($99),a
    ld a,e
    out ($99),a
    ld a,$37
    out ($99),a
    nop
    nop
    in a,($98)
    and $fe
    ld c,a
    nop
    in a,($98)
    ld b,a
snapshot_reset_r14:
    xor a
    out ($99),a
    ld a,$8e
    out ($99),a
    ret

; Old front restoration uses its live pool. If the pending stripe also
; owns that pool, the next generation writes into the other pool.
paint_erase:
    ; A suspended cleanup may have left clipped dimensions in cmd. The
    ; original painter's erase assumes a full 16-row backup rectangle.
    ld a,(state)
    or a
    call nz,init
    call erase_original
    ld a,(state)
    or a
    ret z
    ld a,(snapshot_pool)
    ld hl,live_pool
    xor (hl)
    and 2
    ret nz
    ld a,(hl)
    xor 2
    ld (hl),a
    ret

live_backup_y:
    ld a,(live_pool)
    and 2
    xor 3
    ld h,a
    ld l,$f0
    ret

; Offer at most one idle presentation window for each pending stripe.
; The next service must progress cleanup even if a presentation was skipped.
snapshot_service:
    call ce_status
    ret nz
    ld a,(state)
    cp $80
    jp z,clean_service
    ld hl,snapshot_pool
    bit 6,(hl)
    jp nz,clean_service
    ld a,($c143)
    or a
    jp z,clean_service
    set 6,(hl)
    ret
