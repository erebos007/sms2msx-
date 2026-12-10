; Native one-channel AY-3-8910 effect player. Reg 7 I/O bits are preserved
; because the BIOS uses the PSG ports for joystick input.
SECTION code_compiler
PUBLIC pl_psg_reset, pl_psg_tick, pl_psg_jump, pl_psg_button2, pl_psg_request, psg_cursor
PUBLIC pl_psg_install_irq, pl_audio_bank_call
EXTERN GET_P2, PUT_P2
EXTERN pl_music_tick, pl_music_stop, pl_music_restore_c, pl_effect_directory

pl_psg_reset:
    di
    call pl_music_stop
    ld hl,0
    ld (psg_cursor),hl
    xor a
    ld (captured_effect),a
    ld (psg_pending),a
    ld (psg_priority),a
    ld a,7
    out (0a0h),a
    in a,(0a2h)
    set 5,a
    res 2,a
    out (0a1h),a
    ld a,10
    out (0a0h),a
    xor a
    out (0a1h),a
    ei
    ret

; StartJump and the accepted Penguin button-2 action use SMS request numbers.
pl_psg_button2:
    cp 3
    ret nc
    or a
    ld a,87h
    jr z,pl_psg_request
    ld a,89h
    jr pl_psg_request

pl_psg_jump:
    ld a,86h
pl_psg_request:
    ld (psg_pending),a
    ret

; Sound_ReadRequest (SMS 5140h). A lower-priority request remains pending.
psg_read_request:
    ld a,(psg_pending)
    sub 84h
    cp 19
    ret nc
    add a,a
    add a,a
    ld l,a
    ld h,0
    ld de,pl_effect_directory
    add hl,de
    ld e,(hl)
    inc hl
    ld d,(hl)
    inc hl
    ld a,d
    or e
    jr z,psg_clear_request
    ld c,(hl)
    inc hl
    ld b,(hl)
    bit 7,b
    jr nz,psg_accept_request
    ld a,(psg_priority)
    cp b
    jr z,psg_update_priority
    ret nc
psg_update_priority:
    ld a,b
    ld (psg_priority),a
psg_accept_request:
    ld (psg_cursor),de
    ld a,c
    ld (captured_effect),a
psg_clear_request:
    xor a
    ld (psg_pending),a
    ret

; Install once while the CRT's initial mapped page is still selected.
; GET_P2 returns raw page 1 on ASCII16, page 2 on ASCII8.
pl_psg_install_irq:
    di
    call GET_P2
    ld (audio_bank_stride),a
    ld hl,0fd9fh
    ld de,previous_timi
    ld bc,5
    ldir
    ld a,0c9h
    ld (de),a
    ld a,0c3h
    ld (0fd9fh),a
    ld hl,audio_timi
    ld (0fda0h),hl
    ei
    ret

audio_timi:
    push af
    push bc
    push de
    push hl
    call pl_psg_tick
    pop hl
    pop de
    pop bc
    pop af
    jp previous_timi

; A is the logical bank, HL the routine in its mapped window. The CRT's
; banked_call shares stack pointers with foreground code. The ISR instead
; uses GET_P2/PUT_P2 and restores the raw bank before returning.
pl_audio_bank_call:
    ld c,a
    call GET_P2
    push af
    ld a,(audio_bank_stride)
    cp 2
    ld a,c
    jr nz,audio_map
    add a,a
audio_map:
    call PUT_P2
    call audio_jump
    pop af
    jp PUT_P2
audio_jump:
    jp (hl)

pl_psg_tick:
    call psg_read_request
    call pl_music_tick
    ld hl,(psg_cursor)
    ld a,h
    or l
    ret z
    ld a,(captured_effect)
    or a
    jr nz,psg_captured_dispatch
    ld e,(hl)
    inc hl
    ld d,(hl)
    inc hl
    ld c,(hl)
    inc hl
    ld b,0
    ld a,c
    or a
    jr nz,psg_store_cursor
    ld hl,0
    jr psg_store_cursor
psg_captured_dispatch:
    cp 1
    jr nz,psg_effect_banked_short
    ld hl,psg_capture_bank_one & 0ffffh
    jp pl_audio_bank_call
psg_effect_banked_short:
    ld a,7
    ld hl,psg_capture_bank_seven & 0ffffh
    jp pl_audio_bank_call
psg_captured_tick:
    ld hl,(psg_cursor)
    ld e,(hl)
    inc hl
    ld d,(hl)
    inc hl
    ld c,(hl)
    inc hl
    ld b,(hl)
    inc hl
    ld a,c
    cp 255
    jr nz,psg_store_cursor
    ld hl,0
    ld c,0
    ld b,0
psg_store_cursor:
    ld (psg_cursor),hl
    ld a,b
    or a
    jr z,psg_tonal
    ld a,6
    out (0a0h),a
    ld a,b
    out (0a1h),a
psg_tonal:
    ld a,7
    out (0a0h),a
    in a,(0a2h)
    set 5,a
    res 2,a
    inc b
    dec b
    jr z,psg_write_mixer
    res 5,a
    set 2,a
psg_write_mixer:
    out (0a1h),a
    ld a,4
    out (0a0h),a
    ld a,e
    out (0a1h),a
    ld a,5
    out (0a0h),a
    ld a,d
    out (0a1h),a
    ld a,10
    out (0a0h),a
    ld a,c
    out (0a1h),a
    ld hl,(psg_cursor)
    ld a,h
    or l
    ret nz
    ld (psg_priority),a
    jp pl_music_restore_c

; SMS request 86h, taken from the channel-2 period/attenuation trace.
; AY volume uses 15 - SN attenuation. Both period divisors compensate
; for the factor of two between the two PSG input clocks on NTSC.
PUBLIC jump_frames, gate_frames, block_frames
jump_frames:
    defw 105
    defb 14
    defw 96
    defb 14
    defw 85
    defb 13
    defw 76
    defb 13
    defw 65
    defb 14
    defw 56
    defb 14
    defw 45
    defb 15
    defw 36
    defb 15
    defw 25
    defb 14
    defw 16
    defb 14
    defw 16
    defb 0

; SMS request 087h, channel 2.
gate_frames:
    defw 112
    defb 15
    defw 112
    defb 15
    defw 96
    defb 15
    defw 96
    defb 15
    defw 96
    defb 14
    defw 101
    defb 15
    defw 101
    defb 15
    defw 82
    defb 15
    defw 82
    defb 15
    defw 135
    defb 15
    defw 135
    defb 0

; SMS request 089h, channel 2.
block_frames:
    defw 640
    defb 14
    defw 646
    defb 4
    defw 652
    defb 14
    defw 658
    defb 5
    defw 664
    defb 15
    defw 670
    defb 15
    defw 645
    defb 14
    defw 651
    defb 4
    defw 657
    defb 14
    defw 663
    defb 5
    defw 669
    defb 15
    defw 675
    defb 15
    defw 624
    defb 14
    defw 630
    defb 4
    defw 636
    defb 14
    defw 642
    defb 5
    defw 648
    defb 15
    defw 654
    defb 15
    defw 654
    defb 0

SECTION CODE_1
psg_capture_bank_one:
    jp psg_captured_tick
SECTION CODE_7
psg_capture_bank_seven:
    jp psg_captured_tick

SECTION bss_compiler
audio_bank_stride: defs 1
previous_timi: defs 6
psg_cursor: defs 2
captured_effect: defs 1
psg_pending: defb 0
psg_priority: defb 0
