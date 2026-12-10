; Ending actor walk, egg bounce, sliding panel and score reveal.
SECTION CODE_1
PUBLIC _pl_ending_begin, _pl_ending_begin_bitmap, _pl_ending_step
PUBLIC _pl_ending_bears, _pl_ending_active, _pl_ending_done
PUBLIC _pl_ending_egg_visible, _pl_ending_bears_react
PUBLIC _pl_ending_size, _pl_ending_bytes, _pl_ending_address
EXTERN pl_psg_request
EXTERN banked_call, _pl_round_score_add, _pl_round_score_finish
EXTERN _pl_round_time_fp, _pl_preview_egg_world_y
EXTERN _pl_preview_egg_x_fp, _pl_preview_egg_x
EXTERN _sms2msx_vdp_upload_ram_atomic
EXTERN ending_first_vram, ending_patterns, ending_patterns_end, ending_colors
EXTERN ending_panel, ending_score, ending_time, ending_digits

defc BEAR_SIZE = 6

_pl_ending_begin:
    xor a
    jr ending_begin
_pl_ending_begin_bitmap:
    ld a,1
ending_begin:
    push af
    ld hl,4
    add hl,sp
    ld e,(hl)
    inc hl
    ld d,(hl)
    ld (ending_scroll),de
    ld hl,(_pl_preview_egg_world_y)
    or a
    sbc hl,de
    ld a,l
    and 0f0h
    ld h,a
    ld l,0
    ld (egg_y_fp),hl
    ld l,h
    ld h,0
    add hl,de
    ld (_pl_preview_egg_world_y),hl
    ld hl,(_pl_preview_egg_x_fp)
    ld (egg_x_fp),hl
    ld hl,0
    ld (egg_vy),hl
    ld (hold),hl
    ld (panel_stage),hl
    ld (rows_sent),hl
    xor a
    ld (score_rows),a
    ld (_pl_ending_done),a
    ld (_pl_ending_bears_react),a
    ld (_pl_ending_size),a
    inc a
    ld (_pl_ending_active),a
    ld (_pl_ending_egg_visible),a
    push ix
    ld ix,_pl_ending_bears
    ld b,3
    xor a
init_bears:
    ld (ix+0),0
    ld (ix+1),0f8h
    ld (ix+2),a
    ld (ix+3),0
    ld (ix+4),0
    ld (ix+5),1
    ld de,BEAR_SIZE
    add ix,de
    add a,28
    djnz init_bears
    pop ix
    pop af
    or a
    jr nz,finish_score
    ld de,ending_first_vram
    ld b,3
upload_third:
    push bc
    push de
    ld hl,ending_patterns
    call upload_art
    pop de
    push de
    ld a,d
    add a,60h
    ld d,a
    ld hl,ending_colors
    call upload_art
    pop hl
    ld de,800h
    add hl,de
    ex de,hl
    pop bc
    djnz upload_third
finish_score:
    call banked_call
    defw _pl_round_score_finish,6
    ret

upload_art:
    ld bc,0
    push bc
    push de
    push hl
    ld hl,ending_patterns_end-ending_patterns
    push hl
    call _sms2msx_vdp_upload_ram_atomic
    pop hl
    pop hl
    pop hl
    pop hl
    ret

_pl_ending_step:
    xor a
    ld (_pl_ending_size),a
    ld a,(_pl_ending_done)
    or a
    ret nz
    ld a,(panel_stage)
    or a
    jp nz,stage_panel
    push ix
    ld ix,_pl_ending_bears
    ld b,3
step_bear:
    ld a,(ix+5)
    or a
    jr z,next_bear
    ld a,(ix+2)
    or a
    jr z,move_bear
    dec (ix+2)
    jr next_bear
move_bear:
    ld l,(ix+0)
    ld h,(ix+1)
    ld de,80h
    or a
    sbc hl,de
    ld (ix+0),l
    ld (ix+1),h
    inc (ix+4)
    ld a,(ix+4)
    cp 8
    jr nz,bear_position
    ld (ix+4),0
    ld a,(ix+3)
    inc a
    and 3
    ld (ix+3),a
bear_position:
    ld a,h
    cp 8
    jr nc,next_bear
    ld (ix+5),0
next_bear:
    ld de,BEAR_SIZE
    add ix,de
    djnz step_bear
    pop ix
    ld a,(_pl_ending_bears_react)
    or a
    jr nz,move_egg
    ld a,(_pl_ending_bears+BEAR_SIZE+5)
    or a
    jr z,check_last_bear
    ld a,(egg_y_fp+1)
    ld b,a
    sub 14
    ld c,160
    ld d,176
    call intersects
    jr nc,check_last_bear
    ld a,(_pl_ending_bears+BEAR_SIZE+1)
    add a,4
    ld c,a
    add a,4
    ld d,a
    ld a,(egg_x_fp+1)
    add a,7
    ld b,a
    sub 14
    call intersects
    jr nc,check_last_bear
    ld a,1
    ld (_pl_ending_bears_react),a
    call bounce
