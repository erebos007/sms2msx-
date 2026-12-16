; GNG SCREEN 5 SCT colour dispatcher, bank32 at $9f00.
; Entry from sprites16.upload_colours: HL rows, B rows, VDP SCT write.
org $9f00
defc SMS2MSX_LIVE_CRAM_HI=$c2
defc SMS2MSX_LIVE_CRAM_LO=$d0
defc SMS2MSX_LIVE_INK_HI=$87
defc SMS2MSX_LIVE_INK_LO=$80
fire_inks:
    ld a,($c317)
    and 127
    cp 75
    jr z,fire_setup
    cp 78
    jr z,copy_static
    ; Poses 76,77,79,80: raw SMS colour -> live CRAM -> V9938 ink.
    jp sms2msx_sprite_ink_live_rows
copy_static:
    ld c,$98
    otir
    ret
fire_setup:
    ; Preserve GNG-04's validated fire pulse (pose 75).
    ld a,($c2db)
    cp 15
    ld a,5
    jr z,fire_tint_ready
    ld a,($c2db)
    cp 3
    ld a,8
    jr z,fire_tint_ready
    ld a,6
fire_tint_ready:
    push de
    ld d,a
fire_line:
    ld a,(hl)
    inc hl
    cp 5
    jr z,fire_tint
    cp 6
    jr z,fire_tint
    cp 8
    jr nz,fire_out
fire_tint:
    ld a,d
fire_out:
    out ($98),a
    djnz fire_line
    pop de
    ret
include "src/backend/msx2/sprite_ink_live.inc"
