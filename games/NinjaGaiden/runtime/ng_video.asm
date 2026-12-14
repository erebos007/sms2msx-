; ============================================================================
; Ninja Gaiden (MSX2 SCREEN 5) - Rendu : fond + HUD + Ryu (placeholder de sprites)
; Tout ce code est dans la banque logique 1 (CODE_1) avec ses donnees (RODATA_1),
; appele depuis le code fixe par banked_call.
;
; Cache de tuiles 8x8 en page VRAM 2 (SY = 512 + yrel), 32 tuiles par rangee de 8 lignes :
;   yrel   0..31 : 128 tuiles de decor      (region base 0)
;   yrel  32..47 :  36 tuiles de HUD        (region base 32)
;   yrel  48..71 :  80 tuiles sprites/Ryu   (region base 48)
; Ecran : HUD Y=0..15, zone de jeu Y=16..191 (32x22 tuiles).
; NON TESTE sous openMSX : mapping des tuiles de Ryu provisoire.
; ============================================================================
SECTION CODE_1

PUBLIC ng_video_init_b1
PUBLIC ng_video_present_b1

EXTERN ng_stage1_palette
EXTERN ng_stage1_metatiles
EXTERN ng_stage1_act2_order
EXTERN ng_stage1_hud_map
EXTERN ng_stage1_tiles_s5
EXTERN ng_stage1_screens
EXTERN ng_stage1_hud_tiles_s5
EXTERN ng_stage1_ryu_tiles_s5
EXTERN ng_cam_x
EXTERN ng_cam_screen
EXTERN ng_player_x
EXTERN ng_player_y
EXTERN ng_player_anim
EXTERN ng_attack_timer
EXTERN sms2msx_vdp_write_address_regs
EXTERN sms2msx_vdp_submit_command
EXTERN sms2msx_vdp_wait_command

defc CMD_HMMM = $D0
defc CMD_LMMM_TIMP = $98

; ----------------------------------------------------------------------------
ng_video_init_b1:
    di
    xor a
    out ($99),a
    ld a,$90                        ; R#16 = 0 : premiere entree de palette
    out ($99),a
    ld hl,ng_stage1_palette
    ld b,32
    ld c,$9A
    otir

    ld hl,ng_stage1_tiles_s5
    ld b,128
    ld c,0
    call ng_upload_tiles
    ld hl,ng_stage1_hud_tiles_s5
    ld b,36
    ld c,32
    call ng_upload_tiles
    ld hl,ng_stage1_ryu_tiles_s5
    ld b,80
    ld c,48
    call ng_upload_tiles

    call ng_draw_hud
    call sms2msx_vdp_wait_command
    ei
    ret

; ----------------------------------------------------------------------------
; ng_upload_tiles : HL = source (32 octets par tuile), B = nombre de tuiles,
;                   C = yrel de base de la region dans la page 2
; ----------------------------------------------------------------------------
ng_upload_tiles:
    ld a,c
    ld (ng_up_base),a
    ld a,b
    ld (ng_up_cnt),a
    xor a
    ld (ng_up_k),a
ng_up_tile:
    xor a
    ld (ng_up_r),a
ng_up_row:
    ld a,(ng_up_k)
    srl a
    srl a
    srl a
    srl a
    srl a                           ; k >> 5
    add a,a
    add a,a
    add a,a                         ; * 8 lignes
    ld b,a
    ld a,(ng_up_r)
    add a,b
    ld b,a
    ld a,(ng_up_base)
    add a,b                         ; A = yrel
    ld d,a
    ld e,0
    srl d
    rr e                            ; DE = yrel * 128
    ld a,(ng_up_k)
    and 31
    add a,a
    add a,a                         ; (k & 31) * 4 octets
    add a,e
    ld e,a
    ld a,1                          ; bit 16 : page 2 commence en $10000
    call sms2msx_vdp_write_address_regs
    ld a,(hl)
    out ($98),a
    inc hl
    ld a,(hl)
    out ($98),a
    inc hl
    ld a,(hl)
    out ($98),a
    inc hl
    ld a,(hl)
    out ($98),a
    inc hl
    ld a,(ng_up_r)
    inc a
    ld (ng_up_r),a
    cp 8
    jp nz,ng_up_row
    ld a,(ng_up_k)
    inc a
    ld (ng_up_k),a
    ld b,a
    ld a,(ng_up_cnt)
    cp b
    jp nz,ng_up_tile
    ret

; ----------------------------------------------------------------------------
; ng_blit8 : copie une tuile 8x8 du cache page 2 vers la page 0
;   A = indice de tuile (0..127), B = commande VDP (HMMM $D0 ou LMMM+TIMP $98),
;   C = yrel de base de la region, D = X destination, E = Y destination
; ----------------------------------------------------------------------------
ng_blit8:
    push af
    ld a,b
    ld (ng_cmdbuf+14),a
    pop af
    ld b,a
    and 31
    add a,a
    add a,a
    add a,a
    ld (ng_cmdbuf+0),a              ; SX
    xor a
    ld (ng_cmdbuf+1),a
    ld a,b
    srl a
    srl a
    srl a
    srl a
    srl a
    add a,a
    add a,a
    add a,a
    add a,c
    ld (ng_cmdbuf+2),a              ; SY bas = yrel
    ld a,2
    ld (ng_cmdbuf+3),a              ; SY haut : +512 (page 2)
    ld a,d
    ld (ng_cmdbuf+4),a              ; DX
    xor a
    ld (ng_cmdbuf+5),a
    ld a,e
    ld (ng_cmdbuf+6),a              ; DY
    xor a
    ld (ng_cmdbuf+7),a
    ld a,8
    ld (ng_cmdbuf+8),a              ; NX = 8
    xor a
    ld (ng_cmdbuf+9),a
    ld a,8
    ld (ng_cmdbuf+10),a             ; NY = 8
    xor a
    ld (ng_cmdbuf+11),a
    ld (ng_cmdbuf+12),a             ; CLR
    ld (ng_cmdbuf+13),a             ; ARG
    ld hl,ng_cmdbuf
    jp sms2msx_vdp_submit_command

