; Live Button 2 broker. The queued press owns its original scroll epoch;
; writes wait for the pending PNT transaction to commit.
SECTION CODE_7
PUBLIC _pl_b2_live_init, _pl_b2_live_step, _pl_b2_live_step_bios, _pl_b2_live_report
EXTERN pl_egg_lose
EXTERN banked_call, _pl_b2_init, _pl_b2_request, _pl_b2_request_natural20
EXTERN _pl_b2_service, _pl_sms_make_anchor, _pl_h24_live_target
EXTERN _pl_blocks_reset, _pl_blocks_begin, _pl_level_player_begin_hit
EXTERN _pl_preview_egg_x, _pl_preview_egg_world_y, _pl_preview_egg_roll_high
EXTERN _pl_preview_round_lost, _pl_round_bonus_reveal, _pl_terrain_world_set2x2
EXTERN _pl_level01_results
PUBLIC pl_give_up_ticks, pl_give_up_frozen
EXTERN pl_frontend_buttons, pl_demo_active, demo_held

defc B2_CLASS80 = 0
defc B2_CLASSA0 = 4
defc B2_NATURAL20 = 23
defc CTX_TERRAIN = 28
defc CTX_WORLD = 30
defc CTX_SCHEDULER = 34
defc CTX_ART = 36
defc CTX_INPUT = 38
defc CTX_SCROLL = 46
defc CTX_EGG_Y = 48
defc CTX_EGG_X = 50
defc CTX_EGG_ROLL = 51
defc CTX_A_LAST = 52
defc CTX_B_LAST = 53
defc CTX_PENDING = 54
defc CTX_EDGES = 55
defc CTX_ACCEPTED = 56
defc CTX_PHASES = 57
defc CTX_DROPPED = 58
defc CTX_UNSUPPORTED = 59
defc CTX_LAST_ACTION = 60
defc CTX_LAST_STATUS = 61

_pl_b2_live_init:
    push ix
    ld ix,4
    add ix,sp
    ld l,(ix+10)
    ld h,(ix+11)
    ld a,h
    or l
    jr z,init_done
    push hl
    call banked_call
    defw _pl_b2_init,4
    pop hl
    ld de,CTX_TERRAIN
    add hl,de
    ld de,8
    add ix,de
    ld b,5
init_parameters:
    ld a,(ix+0)
    ld (hl),a
    inc hl
    ld a,(ix+1)
    ld (hl),a
    inc hl
    dec ix
    dec ix
    djnz init_parameters
    ld de,14
    add hl,de
    ld b,10
    xor a
init_telemetry:
    ld (hl),a
    inc hl
    djnz init_telemetry
    ld hl,0
    ld (pl_give_up_ticks),hl
    call _pl_blocks_reset
init_done:
    pop ix
    ret

pl_give_up_frozen:
    ld a,(pl_demo_active)
    or a
    jr z,give_up_live_buttons
    ld a,(demo_held)
    rrca
    rrca
    rrca
    rrca
    jr give_up_button_bits
give_up_live_buttons:
    call banked_call
    defw pl_frontend_buttons,8
    ld a,l
give_up_button_bits:
    ld c,a
    and 1
    ld b,a
    ld a,c
    and 2
    ld c,a
count_give_up:
    ; SMS CheckGiveUp counts consecutive ticks with both buttons held.
    ld hl,0
    ld a,b
    or a
    jr z,store_give_up_ticks
    ld a,c
    or a
    jr z,store_give_up_ticks
    ld hl,(pl_give_up_ticks)
    inc hl
store_give_up_ticks:
    ld (pl_give_up_ticks),hl
    ret

_pl_b2_live_step_bios:
    ld a,3
    call 00d8h
    or a
    jr nz,bios_pressed
    ld a,4                    ; SNSMAT: N is row 4, bit 3.
    call 0141h
    bit 3,a
    ld a,0
    jr nz,bios_ready
bios_pressed:
    ld a,1
bios_ready:
    push iy
    push ix
    ld iy,6
    add iy,sp
    ld b,(iy+10)
    ld l,(iy+12)
    ld h,(iy+13)
    jr step_setup

_pl_b2_live_step:
    push iy
    push ix
    ld iy,6
    add iy,sp
    ld a,(iy+10)
    ld b,(iy+12)
    ld l,(iy+14)
    ld h,(iy+15)
