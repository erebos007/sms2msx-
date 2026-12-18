IFDEF GNG_LANCE_SHARED
org $8400
defc pair_cached=$e7a3
ELSE
IFDEF GNG_SOURCE_CACHE
org $8400
defc source_valid=$e7a1
defc pair_reuse=$e7a3
ELSE
org $8381
ENDIF
ENDIF
IFNDEF SPRITE_CELL
defc SPRITE_CELL=$85ab
defc SPRITE_PATTERNS=$85a2
defc SPRITE_PAGE=$85a4
defc SPRITE_COLOUR_TAIL=$85e8
ENDIF
; Default lance: source patterns 32 and 30 share a row ink wherever both
; masks are nonzero. Right-first SMS order -> one 16x16 slot, left=30.
; All other patterns, weapons, zones, and non-adjacent cells use the old path.
; Fixed entry in bank32. HL points to next SMS triplet, DE to SAT pattern.
merge_lance:
    cp 32
    jr nz,single_cell
    ld a,($e760)
    or a
    jr z,restore_cell
    ld a,($c041)
    or a
    jr nz,restore_cell
    ld a,(hl)
    cp $d0
    jr z,restore_cell
    push hl
    dec hl
    dec hl
    dec hl
    cp (hl)
    inc hl
    ld c,(hl)
    pop hl
    jr nz,restore_cell
    inc hl
    ld a,(hl)
    add a,8
    inc hl
    cp c
    jr nz,rewind_cell
    ld a,(hl)
    cp 30
    jr nz,rewind_cell
IFDEF GNG_LANCE_SHARED
    ld a,(pair_cached)
    cp $ff
    jr nz,compatible
ENDIF
IFDEF GNG_SOURCE_CACHE
    call pair_cache_check
    jr z,source_compatible
ENDIF
    call $9fc2
    jr nz,rewind_cell
IFDEF GNG_SOURCE_CACHE
source_compatible:
ENDIF
IFDEF GNG_LANCE_SHARED
compatible:
ENDIF
    dec e
    ld a,(de)
    sub 8
    jr c,wrap_cell
    ld (de),a
    dec e
IFDEF GNG_SOURCE_CACHE
    inc e
    inc e
    inc e
    ld a,1
    ld (de),a
    dec e
    dec e
    dec e
ENDIF
    inc hl
    push hl
IFDEF GNG_LANCE_DIRECT
IFDEF GNG_SOURCE_CACHE
    ld a,(pair_reuse)
IFDEF GNG_PLAYER_STAGE
    and 1
ELSE
    or a
ENDIF
    jr nz,pair_uploaded
ENDIF
IFDEF GNG_LANCE_SHARED
    ld a,(pair_cached)
    cp $ff
    jr z,first_pair
    call reuse_pair
    jr pair_uploaded
first_pair:
    ld a,e
    ld (pair_cached),a
ENDIF
    call upload_pair
pair_uploaded:
    pop hl
    ret
ELSE
    ld a,30
    call SPRITE_CELL
    ; Cell uploaded left mask, zero right half and line inks of 30.
    ; Copy the live source 32 mask to its right half.
    ; lance_compat saved the checked right mask in the second half of the
    ; 32-byte scratch area in the fast profile; cell only uses FB80..FB8F.
IFNDEF GNG_LANCE_FAST
    xor a
    out ($99),a
    ld a,$39
    out ($99),a
    ld hl,$fb80
    ld bc,$1098
    inir
ENDIF
    call SPRITE_PATTERNS
    ld l,e
    ld h,0
    add hl,hl
    add hl,hl
    add hl,hl
    ld a,l
    add a,16
    out ($99),a
    ld a,h
    or $40
    out ($99),a
IFDEF GNG_LANCE_FAST
    ld hl,$fb90
ELSE
    ld hl,$fb80
ENDIF
    ld b,16
    otir
    xor a
    call SPRITE_PAGE
    pop hl
    ret
ENDIF
wrap_cell:
    inc e
rewind_cell:
    dec hl
    dec hl
restore_cell:
    ld a,32
single_cell:
    push hl
    dec e
    dec e
    call SPRITE_CELL
    pop hl
    ret
IFDEF GNG_LANCE_DIRECT
; FB90 already holds the compatibility-checked right mask. Read the left
; into FB80, write both halves consecutively and reuse cell's SCT tail.
upload_pair:
    ld hl,$eff0
    push hl
    ld a,$f0
    out ($99),a
    ld a,$38
    out ($99),a
    ld hl,$fb80
    ld bc,$1098
    inir
    call SPRITE_PATTERNS
    ld l,e
    ld h,0
    add hl,hl
    add hl,hl
    push hl
    add hl,hl
    ld a,l
    out ($99),a
    ld a,h
    or $40
    out ($99),a
    ld hl,$fb80
    ld b,32
    otir
    xor a
    jp SPRITE_COLOUR_TAIL                 ; restore R14, upload left SCT, unwind pointers
ENDIF

IFDEF GNG_LANCE_SHARED
; All merged default-lance cells share source masks during this DI-owned
; publication. Reuse its first validated pattern, retaining per-SAT inks.
reuse_pair:
    inc e
    inc e
    ld (de),a
    dec e
    dec e
    ld hl,$eff0
    push hl
    ld l,e
    ld h,0
    add hl,hl
    add hl,hl
    push hl
    xor a
    jp SPRITE_COLOUR_TAIL
ENDIF
IFDEF GNG_SOURCE_CACHE
; A paired cell has odd metadata 1; regular cells have even source IDs.
; Only a previously compatible pair in this source generation can bypass
; the mask/ink compatibility check and the complete 48-byte upload.
pair_cache_check:
IFDEF GNG_PLAYER_STAGE
    ld a,(pair_reuse)
    and $fe
ELSE
    xor a
ENDIF
    ld (pair_reuse),a
    ld a,(source_valid)
    or a
    jr z,pair_cache_miss
    ld a,($e736)
    cp e
    jr c,pair_cache_miss
    jr z,pair_cache_miss
    ld a,e
    inc a
    out ($99),a
    ld a,$1e
    out ($99),a
    nop
    nop
    in a,($98)
    cp 1
    ret nz
IFDEF GNG_PLAYER_STAGE
    ld a,(pair_reuse)
    or 1
    ld (pair_reuse),a
    xor a
ELSE
    ld (pair_reuse),a
ENDIF
    ret
pair_cache_miss:
    inc a
    or a
    ret
ENDIF