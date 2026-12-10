; SMS Bonus_Collect and Bonus_FlyAway. MapRow advances by 16 pixels.
SECTION CODE_5
PUBLIC _pl_round_bonuses, _pl_round_bonus_reset, _pl_round_bonus_service
PUBLIC _pl_round_bonus_reveal, pl_bonus_frozen, pl_bonus_reverse
EXTERN pl_campaign_bonuses, pl_editor_active
EXTERN _pl_round_number, _pl_round_score_add, banked_call
EXTERN pl_bonus_round1, pl_bonus_round2, pl_bonus_curve
EXTERN _penguin, _pl_round_time_fp, _pl_preview_egg_marker_screen_y
EXTERN _pl_onegg_jump_modifier, pl_psg_request

defc SLOT_COUNT = 4
defc SLOT_BYTES = 12
defc BONUS_Y = 0
defc BONUS_X = 2
defc BONUS_STATE = 3
defc BONUS_TIMER = 4
defc BONUS_KIND = 5
defc BONUS_ANCHOR_X = 6
defc BONUS_ANCHOR_Y = 7
defc BONUS_ORIENTATION = 9
defc BONUS_FRAME = 10
defc BONUS_CLOCK = 11

_pl_round_bonus_reset:
    ld hl,_pl_round_bonuses
    ld de,_pl_round_bonuses+1
    ld bc,SLOT_COUNT*SLOT_BYTES-1
    ld (hl),0
    ldir
    xor a
    ld (pl_bonus_frozen),a
    ld (pl_bonus_reverse),a
    ld hl,pl_campaign_bonuses
    ld a,(pl_editor_active)
    or a
    jr nz,skip_start_rows
    ld hl,pl_bonus_round1
    ld a,(_pl_round_number)
    cp 2
    jr c,skip_start_rows
    ld hl,pl_bonus_round2
    jr z,skip_start_rows
    ld hl,pl_campaign_bonuses
skip_start_rows:
    ld a,(hl)
    cp 13
    jr nc,save_spawn_pointer
    inc hl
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
    jp z,next_slot
    cp 2
    jr nz,bonus_viewport
    ld a,(ix+BONUS_KIND)
    cp 36h
    jr nz,bonus_viewport
    ld a,(iy+0)
    or a
    jp z,next_slot
    push bc
    call special_tick
    pop bc
    jp next_slot
bonus_viewport:
    ld a,(ix+BONUS_STATE)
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
    ld a,(ix+BONUS_KIND)
    cp 3ah
    jr nc,fly_away
    push bc
    call collect_bonus
    pop bc
    jr next_slot
fly_away:
    ld a,(ix+BONUS_TIMER)
    or a
    jr nz,fly_move
    call pl_psg_request_bonus
fly_move:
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
    ld a,(ix+BONUS_KIND)
    cp 3ah
    ld hl,3
    jr z,fly_score
    ld l,9
fly_score:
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
    dec b
    jp nz,service_slot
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
    inc hl
    jr spawn_due
spawn_slot:
    ld a,(hl)
    inc hl
    ld (ix+BONUS_STATE),1
    ld (ix+BONUS_TIMER),0
    ld (ix+BONUS_FRAME),0
    ld (ix+BONUS_CLOCK),0
    ld (ix+BONUS_ORIENTATION),0
    ld e,(hl)
    ld (ix+BONUS_X),e
    inc hl
    ld e,(hl)
    ld (ix+BONUS_KIND),e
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

; Bonus_Special 4266h: rise for 48 ticks, follow the 64-point path,
; then reverse the controls and remove the actor on the next tick.
special_tick:
    inc (ix+BONUS_CLOCK)
    ld a,(ix+BONUS_CLOCK)
    cp 5
    jr c,special_phase
    ld (ix+BONUS_CLOCK),0
    ld a,(ix+BONUS_FRAME)
    xor 1
    ld (ix+BONUS_FRAME),a
special_phase:
    ld a,(ix+BONUS_TIMER)
    cp 48
    jr c,special_rise
    cp 112
    jr c,special_curve
    ld a,1
    ld (pl_bonus_reverse),a
    xor a
    ld (pl_bonus_frozen),a
    call pl_psg_request_bonus
    jp remove_bonus
special_rise:
    ld a,1
    ld (pl_bonus_frozen),a
    bit 0,(ix+BONUS_TIMER)
    jr nz,special_rise_timer
    ld l,(ix+BONUS_Y)
    ld h,(ix+BONUS_Y+1)
    dec hl
    ld (ix+BONUS_Y),l
    ld (ix+BONUS_Y+1),h
special_rise_timer:
    inc (ix+BONUS_TIMER)
    ld a,(ix+BONUS_TIMER)
    cp 48
    ret nz
    ld a,(ix+BONUS_Y)
    ld (ix+BONUS_ANCHOR_Y),a
    ld a,(ix+BONUS_Y+1)
    ld (ix+BONUS_ANCHOR_Y+1),a
    ld a,(_penguin+1)
    add a,8
    cp (ix+BONUS_X)
    ld a,-8
    jr c,special_anchor_x
    ld (ix+BONUS_ORIENTATION),1
    ld a,8
special_anchor_x:
    add a,(ix+BONUS_X)
    ld (ix+BONUS_ANCHOR_X),a
    ret
special_curve:
    sub 48
    add a,a
    add a,(ix+BONUS_ORIENTATION)
    ld e,a
    ld d,0
    ld hl,pl_bonus_curve
    add hl,de
    ld a,(hl)
    add a,(ix+BONUS_ANCHOR_X)
    ld (ix+BONUS_X),a
    inc hl
    inc hl
    ld e,(hl)
    ld a,e
    add a,a
    sbc a,a
    ld d,a
    ld l,(ix+BONUS_ANCHOR_Y)
    ld h,(ix+BONUS_ANCHOR_Y+1)
    add hl,de
    ld (ix+BONUS_Y),l
    ld (ix+BONUS_Y+1),h
    inc (ix+BONUS_TIMER)
    ret

; Bonus_Collect at 4219h uses a point against the Penguin's half-open
; body box, with the original -14/+0 foot and -7/+7 center-X bounds.
collect_bonus:
    ld l,(ix+BONUS_Y)
    ld h,(ix+BONUS_Y+1)
    ld de,(_penguin+5)
    inc de
    inc de
    or a
    sbc hl,de
    ld a,h
    or a
    ret nz
    ld a,l
    cp 14
    ret nc
    ld a,(_penguin+1)
    inc a
    ld b,a
    ld a,(ix+BONUS_X)
    cp b
    ret c
    sub b
    cp 14
    ret nc
    call pl_psg_request_bonus
    ld a,(ix+BONUS_KIND)
    cp 37h
    jr z,bonus_time
    cp 38h
    jr z,bonus_marker
    ld a,1
    ld (_pl_onegg_jump_modifier),a
    jp remove_bonus
bonus_time:
    ld hl,(_pl_round_time_fp)
    ld de,1400h
    add hl,de
    ld (_pl_round_time_fp),hl
    jp remove_bonus
bonus_marker:
    ld hl,_pl_preview_egg_marker_screen_y
    ld a,(hl)
    add a,16
    ld (hl),a
remove_bonus:
    ld (ix+BONUS_STATE),0
    ret

pl_psg_request_bonus:
    ld a,8eh
    jp pl_psg_request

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
pl_bonus_frozen: defs 1
pl_bonus_reverse: defs 1
