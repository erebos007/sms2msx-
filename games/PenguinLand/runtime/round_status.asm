; Time_Update and Score_Table (1EB2h), adapted to the MSX round state.
SECTION CODE_6
PUBLIC _pl_round_time_reset, _pl_round_time_tick
PUBLIC _pl_round_score_add, _pl_round_score_finish

_pl_round_time_reset:
    xor a
    ld (timer_active),a
    ld hl,0
    ld (_pl_round_time_fp),hl
    ret

_pl_round_time_tick:
    ld a,(timer_active)
    or a
    jr nz,time_count_down
    inc a
    ld (timer_active),a
    ld hl,6400h
    jr time_save
time_count_down:
    ld hl,(_pl_round_time_fp)
    ld a,h
    or l
    ret z
    dec hl
    dec hl
time_save:
    ld (_pl_round_time_fp),hl
    ret

_pl_round_score_add:
    ld hl,2
    add hl,sp
    ld a,(hl)
    cp 10
    ret nc
    ld l,a
    ld h,0
    ld e,a
    ld d,0
    add hl,hl
    add hl,de
    ld de,score_awards
    add hl,de
score_add_bcd:
    ld de,_pl_round_score_bcd
    ld b,3
    or a
score_next_byte:
    ld a,(de)
    adc a,(hl)
    daa
    ld (de),a
    inc de
    inc hl
    djnz score_next_byte
    ret

_pl_round_score_finish:
    ld a,(_pl_round_time_fp+1)
    or a
    ret z
    ld c,a
score_add_time:
    ld hl,score_awards+6
    call score_add_bcd
    dec c
    jr nz,score_add_time
    ret

score_awards:
    defb 00h,00h,00h, 01h,00h,00h, 50h,00h,00h, 00h,01h,00h
    defb 00h,30h,00h, 00h,50h,00h, 00h,80h,00h, 00h,00h,01h
    defb 00h,00h,02h, 00h,02h,00h

SECTION bss_compiler
PUBLIC _pl_round_time_fp, _pl_round_score_bcd, _pl_round_number
_pl_round_time_fp: defw 0
_pl_round_score_bcd: defs 3
_pl_round_number: defb 0
timer_active: defb 0
