; Native AY register stream player. The tables stay in their ROM banks.
SECTION code_compiler
PUBLIC pl_music_start_title, pl_music_start_round, pl_music_start_clear, pl_music_stop, pl_music_tick
PUBLIC pl_music_restore_c
EXTERN pl_audio_bank_call, pl_music_round, pl_music_clear, pl_music_title, psg_cursor

pl_music_start_title:
    ld hl,pl_music_title & 0ffffh
    ld a,10
    jr music_start
pl_music_start_round:
    ld hl,pl_music_round & 0ffffh
    ld a,4
    jr music_start
pl_music_start_clear:
    ld hl,pl_music_clear & 0ffffh
    ld a,7
music_start:
    di
    ld (music_bank),a
    ld (music_cursor),hl
    ei
    ret

; Called with interrupts disabled by pl_psg_reset.
pl_music_stop:
    ld hl,0
    ld (music_cursor),hl
    ld a,8
    out (0a0h),a
    xor a
    out (0a1h),a
    ld a,9
    out (0a0h),a
    xor a
    out (0a1h),a
    ret

pl_music_tick:
    ld hl,(music_cursor)
    ld a,l
    or h
    ret z
    ld a,(music_bank)
    cp 10
    jr z,tick_title
    cp 4
    jr nz,tick_clear
    ld hl,music_round_tick & 0ffffh
    jp pl_audio_bank_call
tick_clear:
    ld hl,music_clear_tick & 0ffffh
    jp pl_audio_bank_call

tick_title:
    ld hl,decode_music_tick
    jp pl_audio_bank_call

decode_music_tick:
    ld hl,(music_cursor)
    ld a,(hl)
    inc hl
    cp 255
    jr nz,music_packet
    ld a,(hl)
    inc hl
    ld h,(hl)
    ld l,a
    ld a,h
    or l
    jr z,save_music_cursor
    ld a,(hl)
    inc hl
music_packet:
    ld b,a
    or a
    jr z,save_music_cursor
music_changes:
    ld a,(hl)
    inc hl
    ld c,(hl)
    inc hl
    call music_register
    djnz music_changes
save_music_cursor:
    ld (music_cursor),hl
    ret

; Preserve the music's channel C while a short effect owns it.
music_register:
    push hl
    ld d,a
    ld e,a
    ld a,c
    ld hl,music_shadow
    push bc
    ld c,e
    ld b,0
    add hl,bc
    ld (hl),a
    pop bc
    ld hl,(psg_cursor)
    ld a,d
    cp 7
    jr z,music_mixer
    cp 4
    jr c,music_output
    cp 6
    jr c,music_channel_c
    cp 10
    jr nz,music_output
music_channel_c:
    ld a,h
    or l
    jr nz,music_register_done
music_output:
    ld a,d
    out (0a0h),a
    ld a,c
    out (0a1h),a
music_register_done:
    pop hl
    ret

music_mixer:
    ld a,h
    or l
    jr z,music_write_mixer
    res 2,c
    set 5,c
music_write_mixer:
    ld a,7
    out (0a0h),a
    in a,(0a2h)
    and 0c0h
    or c
    out (0a1h),a
    jr music_register_done

; The caller holds DI. Restore C on the final tick of an effect.
pl_music_restore_c:
    ld hl,(music_cursor)
    ld a,l
    or h
    ret z
    ld a,4
    out (0a0h),a
    ld a,(music_shadow+4)
    out (0a1h),a
    ld a,5
    out (0a0h),a
    ld a,(music_shadow+5)
    out (0a1h),a
    ld a,6
    out (0a0h),a
    ld a,(music_shadow+6)
    out (0a1h),a
    ld a,10
    out (0a0h),a
    ld a,(music_shadow+10)
    out (0a1h),a
    ld a,7
    out (0a0h),a
    in a,(0a2h)
    and 0c0h
    ld hl,music_shadow+7
    or (hl)
    out (0a1h),a
    ret

SECTION CODE_4
music_round_tick:
    jp decode_music_tick
SECTION CODE_7
music_clear_tick:
    jp decode_music_tick

SECTION bss_compiler
music_bank: defs 1
music_cursor: defs 2
music_shadow: defs 11
