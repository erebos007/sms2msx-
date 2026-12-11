; Adapt the native state-5 rules to the live MSX player and egg records.
SECTION CODE_6
PUBLIC _pl_player_start_jump_velocity
PUBLIC _pl_onegg_runtime_enter, _pl_onegg_runtime_service
EXTERN pl_egg_lose
EXTERN _penguin, _pl_player_scroll_px, _pl_player_vx_fp, _pl_player_vy_fp
EXTERN _pl_preview_egg_x, _pl_preview_egg_world_y, _pl_preview_egg_state
EXTERN _pl_preview_round_lost, _pl_egg_vx_fp, _pl_onegg_tile_class
EXTERN pl_psg_jump
EXTERN _pl_onegg_enter, _pl_onegg_step, _pl_onegg_jump_velocity

defc PLAYER_X = 0
defc PLAYER_Y = 2
defc PLAYER_VX = 4
defc PLAYER_VY = 6
defc PLAYER_STATE = 8
defc PLAYER_STUN = 9

_pl_player_start_jump_velocity:
    ld a,(_penguin+1)
    add a,8
    ld l,a
    ld h,0
    push hl
    ld a,(_pl_player_scroll_px)
    ld b,a
    ld a,(_penguin+5)
    sub b
    sub 24
    ld l,a
    push hl
    call _pl_onegg_tile_class
    pop de
    pop de
    push hl
    ld a,(_pl_onegg_jump_modifier)
    ld l,a
    ld h,0
    push hl
    call _pl_onegg_jump_velocity
    pop de
    pop de
    push hl
    call pl_psg_jump
    pop hl
    ret

_pl_onegg_runtime_enter:
    ld hl,0
    ld a,(_penguin+10)
    or a
    ret nz
    ld a,(_pl_player_vy_fp+1)
    bit 7,a
    ret nz
    ld a,(_pl_preview_egg_state)
    cp 12h
    ret nz
    ld hl,2
    add hl,sp
    ld e,(hl)
    inc hl
    ld d,(hl)
    ld hl,0800h
    add hl,de
    push hl
    call load_witnesses
    pop hl
    ld (player_witness+PLAYER_X),hl
    call push_enter_args
    call store_contact
    ld a,l
    or a
    ret z
    push hl
    call store_player
    pop hl
    ld a,l
    cp 2
    ret nz
    ld a,1
    call pl_egg_lose
    ret

_pl_onegg_runtime_service:
    ld hl,0
    ld a,(_pl_player_on_egg)
    or a
    ret z
    ld hl,2
    add hl,sp
    ld c,(hl)
    inc hl
    inc hl
    ld b,(hl)
    push bc
    call load_witnesses
    pop bc
    ld hl,player_witness
    push hl
    ld hl,egg_witness
    push hl
    ld hl,0
    ld a,b
    or a
    jr z,check_released
    ld a,c
    or a
    jr nz,push_edges
    inc l
    jr push_edges
check_released:
    ld a,c
    or a
    jr z,push_edges
    inc h
push_edges:
    ld a,h
    ld h,0
    push hl
    ld l,a
    push hl
    ld hl,terrain_callback
    push hl
    ld hl,0
    push hl
    call _pl_onegg_step
    pop de
    pop de
    pop de
    pop de
    pop de
    pop de
    ld a,l
    or a
    jr z,store_service
    ld a,3
    ld (player_witness+PLAYER_STATE),a
    call _pl_player_start_jump_velocity
    ld (player_witness+PLAYER_VY),hl
store_service:
    call store_contact
    call store_player
    ld hl,1
    ret

push_enter_args:
    ld hl,player_witness
    push hl
    ld hl,egg_witness
    push hl
    ld hl,_pl_egg_vx_fp
    push hl
    ld hl,terrain_callback
    push hl
    ld hl,0
    push hl
    call _pl_onegg_enter
    pop de
    pop de
    pop de
    pop de
    pop de
    ret

terrain_callback:
    ld hl,4
    add hl,sp
    ld e,(hl)
    inc hl
    ld d,(hl)
    inc hl
    ld c,(hl)
    inc hl
    ld b,(hl)
    push bc
    push de
    call _pl_onegg_tile_class
    pop de
    pop de
    ret

load_witnesses:
    ld hl,(_penguin)
    ld de,0800h
    add hl,de
    ld (player_witness+PLAYER_X),hl
    ld hl,(_penguin+4)
    ld a,(_pl_player_scroll_px)
    ld b,a
    ld a,h
    add a,16
    sub b
    ld h,a
    ld (player_witness+PLAYER_Y),hl
    ld hl,(_pl_player_vx_fp)
    ld (player_witness+PLAYER_VX),hl
    ld hl,(_pl_player_vy_fp)
    ld (player_witness+PLAYER_VY),hl
    ld a,(_pl_player_on_egg)
    or a
    ld a,3
    jr z,load_player_state
    ld a,5
load_player_state:
    ld (player_witness+PLAYER_STATE),a
    ld a,(_pl_onegg_stun)
    ld (player_witness+PLAYER_STUN),a
    ld a,(_pl_preview_egg_x)
    ld (egg_witness),a
    ld a,(_pl_preview_egg_world_y)
    sub b
    ld (egg_witness+1),a
    ld hl,(_pl_onegg_contact)
    ld (egg_witness+6),hl
    ret

store_contact:
    ld de,(egg_witness+6)
    ld (_pl_onegg_contact),de
    ret

store_player:
    ld hl,(player_witness+PLAYER_X)
    ld de,0800h
    or a
    sbc hl,de
    ld (_penguin),hl
    ld a,0
    sbc a,a
    ld (_penguin+2),a
    ld (_penguin+3),a
    ld hl,(player_witness+PLAYER_Y)
    ld a,l
    ld (_penguin+4),a
    ld l,h
    ld h,0
    ld de,(_pl_player_scroll_px)
    add hl,de
    ld de,16
    or a
    sbc hl,de
    ld (_penguin+5),hl
    ld a,0
    sbc a,a
    ld (_penguin+7),a
    ld hl,(player_witness+PLAYER_VX)
    ld (_pl_player_vx_fp),hl
    ld a,h
    ld (_penguin+8),a
    ld hl,(player_witness+PLAYER_VY)
    ld (_pl_player_vy_fp),hl
    ld a,h
    ld (_penguin+9),a
    xor a
    ld (_penguin+10),a
    ld a,(player_witness+PLAYER_STATE)
    cp 5
    ld a,0
    jr nz,save_on_egg
    inc a
save_on_egg:
    ld (_pl_player_on_egg),a
    ld a,(player_witness+PLAYER_STUN)
    ld (_pl_onegg_stun),a
    ret

SECTION data_compiler
player_witness:
    defw 0,0,0,0
    defb 0,0,20h,0f2h,14,0f9h,14,0
egg_witness:
    defb 0,0,0f2h,14,0f9h,14,0,0

SECTION bss_compiler
PUBLIC _pl_player_on_egg, _pl_onegg_stun, _pl_onegg_jump_modifier
PUBLIC _pl_onegg_contact, _pl_onegg_contact_id
_pl_player_on_egg: defb 0
_pl_onegg_stun: defb 0
_pl_onegg_jump_modifier: defb 0
_pl_onegg_contact: defb 0
_pl_onegg_contact_id: defb 0