step_setup:
    ld c,a
    ld a,h
    or l
    jp z,step_done
    push hl
    pop ix
    ld a,(ix+CTX_SCHEDULER)
    or (ix+CTX_SCHEDULER+1)
    jp z,step_done
    ld a,(ix+CTX_TERRAIN)
    or (ix+CTX_TERRAIN+1)
    jp z,step_done
    ld a,(ix+CTX_ART)
    or (ix+CTX_ART+1)
    jp z,step_done
    call count_give_up
    ld d,0
    ld a,b
    or a
    jr z,record_a
    ld a,(ix+CTX_A_LAST)
    xor 1
    ld d,a
    ld a,1
record_a:
    ld (ix+CTX_A_LAST),a
    ld a,c
    or a
    jr nz,button_b_down
    ld (ix+CTX_B_LAST),0
    jp wait_scheduler
button_b_down:
    ld a,(ix+CTX_B_LAST)
    ld (ix+CTX_B_LAST),1
    or a
    jp nz,wait_scheduler
    inc (ix+CTX_EDGES)
    ld a,d
    or (ix+CTX_PENDING)
    jp nz,drop_edge
    ld a,(iy+8)
    or a
    jp z,drop_edge
    ld l,(iy+0)
    ld h,(iy+1)
    ld a,l
    and 7
    jp nz,drop_edge
    ld de,785
    or a
    sbc hl,de
    jp nc,drop_edge
    ld l,(iy+4)
    ld h,(iy+5)
    ld e,(iy+0)
    ld d,(iy+1)
    or a
    sbc hl,de
    jp c,drop_edge
    ld a,h
    or a
    jp nz,drop_edge
    ld a,l
    cp 192
    jp nc,drop_edge
    ld (ix+CTX_INPUT+4),a
    ld (ix+CTX_SCROLL),e
    ld (ix+CTX_SCROLL+1),d
    ld (ix+CTX_INPUT+0),2
    ld (ix+CTX_INPUT+1),0
    ld (ix+CTX_INPUT+2),1
    ld a,(iy+6)
    ld (ix+CTX_INPUT+3),a
    ld a,(iy+2)
    or a
    jr z,record_facing
    ld a,1
record_facing:
    ld (ix+CTX_INPUT+5),a
    ex de,hl
    ld de,224
scroll_modulo:
    or a
    sbc hl,de
    jr nc,scroll_modulo
    add hl,de
    ld (ix+CTX_INPUT+6),l
    ld (ix+CTX_INPUT+7),0
    ld a,(_pl_preview_egg_x)
    ld (ix+CTX_EGG_X),a
    ld hl,(_pl_preview_egg_world_y)
    ld (ix+CTX_EGG_Y),l
    ld (ix+CTX_EGG_Y+1),h
    call banked_call
    defw _pl_preview_egg_roll_high,4
    ld (ix+CTX_EGG_ROLL),l
    ld (ix+CTX_PENDING),1
    jp wait_scheduler
drop_edge:
    inc (ix+CTX_DROPPED)
wait_scheduler:
    ld l,(ix+CTX_SCHEDULER)
    ld h,(ix+CTX_SCHEDULER+1)
    inc hl
    ld a,(hl)
    or a
    jp nz,step_done
    ld a,(ix+B2_CLASS80)
    or (ix+B2_CLASSA0)
    call nz,service_overlays
    ld a,(ix+CTX_PENDING)
    or a
    call nz,consume_edge
    ld a,(ix+B2_NATURAL20)
    or a
    jp z,step_done
    ld a,4
    call service_terrain
    ld a,l
    or a
    jp z,step_done
    ld a,(writes+4)
    dec a
    add a,a
    add a,a
    ld e,a
    ld d,0
    ld l,(ix+CTX_ART)
    ld h,(ix+CTX_ART+1)
    add hl,de
    ld a,(writes+2)
    ld b,a
    ld a,(writes+0)
    ld e,a
    ld a,(writes+1)
    ld d,a
    call apply_world
    bit 0,l
    jp z,step_done
    inc (ix+CTX_PHASES)
    ld a,(writes+4)
    cp 6
    jp nz,step_done
    ld a,(writes+0)
    ld l,a
    ld h,0
    push hl
    ld a,(writes+1)
    ld l,a
    push hl
    call banked_call
    defw _pl_round_bonus_reveal,5
    pop hl
    pop hl
step_done:
    pop ix
    pop iy
    ret

