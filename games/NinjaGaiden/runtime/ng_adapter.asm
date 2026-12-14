; ============================================================================
; Ninja Gaiden (SMS -> MSX2 SCREEN 5, ASCII8) - Adaptateur natif SMS2MSX
; Points d'entrée du socle : sms2msx_game_init, sms2msx_game_tick, sms2msx_game_present
; ============================================================================
SECTION code_compiler

PUBLIC sms2msx_game_init
PUBLIC sms2msx_game_tick
PUBLIC sms2msx_game_present
PUBLIC ng_cam_x, ng_cam_screen, ng_player_x, ng_player_y
PUBLIC ng_pad_held, ng_pad_edges, ng_frame_count

EXTERN ng_stage1_palette
EXTERN ng_stage1_metatiles
EXTERN ng_stage1_act2_order
EXTERN ng_stage1_collision
EXTERN ng_video_init
EXTERN ng_video_present

IFNDEF SMS2MSX_DISPLAY_HZ
defc SMS2MSX_DISPLAY_HZ = 50
ENDIF
IFNDEF SMS2MSX_LOGIC_HZ
defc SMS2MSX_LOGIC_HZ = 50
ENDIF

sms2msx_game_init:
    xor a
    ld (ng_cam_x),a
    ld (ng_cam_screen),a
    ld (ng_pad_held),a
    ld (ng_pad_edges),a
    ld (ng_dirty_bg),a
    ld hl,0
    ld (ng_frame_count),hl

    ld a,$20
    ld (ng_player_x),a
    ld a,$A0
    ld (ng_player_y),a

    call ng_video_init
    ld a,1
    ld (ng_dirty_bg),a

    ld b,SMS2MSX_DISPLAY_HZ
    ld c,SMS2MSX_LOGIC_HZ
    ret

sms2msx_game_tick:
    ld (ng_pad_held),a
    ld c,a
    ld a,(ng_pad_edges)
    or b
    ld (ng_pad_edges),a

    bit 3,c
    jr z,ng_check_left
    ld a,(ng_cam_x)
    add a,2
    ld (ng_cam_x),a
    jr nc,ng_mark_dirty
    ld a,(ng_cam_screen)
    cp 22
    jr nc,ng_clamp_right
    inc a
    ld (ng_cam_screen),a
    jr ng_mark_dirty
ng_clamp_right:
    ld a,$FF
    ld (ng_cam_x),a
    jr ng_mark_dirty

ng_check_left:
    bit 2,c
    jr z,ng_tick_done
    ld a,(ng_cam_x)
    sub 2
    ld (ng_cam_x),a
    jr nc,ng_mark_dirty
    ld a,(ng_cam_screen)
    or a
    jr z,ng_clamp_left
    dec a
    ld (ng_cam_screen),a
    jr ng_mark_dirty
ng_clamp_left:
    xor a
    ld (ng_cam_x),a

ng_mark_dirty:
    ld a,1
    ld (ng_dirty_bg),a

ng_tick_done:
    ret

sms2msx_game_present:
    ld hl,(ng_frame_count)
    inc hl
    ld (ng_frame_count),hl

    ld a,(ng_dirty_bg)
    or a
    ret z
    xor a
    ld (ng_dirty_bg),a
    jp ng_video_present

SECTION bss_compiler
ng_cam_x:       defb 0
ng_cam_screen:  defb 0
ng_player_x:    defb 0
ng_player_y:    defb 0
ng_pad_held:    defb 0
ng_pad_edges:   defb 0
ng_dirty_bg:    defb 0
ng_frame_count: defw 0
