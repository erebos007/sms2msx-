; ============================================================================
; Ninja Gaiden (SMS -> MSX2 SCREEN 5, ASCII8) - Adaptateur natif Stage 1
; Code fixe. Le rendu et les assets sont dans la banque logique 1 (CODE_1/RODATA_1)
; et sont appeles par banked_call (z88dk : 2 segments ASCII8 de 8 Kio apparies en $8000-$BFFF).
; ============================================================================
SECTION code_compiler

PUBLIC sms2msx_game_init
PUBLIC sms2msx_game_tick
PUBLIC sms2msx_game_present
PUBLIC ng_cam_x, ng_cam_screen, ng_player_x, ng_player_y
PUBLIC ng_player_vy, ng_player_dir, ng_player_anim, ng_attack_timer
PUBLIC ng_pad_held, ng_pad_edges, ng_frame_count

EXTERN banked_call
EXTERN ng_video_init_b1
EXTERN ng_video_present_b1

IFNDEF SMS2MSX_DISPLAY_HZ
defc SMS2MSX_DISPLAY_HZ = 50
ENDIF
IFNDEF SMS2MSX_LOGIC_HZ
defc SMS2MSX_LOGIC_HZ = 50
ENDIF

defc NG_GROUND_Y = 152

sms2msx_game_init:
    xor a
    ld (ng_cam_x),a
    ld (ng_cam_screen),a
    ld (ng_pad_held),a
    ld (ng_pad_edges),a
    ld (ng_player_vy),a
    ld (ng_player_dir),a
    ld (ng_player_anim),a
    ld (ng_attack_timer),a
    inc a
    ld (ng_on_ground),a
    ld (ng_dirty_bg),a

    ld hl,0
    ld (ng_frame_count),hl

    ld a,48
    ld (ng_player_x),a
    ld a,NG_GROUND_Y
    ld (ng_player_y),a

    ld a,5
    call $005F                      ; BIOS CHGMOD : SCREEN 5
    call banked_call
    defw ng_video_init_b1, 1

    ld b,SMS2MSX_DISPLAY_HZ
    ld c,SMS2MSX_LOGIC_HZ
    ret

sms2msx_game_tick:
    ld (ng_pad_held),a
    ld c,a
    ld a,(ng_pad_edges)
    or b
    ld (ng_pad_edges),a

    bit 5,b
    jr z,ng_atk_dec
    ld a,12
    ld (ng_attack_timer),a
ng_atk_dec:
    ld a,(ng_attack_timer)
    or a
    jr z,ng_move_x
    dec a
    ld (ng_attack_timer),a

ng_move_x:
    bit 3,c
    jr z,ng_try_left
    xor a
    ld (ng_player_dir),a
    ld a,(ng_player_anim)
    inc a
    ld (ng_player_anim),a

    ld a,(ng_player_x)
    cp 120
    jr nc,ng_scroll_right
    add a,2
    ld (ng_player_x),a
    jr ng_jump_check

ng_scroll_right:
    ld a,(ng_cam_x)
    add a,2
    ld (ng_cam_x),a
    jr nc,ng_mark_bg
    ld a,(ng_cam_screen)
    cp 22
    jr nc,ng_clamp_right
    inc a
    ld (ng_cam_screen),a
    jr ng_mark_bg
ng_clamp_right:
    ld a,$FF
    ld (ng_cam_x),a
    jr ng_jump_check

ng_try_left:
    bit 2,c
    jr z,ng_jump_check
    ld a,1
    ld (ng_player_dir),a
    ld a,(ng_player_anim)
    inc a
    ld (ng_player_anim),a

    ld a,(ng_player_x)
    cp 24
    jr c,ng_scroll_left
    sub 2
    ld (ng_player_x),a
    jr ng_jump_check

ng_scroll_left:
    ld a,(ng_cam_x)
    sub 2
    ld (ng_cam_x),a
    jr nc,ng_mark_bg
    ld a,(ng_cam_screen)
    or a
    jr z,ng_clamp_left
    dec a
    ld (ng_cam_screen),a
    jr ng_mark_bg
ng_clamp_left:
    xor a
    ld (ng_cam_x),a
    jr ng_jump_check

ng_mark_bg:
    ld a,1
    ld (ng_dirty_bg),a

ng_jump_check:
    bit 4,b
    jr z,ng_apply_gravity
    ld a,(ng_on_ground)
    or a
    jr z,ng_apply_gravity
    xor a
    ld (ng_on_ground),a
    ld a,$F9
    ld (ng_player_vy),a

ng_apply_gravity:
    ld a,(ng_on_ground)
    or a
    jr nz,ng_tick_end
    ld a,(ng_player_vy)
    ld d,a
    ld a,(ng_player_y)
    add a,d
    cp NG_GROUND_Y
    jr c,ng_in_air
    ld a,NG_GROUND_Y
    ld (ng_player_y),a
    xor a
    ld (ng_player_vy),a
    inc a
    ld (ng_on_ground),a
    jr ng_tick_end

ng_in_air:
    ld (ng_player_y),a
    ld a,(ng_player_vy)
    cp 6
    jr z,ng_tick_end
    inc a
    ld (ng_player_vy),a

ng_tick_end:
    ret

sms2msx_game_present:
    ld hl,(ng_frame_count)
    inc hl
    ld (ng_frame_count),hl
    xor a
    ld (ng_dirty_bg),a
    call banked_call
    defw ng_video_present_b1, 1
    ret

SECTION bss_compiler
ng_cam_x:        defb 0
ng_cam_screen:   defb 0
ng_player_x:     defb 0
ng_player_y:     defb 0
ng_player_vy:    defb 0
ng_player_dir:   defb 0
ng_player_anim:  defb 0
ng_attack_timer: defb 0
ng_on_ground:    defb 0
ng_pad_held:     defb 0
ng_pad_edges:    defb 0
ng_dirty_bg:     defb 0
ng_frame_count:  defw 0