consume_edge:
    ld (ix+CTX_PENDING),0
    ld l,(ix+CTX_TERRAIN)
    ld h,(ix+CTX_TERRAIN+1)
    ld (reader),hl
    xor a
    ld (reader+5),a
    ld l,(ix+CTX_SCROLL)
    ld h,(ix+CTX_SCROLL+1)
    push hl
    ld l,(ix+CTX_INPUT+6)
    ld h,0
    push hl
    ld hl,reader+2
    push hl
    call banked_call
    defw _pl_sms_make_anchor,4
    pop de
    pop de
    pop de
    ld a,l
    or a
    jr z,reject_edge
    call begin_action
    ld (ix+CTX_LAST_ACTION),a
    or a
    jr z,reject_edge
    inc (ix+CTX_ACCEPTED)
    ret
reject_edge:
    inc (ix+CTX_DROPPED)
    ret

begin_action:
    push ix
    pop hl
    ld de,CTX_INPUT
    add hl,de
    push hl
    ld hl,reader
    push hl
    ld hl,target_xy
    push hl
    call banked_call
    defw _pl_h24_live_target,4
    pop de
    pop de
    pop de
    ld a,l
    or a
    ret z
    ld (action),a
    ld de,(target_xy)
    call cell_offset
    ld de,(reader)
    add hl,de
    ld a,(hl)
    ld (source_class),a
    ld a,(action)
    cp 2
    jr z,request_natural
    cp 3
    jr z,request_block
    cp 4
    jr z,check_overlay80
    cp 1
    jp nz,no_action
    ld a,(source_class)
    cp 0a0h
    jp nz,no_action
    jr request_overlay
check_overlay80:
    ld a,(source_class)
    cp 80h
    jp nz,no_action
    ld a,(ix+CTX_EGG_ROLL)
    add a,2
    and 0ch
    jp nz,no_action
    ld a,(target_xy+1)
    add a,a
    add a,a
    add a,a
    sub (ix+CTX_SCROLL)
    sub 8
    ld b,a
    ld a,(ix+CTX_EGG_Y)
    sub (ix+CTX_SCROLL)
    ld e,a
    ld d,(ix+CTX_EGG_X)
    ld a,(target_xy)
    add a,a
    add a,a
    add a,a
    call touches_actor
    jp nc,no_action
request_overlay:
    call push_request
    ld hl,writes
    push hl
    call banked_call
    defw _pl_b2_request,4
    pop bc
    call clean_request
    ld a,l
    or a
    ret z
    ld hl,writes
    call apply_overlay
    ld a,(action)
    ret
request_natural:
    call push_request
    call banked_call
    defw _pl_b2_request_natural20,4
    call clean_request
    jr action_result
request_block:
    ld a,(source_class)
    cp 40h
    jp nz,no_action
    ld hl,(target_xy)
    ld e,h
    ld d,0
    ld h,0
    push hl
    push de
    ld hl,23h
    push hl
    ld hl,0
    push hl
    call _pl_blocks_begin
    pop bc
    pop bc
    pop bc
    pop bc
action_result:
    ld a,l
    or a
    ret z
    ld a,(action)
    ret
no_action:
    xor a
    ret

; Set up the five shared request arguments below the return address.
push_request:
    pop bc
    push ix
    ld a,(source_class)
    ld l,a
    ld h,0
    push hl
    ld hl,(target_xy)
    ld e,h
    ld d,0
    ld h,0
    push hl
    push de
    ld hl,1
    push hl
    push bc
    ret
clean_request:
    pop de
    pop bc
    pop bc
    pop bc
    pop bc
    pop bc
    push de
    ret

service_terrain:
    push ix
    ld l,a
    ld h,0
    push hl
    ld hl,writes
    push hl
    call banked_call
    defw _pl_b2_service,4
    pop de
    pop de
    pop de
    ret

service_overlays:
    ld a,1
    call service_terrain
    ld a,l
    or a
    ret z
    ld hl,writes
next_overlay:
    push af
    push hl
    call apply_overlay
    pop hl
    push hl
    ld a,(hl)
    add a,a
    add a,a
    add a,a
    ld c,a
    inc hl
    ld a,(hl)
    add a,a
    add a,a
    add a,a
    sub (iy+0)
    ld b,a
    inc hl
    inc hl
    ld a,(hl)
    cp 1
    jr nz,overlay_player
    ld a,(_pl_preview_egg_world_y)
    sub (iy+0)
    ld e,a
    ld a,(_pl_preview_egg_x)
    ld d,a
    ld a,c
    call touches_actor
    jr nc,overlay_next
    ld a,1
    call pl_egg_lose
    jr overlay_next
