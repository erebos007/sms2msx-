; Source SRAM_Load / SRAM_SaveUnlocked. Use only the upper ASCII8 window,
; so the code continues executing in the lower half of logical bank 15.
SECTION CODE_15
PUBLIC pl_progress_load, pl_progress_advance, pl_progress_end
PUBLIC pl_editor_sram_load, pl_editor_sram_save
PUBLIC pl_editor_sram_available, pl_editor_sram_slot
EXTERN GET_P2, _pl_round_number, _level_world, campaign_codes, editor_erase_budget
EXTERN pl_dev_all_rounds

defc SRAM_WINDOW = 7800h
defc SRAM_BANK = 20h         ; 256 KiB = 32 physical ROM pages
defc SRAM_RECORDS = 0a010h
defc SRAM_EDITOR_WRITTEN = 0a008h
defc SRAM_EDITED = 0bc00h
defc SRAM_MAGIC = 0bc10h
defc SRAM_ROUNDS = 0bc20h
defc EDITOR_DRAFT = _level_world+3080
defc SLOT_COUNT = 15
defc SLOT_STRIDE = 448
defc MAP_BYTES = 440

pl_progress_load:
    ld a,(pl_progress_loaded)
    or a
    ret nz
    inc a
    ld (pl_progress_loaded),a
    call progress_map_sram
    push af
    ld hl,(SRAM_MAGIC)
    ld de,4b4fh
    or a
    sbc hl,de
    jr z,progress_read_limit
    xor a
    ld hl,SRAM_EDITED
    ld b,SLOT_COUNT
progress_clear_editor_list:
    ld (hl),a
    inc hl
    djnz progress_clear_editor_list
    ld hl,4b4fh
    ld (SRAM_MAGIC),hl
    jr progress_default
progress_read_limit:
    ld a,(SRAM_ROUNDS)
    cp 30
    jr c,progress_default
    cp 51
    jr c,progress_store_loaded
progress_default:
    ld a,30
    ld (SRAM_ROUNDS),a
progress_store_loaded:
    ld (pl_progress_rounds),a
    ld hl,(SRAM_MAGIC)
    ld de,4b4fh
    or a
    sbc hl,de
    jr nz,progress_loaded
    inc l
    ld a,l
    ld (pl_editor_sram_available),a
progress_loaded:
    pop af
    jr progress_restore_rom

pl_progress_advance:
    ld a,(pl_dev_all_rounds)
    or a
    ret nz
    ld a,(_pl_round_number)
    cp 31
    ret c
    cp 51
    ret nc
    ld (pl_progress_rounds),a
    call progress_map_sram
    push af
    ld a,(pl_progress_rounds)
    ld (SRAM_ROUNDS),a
    pop af
progress_restore_rom:
    ld (SRAM_WINDOW),a
    ei
    ret

progress_map_sram:
    di
    call GET_P2
    inc a
    ld b,a
    ld a,SRAM_BANK
    ld (SRAM_WINDOW),a
    ld a,b
    ret
; SRAM_SaveRound: 440 map bytes and one counter, with an ordered slot list.
pl_editor_sram_save:
    call progress_map_sram
    push af
    ld hl,0
    ld (SRAM_EDITOR_WRITTEN),hl
    call editor_sram_address
    ex de,hl
    ld hl,campaign_codes
    ld bc,MAP_BYTES
    ldir
    ld a,(editor_erase_budget)
    ld (de),a
    call editor_sram_find
    jr z,editor_sram_written
    ld hl,SRAM_EDITED
    ld b,SLOT_COUNT
editor_sram_find_empty:
    ld a,(hl)
    or a
    jr z,editor_sram_mark
    cp SLOT_COUNT+1
    jr nc,editor_sram_mark
    inc hl
    djnz editor_sram_find_empty
    jr editor_sram_written
editor_sram_mark:
    ld a,(pl_editor_sram_slot)
    ld (hl),a
editor_sram_written:
    ld hl,4b4fh
    ld (SRAM_EDITOR_WRITTEN),hl
    ld l,1
    pop af
    jr progress_restore_rom

; Leave interrupts masked for the editor's redraw. L is the load result.
pl_editor_sram_load:
    call progress_map_sram
    push af
    call editor_sram_find
    jr nz,editor_sram_missing
    call editor_sram_address
    ld a,(hl)
    cp 10h
    jr nz,editor_sram_missing
    inc hl
    ld a,(hl)
    dec hl
    or a
    jr nz,editor_sram_missing
    push hl
    ld bc,MAP_BYTES
editor_sram_check_cell:
    ld a,(hl)
    cp 0b0h
    jr nc,editor_sram_invalid
    and 0fh
    cp 11
    jr nc,editor_sram_invalid
    inc hl
    dec bc
    ld a,b
    or c
    jr nz,editor_sram_check_cell
    ld a,(hl)
    cp 6
    jr nc,editor_sram_invalid
    ld (editor_erase_budget),a
    pop hl
    ld de,EDITOR_DRAFT
    ld bc,MAP_BYTES
    ldir
    ld l,1
    jr editor_sram_restore
editor_sram_invalid:
    pop hl
editor_sram_missing:
    ld l,0
editor_sram_restore:
    pop af
    ld (SRAM_WINDOW),a
    ret

editor_sram_find:
    ld a,(pl_editor_sram_slot)
    ld hl,SRAM_EDITED
    ld bc,SLOT_COUNT
    cpir
    ret

editor_sram_address:
    ld a,(pl_editor_sram_slot)
    ld hl,SRAM_RECORDS
    ld de,SLOT_STRIDE
editor_sram_address_step:
    dec a
    ret z
    add hl,de
    jr editor_sram_address_step
pl_progress_end:

SECTION bss_compiler
PUBLIC pl_progress_rounds
pl_progress_rounds: defb 0
pl_progress_loaded: defb 0
pl_editor_sram_available: defb 0
pl_editor_sram_slot: defb 0
