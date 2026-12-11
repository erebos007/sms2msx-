SECTION code_compiler
PUBLIC _main
EXTERN sms2msx_input_init, sms2msx_input_sample
EXTERN sms2msx_clock_init, sms2msx_clock_wait
EXTERN sms2msx_game_init, sms2msx_game_tick, sms2msx_game_present

_main:
    ; The adapter configures display, assets and audio. Return B/C rates.
    call sms2msx_game_init
    call sms2msx_clock_init
    call sms2msx_input_init
    xor a
    ld (frame_pressed),a
frame:
    call sms2msx_clock_wait
    ld (frame_ticks),a
    call sms2msx_input_sample
    ld (frame_held),a
    ld a,(frame_pressed)
    or b
    ld (frame_pressed),a
    ld a,(frame_ticks)
    or a
    jr z,frame
    ld a,(frame_pressed)
    ld b,a
    xor a
    ld (frame_pressed),a
    ld a,(frame_held)
tick:
    call sms2msx_game_tick
    ld hl,frame_ticks
    dec (hl)
    jr z,frame_present
    ld a,(frame_held)
    ld b,0
    jr tick
frame_present:
    call sms2msx_game_present
    jr frame

SECTION bss_compiler
frame_ticks: defb 0
frame_held: defb 0
frame_pressed: defb 0
