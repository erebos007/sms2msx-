; GNG SCREEN 5 colour-table dispatcher, bank 32 at $9f00.
; Input from sprites16.upload_colours: HL rows, B row count, VDP SCT write.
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
    ; Poses 76,77,79,80: source SMS palette index -> live CRAM -> V9938.
    ; Masks are precomputed from original SMS pixel indices, not static inks.
    jp sms2msx_sprite_ink_live_rows
copy_static:
    ld c,$98
    otir
    ret
fire_setup:
    ; Preserve GNG-04's special fire pulsation (pose 75).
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

; Independent palette lifecycle, called before SAT construction.
defs $80-($-fire_inks)
    ld a,($c031)
    dec a
    jr nz,blue_normal
    ld a,($c135)
    or a
    jr nz,blue_normal
    ld a,($c316)
    and 127
    cp 77
    jr z,blue_cyan
    cp 80
    jr nz,blue_normal
blue_cyan:
    ld a,($e78f)
    or a
    ret nz
    inc a
    ld ($e78f),a
    ld bc,$0707
    jr blue_write
blue_normal:
    ld a,($e78f)
    or a
    ret z
    xor a
    ld ($e78f),a
    ld bc,$0500
blue_write:
    ld a,3
    out ($99),a
    ld a,$90
    out ($99),a
    ld a,b
    out ($9a),a
    ld a,c
    out ($9a),a
    ret
