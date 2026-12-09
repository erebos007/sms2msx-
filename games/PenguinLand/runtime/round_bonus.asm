; Bonus state 3Ah. MapRow advances in 16-pixel steps and the revealed
; actor rises at half a pixel per service before awarding the source score award.
SECTION CODE_5
PUBLIC _pl_round_bonuses, _pl_round_bonus_reset, _pl_round_bonus_service
PUBLIC _pl_round_bonus_reveal
EXTERN _pl_round_number, _pl_round_score_add, banked_call
EXTERN pl_bonus_round1, pl_bonus_round2

defc SLOT_COUNT = 4
defc SLOT_BYTES = 5
defc BONUS_Y = 0
defc BONUS_X = 2
defc BONUS_STATE = 3
defc BONUS_TIMER = 4

_pl_round_bonus_reset:
    ld hl,_pl_round_bonuses
    ld de,_pl_round_bonuses+1
    ld bc,SLOT_COUNT*SLOT_BYTES-1
    ld (hl),0
    ldir
    ld hl,pl_bonus_round1
    ld a,(_pl_round_number)
    cp 2
    jr nz,skip_start_rows
    ld hl,pl_bonus_round2
skip_start_rows:
    ld a,(hl)
    cp 13
    jr nc,save_spawn_pointer
    inc hl
    inc hl
    jr skip_start_rows
save_spawn_pointer:
    ld (spawn_pointer),hl
    ret

_pl_round_bonus_service:
    push iy
    push ix
    ld iy,6
    add iy,sp
    ld ix,_pl_round_bonuses
    ld b,SLOT_COUNT
service_slot:
    ld a,(ix+BONUS_STATE)
    or a
    jr z,next_slot
    ld l,(ix+BONUS_Y)
    ld h,(ix+BONUS_Y+1)
    ld e,(iy+2)
    ld d,(iy+3)
    or a
    sbc hl,de
    jr c,clear_slot
    cp 2
    jr nz,next_slot
    ld a,(iy+0)
    or a
    jr z,next_slot
    bit 0,(ix+BONUS_TIMER)
    jr nz,advance_timer
    ld l,(ix+BONUS_Y)
    ld h,(ix+BONUS_Y+1)
    dec hl
    ld (ix+BONUS_Y),l
    ld (ix+BONUS_Y+1),h
advance_timer:
    inc (ix+BONUS_TIMER)
    ld a,(ix+BONUS_TIMER)
    cp 80h
    jr nz,next_slot
    push bc
    ld hl,3
    push hl
    call banked_call
    defw _pl_round_score_add
    defw 6
    pop hl
    pop bc
clear_slot:
    ld (ix+BONUS_STATE),0
next_slot:
    ld de,SLOT_BYTES
    add ix,de
    djnz service_slot
    ld a,(iy+2)
    and 0f0h
    or (iy+3)
    rrca
    rrca
    rrca
    rrca
    add a,12
    ld c,a
    ld hl,(spawn_pointer)
spawn_due:
    ld a,c
    cp (hl)
    jr c,spawn_done
    ld ix,_pl_round_bonuses
    ld de,SLOT_BYTES
    ld b,SLOT_COUNT
find_slot:
    ld a,(ix+BONUS_STATE)
    or a
    jr z,spawn_slot
    add ix,de
    djnz find_slot
    inc hl
    inc hl
    jr spawn_due
spawn_slot:
    ld a,(hl)
    inc hl
    ld (ix+BONUS_STATE),1
    ld (ix+BONUS_TIMER),0
    ld e,(hl)
    ld (ix+BONUS_X),e
    inc hl
    ld e,a
    ld d,0
    ex de,hl
    add hl,hl
    add hl,hl
    add hl,hl
    add hl,hl
    ld bc,24
    add hl,bc
    ld (ix+BONUS_Y),l
    ld (ix+BONUS_Y+1),h
    ex de,hl
    ld a,(iy+2)
    and 0f0h
    or (iy+3)
    rrca
    rrca
    rrca
    rrca
    add a,12
    ld c,a
    jr spawn_due
spawn_done:
    ld (spawn_pointer),hl
    pop ix
    pop iy
    ret

_pl_round_bonus_reveal:
    push ix
    ld ix,4
    add ix,sp
    ld c,(ix+0)
    ld d,(ix+2)
    ld ix,_pl_round_bonuses
    ld b,SLOT_COUNT
reveal_slot:
    ld a,(ix+BONUS_STATE)
    cp 1
    jr nz,reveal_next
    ld a,(ix+BONUS_X)
    rrca
    rrca
    rrca
    and 1eh
    cp d
    jr nz,reveal_next
    ld a,(ix+BONUS_Y)
    and 0f0h
    ld e,a
    ld a,(ix+BONUS_Y+1)
    or e
    rrca
    rrca
    rrca
    and 0feh
    cp c
    jr nz,reveal_next
    ld (ix+BONUS_STATE),2
reveal_next:
    push bc
    ld bc,SLOT_BYTES
    add ix,bc
    pop bc
    djnz reveal_slot
    pop ix
    ret

SECTION bss_compiler
_pl_round_bonuses: defs SLOT_COUNT*SLOT_BYTES
spawn_pointer: defs 2