move_egg:
    ld a,(_pl_ending_egg_visible)
    or a
    jr z,check_last_bear
    ld hl,(egg_x_fp)
    ld de,80h
    or a
    sbc hl,de
    ld (egg_x_fp),hl
    ld a,h
    ld (_pl_preview_egg_x),a
    cp 8
    jr nc,egg_vertical
    xor a
    ld (_pl_ending_egg_visible),a
egg_vertical:
    ld hl,(egg_vy)
    ld de,20h
    add hl,de
    ld (egg_vy),hl
    ld de,(egg_y_fp)
    add hl,de
    ld (egg_y_fp),hl
    ld a,h
    cp 0b1h
    call nc,bounce
    ld a,(egg_y_fp+1)
    ld l,a
    ld h,0
    ld de,(ending_scroll)
    add hl,de
    ld (_pl_preview_egg_world_y),hl
check_last_bear:
    ld a,(_pl_ending_bears+2*BEAR_SIZE+5)
    or a
    ret nz
    inc a
    ld (panel_stage),a
    ld a,8
    ld (panel_clock),a
stage_panel:
    ld a,(panel_stage)
    cp 6
    jr nc,send_panel
    ld hl,panel_clock
    dec (hl)
    jr nz,send_panel
    xor a
    ld (rows_sent),a
    ld a,(panel_stage)
    ld (rows_pending),a
    cp 5
    jr nz,panel_advance
    ld a,92h
    call pl_psg_request
    ld a,5
    ld hl,180h
    ld (hold),hl
panel_advance:
    inc a
    ld (panel_stage),a
    ld a,8
    ld (panel_clock),a
send_panel:
    ld a,(rows_pending)
    or a
    jr z,advance_hold
    dec a
    ld (rows_pending),a
    ld a,(rows_sent)
    ld c,a
    inc a
    ld (rows_sent),a
    ld a,(panel_stage)
    neg
    add a,6
    add a,c
    call stage_row
advance_hold:
    ld hl,(hold)
    ld a,h
    or l
    jr z,send_score
    dec hl
    ld (hold),hl
    ld a,h
    or l
    jr nz,score_threshold
    inc a
    ld (_pl_ending_done),a
score_threshold:
    ld a,h
    dec a
    or l
    jr nz,send_score
    ld hl,4
    push hl
    call banked_call
    defw _pl_round_score_add,6
    pop hl
    ld a,2
    ld (score_rows),a
send_score:
    ld a,(score_rows)
    or a
    ret z
    dec a
    ld (score_rows),a
    jr z,send_time
    ld c,1
    ld a,c
    call stage_row
    ld de,_pl_ending_bytes+11
    ld hl,ending_score
    ld bc,6
    ldir
    ret
send_time:
    ld c,3
    ld a,c
    call stage_row
    ld de,_pl_ending_bytes+11
    ld hl,ending_time
    ld bc,5
    ldir
    ld a,(_pl_round_time_fp+1)
    cp 100
    jr c,time_digits
    ld a,99
time_digits:
    ld b,0
time_tens:
    cp 10
    jr c,time_units
    sub 10
    inc b
    jr time_tens
time_units:
    push af
    ld a,b
    call digit
    ld (_pl_ending_bytes+16),a
    pop af
    call digit
    ld (_pl_ending_bytes+17),a
    ret

digit:
    ld hl,ending_digits
    ld e,a
    ld d,0
    add hl,de
    ld a,(hl)
    ret

; A=first, B=last, C=low, D=high. Carry signals intersection.
intersects:
    cp c
    jr nc,intersects_high
    ld a,b
    cp c
    ccf
    ret
intersects_high:
    cp d
    ret

bounce:
    ld hl,0b000h
    ld (egg_y_fp),hl
    ld hl,0fe00h
    ld (egg_vy),hl
    ret

; C is the destination row and A the source row.
stage_row:
    push af
    ld hl,(ending_scroll)
    ld a,l
    and 0f8h
    rrca
    rrca
    rrca
    add a,14
    add a,c
    and 31
    ld l,a
    ld h,0
    add hl,hl
    add hl,hl
    add hl,hl
    add hl,hl
    add hl,hl
    ld de,8005h
    add hl,de
    ld (_pl_ending_address),hl
    pop af
    ld hl,ending_panel
    ld de,22
    or a
    jr z,row_source
    ld b,a
row_offset:
    add hl,de
    djnz row_offset
row_source:
    ld de,_pl_ending_bytes
    ld bc,22
    ldir
    ld a,22
    ld (_pl_ending_size),a
    ret

SECTION bss_compiler
_pl_ending_bears: defs 3*BEAR_SIZE
_pl_ending_active: defs 1
_pl_ending_done: defs 1
_pl_ending_egg_visible: defs 1
_pl_ending_bears_react: defs 1
_pl_ending_size: defs 1
_pl_ending_bytes: defs 22
_pl_ending_address: defs 2
ending_scroll: defs 2
egg_x_fp: defs 2
egg_y_fp: defs 2
egg_vy: defs 2
hold: defs 2
panel_stage: defs 1
panel_clock: defs 1
rows_sent: defs 1
rows_pending: defs 1
score_rows: defs 1
