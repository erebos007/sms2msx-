; ============================================================================
; Ninja Gaiden (MSX2 SCREEN 5, ASCII8) - Blit SCREEN 5 complet du Stage 1
; ============================================================================
SECTION code_compiler

PUBLIC ng_video_init
PUBLIC ng_video_present

EXTERN ng_stage1_palette
EXTERN ng_stage1_metatiles
EXTERN ng_stage1_act2_order
EXTERN ng_stage1_tiles_s5
EXTERN ng_stage1_screens
EXTERN ng_cam_x
EXTERN ng_cam_screen
EXTERN sms2msx_vdp_write_address_regs
EXTERN sms2msx_vdp_submit_command
EXTERN sms2msx_vdp_wait_command

defc VDP_DATA       = $98
defc VDP_CTRL       = $99
defc VDP_PAL        = $9A
defc ASCII8_BANK2   = $7000

ng_video_init:
    ld a,5
    call $005F

    di
    xor a
    out (VDP_CTRL),a
    ld a,$90
    out (VDP_CTRL),a
    ld hl,ng_stage1_palette
    ld b,32
    ld c,VDP_PAL
    otir

    ld a,1
    ld (ASCII8_BANK2),a

    ld c,0
    ld hl,ng_stage1_tiles_s5
ng_up_tile_loop:
    ld b,0
ng_up_row_loop:
    push bc
    push hl
    ld a,c
    and $E0
    rrca
    rrca
    add a,b
    ld d,a
    ld e,0
    srl d
    rr e
    ld a,c
    and $1F
    add a,a
    add a,a
    add a,e
    ld e,a

    ld a,1
    call sms2msx_vdp_write_address_regs
    pop hl
    ld a,(hl)
    out (VDP_DATA),a
    inc hl
    ld a,(hl)
    out (VDP_DATA),a
    inc hl
    ld a,(hl)
    out (VDP_DATA),a
    inc hl
    ld a,(hl)
    out (VDP_DATA),a
    inc hl
    pop bc
    inc b
    ld a,b
    cp 8
    jr nz,ng_up_row_loop

    inc c
    ld a,c
    cp 128
    jr nz,ng_up_tile_loop

    ei
    ret

ng_video_present:
    di
    ld a,1
    ld (ASCII8_BANK2),a

    ld a,(ng_cam_x)
    rrca
    rrca
    rrca
    and $1F
    ld (ng_col_start),a

    xor a
    ld (ng_ty),a
ng_row_loop:
    xor a
    ld (ng_tx),a
ng_col_loop:
    ld a,(ng_col_start)
    ld b,a
    ld a,(ng_tx)
    add a,b
    ld c,a
    ld a,(ng_cam_screen)
    bit 5,c
    jr z,ng_same_scr
    cp 22
    jr nc,ng_same_scr
    inc a
ng_same_scr:
    ld hl,ng_stage1_act2_order
    ld e,a
    ld d,0
    add hl,de
    ld a,(hl)

    ld l,a
    ld h,0
    add hl,hl
    add hl,hl
    add hl,hl
    add hl,hl
    ld d,h
    ld e,l
    add hl,hl
    push hl
    add hl,hl
    add hl,hl
    pop bc
    add hl,bc
    add hl,de
    ld de,ng_stage1_screens
    add hl,de

    ld a,(ng_ty)
    and $FE
    add a,a
    add a,a
    add a,a
    ld b,a
    ld a,c
    and $1F
    srl a
    add a,b
    ld e,a
    ld d,0
    add hl,de
    ld a,(hl)

    ld l,a
    ld h,0
    add hl,hl
    add hl,hl
    ld de,ng_stage1_metatiles
    add hl,de

    ld a,(ng_ty)
    and 1
    add a,a
    ld b,a
    ld a,c
    and 1
    or b
    ld e,a
    ld d,0
    add hl,de
    ld a,(hl)

    ld b,a
    and $1F
    add a,a
    add a,a
    add a,a
    ld (ng_hmmm_cmd+0),a
    xor a
    ld (ng_hmmm_cmd+1),a

    ld a,b
    and $E0
    rrca
    rrca
    ld (ng_hmmm_cmd+2),a
    ld a,2
    ld (ng_hmmm_cmd+3),a

    ld a,(ng_tx)
    add a,a
    add a,a
    add a,a
    ld (ng_hmmm_cmd+4),a
    xor a
    ld (ng_hmmm_cmd+5),a

    ld a,(ng_ty)
    add a,2
    add a,a
    add a,a
    add a,a
    ld (ng_hmmm_cmd+6),a
    xor a
    ld (ng_hmmm_cmd+7),a

    ld hl,ng_hmmm_cmd
    call sms2msx_vdp_submit_command

    ld a,(ng_tx)
    inc a
    ld (ng_tx),a
    cp 32
    jp nz,ng_col_loop

    ld a,(ng_ty)
    inc a
    ld (ng_ty),a
    cp 22
    jp nz,ng_row_loop

    call sms2msx_vdp_wait_command
    ei
    ret

SECTION data_compiler
ng_hmmm_cmd:
    defw 0, 512
    defw 0, 16
    defw 8, 8
    defb 0, 0, $D0

SECTION bss_compiler
ng_col_start: defb 0
ng_tx:        defb 0
ng_ty:        defb 0
