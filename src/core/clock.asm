; The game owns its tick rate. The BIOS owns JIFFY (VBlank counter).
SECTION code_compiler
PUBLIC sms2msx_clock_init, sms2msx_clock_wait, sms2msx_clock_advance
defc JIFFY = 0fc9eh

; B = physical rate (50 or 60), C = simulation rate (1..120).
sms2msx_clock_init:
    ld a,b
    ld (clock_display_hz),a
    ld a,c
    ld (clock_game_hz),a
    ld a,(JIFFY)
    ld (clock_last),a
    xor a
    ld (clock_phase),a
    ret

; Block until at least one VBlank has passed. A = simulation ticks due.
sms2msx_clock_wait:
    di
    ld a,(clock_last)
    ld b,a
    ld a,(JIFFY)
    cp b
    jr nz,clock_awake
    ei
    halt
    jr sms2msx_clock_wait
clock_awake:
    ei
    ; Fall through to the nonblocking deterministic entry point.

; A = low byte of current VBlank counter. Return up to four ticks.
; Discard excess whole ticks and retain the fractional phase.
sms2msx_clock_advance:
    ld hl,clock_last
    ld b,(hl)
    ld (hl),a
    sub b
    ret z
    ld b,a
    ld a,(clock_display_hz)
    ld d,a
    ld a,(clock_game_hz)
    cp d
    jr z,clock_equal_rates
    ld e,a
    ld a,(clock_phase)
    ld c,0
clock_vblank:
    add a,e
clock_divide:
    cp d
    jr c,clock_remainder
    sub d
    push af
    ld a,c
    cp 4
    jr nc,clock_tick_cap
    inc c
clock_tick_cap:
    pop af
    jr clock_divide
clock_remainder:
    djnz clock_vblank
    ld (clock_phase),a
    ld a,c
    ret

clock_equal_rates:
    ld a,b
    cp 5
    ret c
    ld a,4
    ret

SECTION bss_compiler
clock_display_hz: defb 0
clock_game_hz: defb 0
clock_last: defb 0
clock_phase: defb 0
