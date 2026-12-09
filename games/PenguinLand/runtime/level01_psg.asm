; Native one-channel AY-3-8910 effect player. Reg 7 I/O bits are preserved
; because the BIOS uses the PSG ports for joystick input.
SECTION code_compiler
PUBLIC pl_psg_reset, pl_psg_tick, pl_psg_jump, pl_psg_button2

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

; Only source-confirmed actions have effects: class 20h and class 40h.
; A is the native action code minus two.
pl_psg_button2:
    or a
    ld hl,gate_frames
    jr z,psg_queue
    dec a
    ret nz
    ld hl,block_frames
    jr psg_queue

pl_psg_jump:
    ld hl,jump_frames
psg_queue:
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

SECTION bss_compiler
psg_cursor: defs 2