; ----------------------------------------------------------------------------
ng_draw_hud:
    ld hl,ng_stage1_hud_map
    xor a
    ld (ng_ty),a
ng_hud_row:
    xor a
    ld (ng_tx),a
ng_hud_col:
    ld a,(ng_tx)
    add a,a
    add a,a
    add a,a
    ld d,a
    ld a,(ng_ty)
    add a,a
    add a,a
    add a,a
    ld e,a
    ld c,32
    ld b,CMD_HMMM
    ld a,(hl)
    inc hl
    push hl
    call ng_blit8
    pop hl
    ld a,(ng_tx)
    inc a
    ld (ng_tx),a
    cp 32
    jp nz,ng_hud_col
    ld a,(ng_ty)
    inc a
    ld (ng_ty),a
    cp 2
    jp nz,ng_hud_row
    ret

; ----------------------------------------------------------------------------
; ng_video_present_b1 : decor 32x22 tuiles (HMMM) puis Ryu (LMMM transparent)
; ----------------------------------------------------------------------------
ng_video_present_b1:
    di
    ld a,(ng_cam_x)
    srl a
    srl a
    srl a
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
    ld c,a                          ; C = colonne 0..62 (>= 32 : ecran suivant)
    ld a,(ng_cam_screen)
    bit 5,c
    jr z,ng_same_scr
    cp 22
    jr nc,ng_same_scr
    inc a
ng_same_scr:
    ld e,a
    ld d,0
    ld hl,ng_stage1_act2_order
    add hl,de
    ld a,(hl)                       ; A = ecran unique 0..12

    ld l,a
    ld h,0
    add hl,hl
    add hl,hl
    add hl,hl
    add hl,hl                       ; A * 16
    ld d,h
    ld e,l
    add hl,hl                       ; A * 32
    push hl
    add hl,hl
    add hl,hl                       ; A * 128
    pop bc
    add hl,bc                       ; A * 160
    add hl,de                       ; A * 176
    ld de,ng_stage1_screens
    add hl,de

    ld a,(ng_col_start)
    ld b,a
    ld a,(ng_tx)
    add a,b
    ld c,a                          ; C recalcule (BC a ete utilise)
    ld a,(ng_ty)
    srl a
    add a,a
    add a,a
    add a,a
    add a,a                         ; (ty >> 1) * 16
    ld b,a
    ld a,c
    and 31
    srl a
    add a,b
    ld e,a
    ld d,0
    add hl,de
    ld a,(hl)                       ; A = metatuile

    ld l,a
    ld h,0
    add hl,hl
    add hl,hl                       ; * 4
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
    ld a,(hl)                       ; A = tuile 0..127
    ld (ng_tmp),a

    ld a,(ng_tx)
    add a,a
    add a,a
    add a,a
    ld d,a                          ; DX = tx * 8
    ld a,(ng_ty)
    add a,2
    add a,a
    add a,a
    add a,a
    ld e,a                          ; DY = 16 + ty * 8
    ld c,0
    ld b,CMD_HMMM
    ld a,(ng_tmp)
    call ng_blit8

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

    call ng_draw_ryu
    call sms2msx_vdp_wait_command
    ei
    ret

; ----------------------------------------------------------------------------
; ng_draw_ryu : 2x3 tuiles transparentes a (ng_player_x, ng_player_y).
; Les indices de tuiles sont PROVISOIRES (a remplacer par les metasprites de l'ASM SMS).
; ----------------------------------------------------------------------------
ng_draw_ryu:
    ld a,(ng_attack_timer)
    or a
    ld a,12
    jr nz,ng_ryu_base
    ld a,(ng_player_anim)
    and 8
    ld a,0
    jr z,ng_ryu_base
    ld a,6
ng_ryu_base:
    ld (ng_ryu_tile),a
    xor a
    ld (ng_ty),a
ng_ryu_r:
    xor a
    ld (ng_tx),a
ng_ryu_c:
    ld a,(ng_tx)
    add a,a
    add a,a
    add a,a
    ld b,a
    ld a,(ng_player_x)
    add a,b
    ld d,a
    ld a,(ng_ty)
    add a,a
    add a,a
    add a,a
    ld b,a
    ld a,(ng_player_y)
    add a,b
    ld e,a
    ld c,48
    ld b,CMD_LMMM_TIMP
    ld a,(ng_ryu_tile)
    push af
    inc a
    ld (ng_ryu_tile),a
    pop af
    call ng_blit8
    ld a,(ng_tx)
    inc a
    ld (ng_tx),a
    cp 2
    jp nz,ng_ryu_c
    ld a,(ng_ty)
    inc a
    ld (ng_ty),a
    cp 3
    jp nz,ng_ryu_r
    ret

SECTION bss_compiler
ng_col_start: defb 0
ng_tx:        defb 0
ng_ty:        defb 0
ng_ryu_tile:  defb 0
ng_tmp:       defb 0
ng_up_base:   defb 0
ng_up_cnt:    defb 0
ng_up_k:      defb 0
ng_up_r:      defb 0
ng_cmdbuf:    defs 15
