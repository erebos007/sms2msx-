; Native one-channel AY-3-8910 effect player. Reg 7 I/O bits are preserved
; because the BIOS uses the PSG ports for joystick input.
SECTION code_compiler
PUBLIC pl_psg_reset, pl_psg_tick, pl_psg_jump

pl_psg_reset:
    ld hl,0
    ld (psg_cursor),hl
    di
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

pl_psg_jump:
    ld hl,jump_frames
    ld (psg_cursor),hl
    ret

pl_psg_tick:
    ld hl,(psg_cursor)
    ld a,h
    or l
    ret z
    ld e,(hl)
    inc hl
    ld d,(hl)
    inc hl
    ld c,(hl)
    inc hl
    ld a,c
    or a
    jr nz,psg_store_cursor
    ld hl,0
psg_store_cursor:
    ld (psg_cursor),hl
    di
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
    ei
    ret

; SMS request 86h, taken from the channel-2 period/attenuation trace.
; AY volume uses 15 - SN attenuation. Both period divisors compensate
; for the factor of two between the two PSG input clocks on NTSC.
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

SECTION bss_compiler
psg_cursor: defs 2