overlay_player:
    ld a,(iy+4)
    sub (iy+0)
    ld e,a
    ld d,(iy+6)
    ld a,c
    call touches_actor
    call c,_pl_level_player_begin_hit
overlay_next:
    pop hl
    ld de,5
    add hl,de
    pop af
    dec a
    jr nz,next_overlay
    ret

; HL points to the write descriptor. Use existing PNT tiles for 80/90,A0/B0.
apply_overlay:
    ld e,(hl)
    inc hl
    ld d,(hl)
    inc hl
    ld b,(hl)
    push de
    push bc
    call cell_offset
    ld e,(ix+CTX_WORLD)
    ld d,(ix+CTX_WORLD+1)
    ex de,hl
    ld c,(hl)
    inc hl
    ld b,(hl)
    ex de,hl
    add hl,bc
    ld a,(hl)
    ld (overlay_art+0),a
    inc hl
    ld a,(hl)
    ld (overlay_art+1),a
    ld de,31
    add hl,de
    ld a,(hl)
    ld (overlay_art+2),a
    inc hl
    ld a,(hl)
    ld (overlay_art+3),a
    pop bc
    pop de
    ld hl,overlay_art
apply_world:
    ; HL=art, B=class, D=y, E=x
    push hl
    push ix
    pop hl
    push de
    ld de,CTX_TERRAIN
    add hl,de
    pop de
    ex (sp),hl
    push hl
    ld l,e
    ld h,0
    ex (sp),hl
    push hl
    ld l,d
    ld h,0
    ex (sp),hl
    push hl
    ld l,(ix+CTX_SCHEDULER)
    ld h,(ix+CTX_SCHEDULER+1)
    ld l,(hl)
    ld h,0
    ex (sp),hl
    push hl
    ld l,b
    ld h,0
    ex (sp),hl
    push hl
    call banked_call
    defw _pl_terrain_world_set2x2,4
    pop de
    pop de
    pop de
    pop de
    pop de
    pop de
    ld (ix+CTX_LAST_STATUS),l
    ret

cell_offset:
    ld l,d
    ld h,0
    add hl,hl
    add hl,hl
    add hl,hl
    add hl,hl
    add hl,hl
    ld d,0
    add hl,de
    ret

; A/B block origin, D/E actor anchor. Source byte endpoints wrap.
touches_actor:
    ld c,a
    ld a,d
    sub 7
    cp c
    jr z,touches_x_high
    jr c,touches_x_high
    ld d,a
    ld a,c
    add a,16
    cp d
    jr nc,touches_y
    or a
    ret
touches_x_high:
    add a,14
    cp c
    jr z,touches_no
    jr c,touches_no
touches_y:
    ld a,e
    sub 14
    cp b
    jr z,touches_y_high
    jr c,touches_y_high
    ld d,a
    ld a,b
    add a,16
    cp d
    ccf
    ret
touches_y_high:
    ld a,b
    cp e
    ret
touches_no:
    or a
    ret

_pl_b2_live_report:
    push ix
    ld ix,4
    add ix,sp
    ld l,(ix+0)
    ld h,(ix+1)
    ld a,h
    or l
    jr z,report_done
    push hl
    pop ix
    ld hl,_pl_level01_results+40
    ld a,(ix+CTX_EDGES)
    ld (hl),a
    inc hl
    ld a,(ix+CTX_ACCEPTED)
    ld (hl),a
    inc hl
    ld a,(ix+CTX_PHASES)
    ld (hl),a
    inc hl
    ld a,(ix+CTX_LAST_ACTION)
    ld (hl),a
    inc hl
    ld a,(ix+CTX_DROPPED)
    ld (hl),a
    inc hl
    ld a,(ix+CTX_UNSUPPORTED)
    ld (hl),a
    inc hl
    ld a,(ix+CTX_PENDING)
    ld (hl),a
    inc hl
    ld a,(ix+CTX_LAST_STATUS)
    ld (hl),a
report_done:
    pop ix
    ret

SECTION bss_compiler
reader: defs 6
target_xy: defs 2
action: defs 1
source_class: defs 1
writes: defs 30
overlay_art: defs 4

SECTION bss_compiler
pl_give_up_ticks: defw 0
