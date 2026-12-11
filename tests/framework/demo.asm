SECTION code_compiler
PUBLIC sms2msx_game_init, sms2msx_game_tick, sms2msx_game_present
PUBLIC demo_held, demo_edges, demo_ticks, demo_frames
EXTERN sms2msx_psg_write
IFDEF SMS2MSX_DEMO_VIDEO
EXTERN demo_video_init, demo_video_present
ENDIF
IFNDEF SMS2MSX_DISPLAY_HZ
defc SMS2MSX_DISPLAY_HZ = 60
ENDIF
IFNDEF SMS2MSX_LOGIC_HZ
defc SMS2MSX_LOGIC_HZ = 60
ENDIF

sms2msx_game_init:
IFDEF SMS2MSX_DEMO_VIDEO
    call demo_video_init
ELSE
    ld hl,caption
print_caption:
    ld a,(hl)
    inc hl
    or a
    jr z,caption_done
    push hl
    call 00a2h                    ; BIOS CHPUT
    pop hl
    jr print_caption
caption_done:
ENDIF
    ld b,SMS2MSX_DISPLAY_HZ
    ld c,SMS2MSX_LOGIC_HZ
    ret

sms2msx_game_tick:
    ld (demo_held),a
    ld a,(demo_edges)
    or b
    ld (demo_edges),a
    ld hl,(demo_ticks)
    inc hl
    ld (demo_ticks),hl
    ld a,b
    and 30h
    ret z
    ld e,100
    bit 5,b
    jr z,tone
    ld e,200
tone:
    xor a
    call sms2msx_psg_write
    ld a,1
    ld e,0
    call sms2msx_psg_write
    ld a,7
    ld e,3eh
    call sms2msx_psg_write
    ld a,8
    ld e,16
    call sms2msx_psg_write
    ld a,11
    ld e,0
    call sms2msx_psg_write
    ld a,12
    ld e,16
    call sms2msx_psg_write
    ld a,13
    ld e,0
    jp sms2msx_psg_write

sms2msx_game_present:
IFDEF SMS2MSX_DEMO_VIDEO
    ld a,(demo_edges)
    and 20h
    call demo_video_present
ENDIF
    ld hl,(demo_frames)
    inc hl
    ld (demo_frames),hl
    ld a,l
    cp 50
    ret nz
    ld a,h
    or a
    ret nz
    ; Deliberate rendering delay for the catch-up regression.
    halt
    halt
    halt
    ret

caption: defb "SMS2MSX - FLECHES / ESPACE / N",0

SECTION bss_compiler
demo_held: defb 0
demo_edges: defb 0
demo_ticks: defw 0
demo_frames: defw 0
