; Source: SMS Title_SecretCode and sound-test state at 4921h.
SECTION CODE_15
PUBLIC pl_sound_test, pl_sound_test_poll
EXTERN wait_vblank, _read_direction, title_rect, pl_frontend_unpack
EXTERN _sms2msx_vdp_set_palette, _sms2msx_vdp_blank, _sms2msx_vdp_unblank
EXTERN pl_psg_reset, pl_psg_request, pl_music_start_title, pl_music_start_round, pl_music_start_clear
EXTERN pl_sound_test_screen, pl_sound_test_palette, pl_sound_test_labels, pl_sound_test_requests

pl_sound_test:
    di
    call _sms2msx_vdp_blank
    ld b,16
sound_test_blank_wait:
    call wait_vblank
    djnz sound_test_blank_wait
    di
    ld hl,pl_sound_test_palette
    push hl
    ld hl,16
    push hl
    call _sms2msx_vdp_set_palette
    pop hl
    pop hl
    ld hl,pl_sound_test_screen
    ld de,0
    call pl_frontend_unpack
    xor a
    ld (sound_test_index),a
    ld (sound_test_direction),a
    inc a
    ld (sound_test_button),a
    call sound_test_draw
    call _sms2msx_vdp_unblank
    call pl_psg_reset

pl_sound_test_poll:
    call wait_vblank
    call sound_test_read_direction
    ld a,(sound_test_direction)
    ld b,a
    ld a,l
    ld (sound_test_direction),a
    cp b
    call nz,sound_test_move

    call sound_test_read_button
    jr nz,sound_test_pressed
    ld (sound_test_button),a
    jr pl_sound_test_poll
sound_test_pressed:
    ld a,(sound_test_button)
    or a
    jr nz,pl_sound_test_poll
    inc a
    ld (sound_test_button),a
    ld a,(sound_test_index)
    ld l,a
    ld h,0
    ld de,pl_sound_test_requests
    add hl,de
    ld a,(hl)
    or a
    ret z
    cp 81h
    jr nz,sound_test_round
    call pl_music_start_title
    jr pl_sound_test_poll
sound_test_round:
    cp 82h
    jr nz,sound_test_clear
    call pl_music_start_round
    jr pl_sound_test_poll
sound_test_clear:
    cp 83h
    jr nz,sound_test_effect
    call pl_music_start_clear
    jr pl_sound_test_poll
sound_test_effect:
    call pl_psg_request
    jr pl_sound_test_poll

sound_test_move:
    cp 1
    jr z,sound_test_up
    cp 5
    ret nz
    ld a,(sound_test_index)
    cp 14
    jr nc,sound_test_changed
    inc a
    jr sound_test_changed
sound_test_up:
    ld a,(sound_test_index)
    or a
    jr z,sound_test_changed
    dec a
sound_test_changed:
    ld (sound_test_index),a
    call pl_psg_reset
    di
    call sound_test_draw
    ei
    ret

sound_test_draw:
    ld a,(sound_test_index)
    ld h,a
    ld l,0
    srl h
    rr l
    ld d,a
    ld e,0
    add hl,de                ; 384 bytes per 96x8 label
    ld de,pl_sound_test_labels
    add hl,de
    ld de,128*128+40
    ld bc,0830h
    jp title_rect

sound_test_read_direction:
    ld a,8
    call 0141h
    ld l,1
    bit 5,a
    ret z
    ld l,5
    bit 6,a
    ret z
    jp _read_direction

sound_test_read_button:
    ld a,4                    ; SNSMAT: N is row 4, bit 3.
    call 0141h
    and 8
    jr z,sound_test_key
    ld a,3
    call 00d8h
    or a
    ret nz
    ld a,4
    call 00d8h
    or a
    ret
sound_test_key:
    inc a
    ret

SECTION bss_compiler
sound_test_index: defb 0
sound_test_direction: defb 0
sound_test_button: defb 0
