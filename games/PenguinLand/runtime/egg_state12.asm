; State 12 terrain/actor gate, SMS 07A6h and 15EEh–1613h.
SECTION CODE_4
PUBLIC _pl_egg12_probe, _pl_egg12_commit_state13

defc EGG12_NONZERO = 0
defc EGG12_OVERLAP = 1
defc EGG12_UNKNOWN = 2
defc EGG12_ELIGIBLE = 3
defc EGG12_INVALID = 4

_pl_egg12_probe:
    push ix
    ld ix,4
    add ix,sp
    ld l,(ix+0)
    ld h,(ix+1)
    ld a,h
    or l
    jp z,egg12_no_decision
    xor a
    ld (hl),a
    inc hl
    ld (hl),a
    inc hl
    ld (hl),a
    inc hl
    ld (hl),EGG12_INVALID
    ld a,(ix+12)
    cp 12h
    jp nz,egg12_no_decision
    ld a,(ix+6)
    or (ix+7)
    jp z,egg12_no_decision

    ld a,(ix+10)
    sub 5
    call egg12_query
    ld e,(ix+0)
    ld d,(ix+1)
    ld (de),a
    ld a,(ix+10)
    add a,5
    call egg12_query
    ld l,(ix+0)
    ld h,(ix+1)
    ld b,(hl)
    inc hl
    ld (hl),a
    ld c,a
    or b
    and 0e0h
    jr z,egg12_actor_pool
    ld a,b
    cp 90h
    jr nz,egg12_nonzero
    ld a,c
    cp 90h
    jr nz,egg12_nonzero
egg12_actor_pool:
    inc hl                    ; decision.checked_slots
    ld e,(ix+2)
    ld d,(ix+3)
    ld a,d
    or e
    jr z,egg12_unknown
    ld b,3
egg12_actor_next:
    ld a,(de)
    inc de
    or a
    jr z,egg12_actor_skip
    ld a,(de)
    or a
    jr z,egg12_unknown
    inc (hl)
    inc de
    ld a,(de)
    or a
    jr nz,egg12_overlap
    jr egg12_actor_advance
egg12_actor_skip:
    inc de
egg12_actor_advance:
    inc de
    djnz egg12_actor_next
    ld a,EGG12_ELIGIBLE
    jr egg12_set_route
egg12_nonzero:
    xor a
    jr egg12_set_route
egg12_overlap:
    ld a,EGG12_OVERLAP
    jr egg12_set_route
egg12_unknown:
    ld a,EGG12_UNKNOWN
egg12_set_route:
    ld l,(ix+0)
    ld h,(ix+1)
    inc hl
    inc hl
    inc hl
    ld (hl),a
    ld l,a
    ld h,0
    pop ix
    ret
egg12_no_decision:
    ld hl,EGG12_INVALID
    pop ix
    ret

; A = wrapped X. Call the regular three-argument terrain callback.
egg12_query:
    push ix
    ld l,a
    ld h,0
    push hl
    ld l,(ix+8)
    ld h,(ix+9)
    push hl
    ld l,(ix+4)
    ld h,(ix+5)
    push hl
    ld l,(ix+6)
    ld h,(ix+7)
    call egg12_indirect
    pop de
    pop de
    pop de
    pop ix
    ld a,l
    and 0f0h
    ret
egg12_indirect:
    jp (hl)

_pl_egg12_commit_state13:
    ld hl,2
    add hl,sp
    ld a,(hl)
    or a
    jr z,egg12_cannot_commit
    inc hl
    inc hl
    ld c,(hl)
    inc hl
    ld b,(hl)
    ld a,b
    or c
    jr z,egg12_cannot_commit
    inc hl
    ld e,(hl)
    inc hl
    ld d,(hl)
    ld a,d
    or e
    jr z,egg12_cannot_commit
    ld a,(de)
    cp 12h
    jr nz,egg12_cannot_commit
    inc bc
    inc bc
    inc bc
    ld a,(bc)
    cp EGG12_ELIGIBLE
    jr nz,egg12_cannot_commit
    ld a,13h
    ld (de),a
    ld hl,1
    ret
egg12_cannot_commit:
    ld hl,0
    ret
