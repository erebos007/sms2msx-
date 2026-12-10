; Source SRAM_Load / SRAM_SaveUnlocked. Use only the upper ASCII8 window,
; so the code continues executing in the lower half of logical bank 15.
SECTION CODE_15
PUBLIC pl_progress_load, pl_progress_advance, pl_progress_end
EXTERN GET_P2, _pl_round_number

defc SRAM_WINDOW = 7800h
defc SRAM_BANK = 20h         ; 256 KiB = 32 physical ROM pages
defc SRAM_MAGIC = 0bc10h
defc SRAM_ROUNDS = 0bc20h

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
    jr nz,progress_initialize
    ld a,(SRAM_ROUNDS)
    cp 30
    jr c,progress_initialize
    cp 51
    jr c,progress_store_loaded
progress_initialize:
    ld a,30
    ld (SRAM_ROUNDS),a
    ld hl,4b4fh
    ld (SRAM_MAGIC),hl
progress_store_loaded:
    ld (pl_progress_rounds),a
    pop af
    jr progress_restore_rom

pl_progress_advance:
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
pl_progress_end:

SECTION bss_compiler
PUBLIC pl_progress_rounds
pl_progress_rounds: defb 0
pl_progress_loaded: defb 0
