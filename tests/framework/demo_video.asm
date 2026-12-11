; Select one presentation at build time. The same logical test drives both.
SECTION code_compiler
PUBLIC demo_video_init, demo_video_present
PUBLIC demo_color_state
EXTERN sms2msx_vdp_write_address_regs
EXTERN demo_color
IFDEF SMS2MSX_MEGAROM
EXTERN banked_call
ENDIF

demo_video_init:
    ld a,SMS2MSX_DEMO_VIDEO
    call 005fh                    ; BIOS CHGMOD
IF SMS2MSX_DEMO_VIDEO = 4
    di
    ld de,0008h                   ; pattern 1, top third
    xor a
    call sms2msx_vdp_write_address_regs
    ld b,8
    ld a,0ffh
demo_pattern:
    out (98h),a
    djnz demo_pattern
    ld de,1821h                   ; name row 1, column 1
    xor a
    call sms2msx_vdp_write_address_regs
    ld a,1
    out (98h),a
    ei
ENDIF
    xor a
    jp demo_video_present

; A zero until action 2 is observed.
demo_video_present:
    ld (demo_color_state),a
IFDEF SMS2MSX_MEGAROM
    call banked_call
    defw demo_color,1
ELSE
    call demo_color
ENDIF
    ld a,l
    di
IF SMS2MSX_DEMO_VIDEO = 4
    rlca
    rlca
    rlca
    rlca
    or 1
    push af
    ld de,2008h
    xor a
    call sms2msx_vdp_write_address_regs
    pop af
    ld b,8
demo_color_rows:
    out (98h),a
    djnz demo_color_rows
ELSE
    ld c,a
    rlca
    rlca
    rlca
    rlca
    or c
    ld l,a
    ld de,8*128+4
    ld h,8
demo_bitmap_rows:
    push de
    xor a
    call sms2msx_vdp_write_address_regs
    ld a,l
    out (98h),a
    out (98h),a
    out (98h),a
    out (98h),a
    pop de
    ld a,e
    add a,128
    ld e,a
    jr nc,demo_bitmap_next
    inc d
demo_bitmap_next:
    dec h
    jr nz,demo_bitmap_rows
ENDIF
    ei
    ret

SECTION bss_compiler
demo_color_state: defb 0
