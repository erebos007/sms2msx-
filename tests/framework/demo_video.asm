; Select one presentation at build time. The same logical test drives both.
SECTION code_compiler
PUBLIC demo_video_init, demo_video_present
PUBLIC demo_color_state
EXTERN sms2msx_vdp_write_address_regs
EXTERN sms2msx_vdp_upload_page_regs
EXTERN sms2msx_vdp_submit_command, sms2msx_vdp_wait_command
EXTERN sms2msx_vdp_unpack_rle, sms2msx_vdp_unpack_rle_high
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
    ld a,1
    ld hl,demo_cell
    call sms2msx_vdp_upload_page_regs
    ei
ELSE
    di
    ld de,1000h
    ld hl,packed_pixels
    call sms2msx_vdp_unpack_rle
    ld de,1000h
    ld hl,packed_pixels
    ld a,1
    call sms2msx_vdp_unpack_rle_high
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
    ld (demo_fill+12),a
    ld hl,demo_fill
    call sms2msx_vdp_submit_command
    call sms2msx_vdp_wait_command
ENDIF
    ei
    ret

demo_cell: defb 1

IF SMS2MSX_DEMO_VIDEO = 5
packed_pixels: defb 3,11h,22h,33h,84h,66h,0

SECTION data_compiler
demo_fill:
    defw 0,0,8,8,8,8
    defb 0,0,0c0h                 ; color, ARG, HMMV
ENDIF

SECTION bss_compiler
demo_color_state: defb 0
