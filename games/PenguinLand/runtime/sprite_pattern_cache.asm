; Mode 2 mask residency. A slot referenced by the displayed SAT or
; already assigned to the staged SAT cannot be overwritten.
SECTION code_compiler
PUBLIC pl_sprite_cache_reset, pl_sprite_cache_resolve_regs
PUBLIC pl_shift_sprite_rows
EXTERN banked_call, pl_sprite_edge_flags
EXTERN _pl_sprite_masks, _sms2msx_vdp_upload_ram_atomic

pl_sprite_cache_reset:
    ld hl,_cache_slot
    ld de,_cache_slot+1
    ld bc,1663
    ld (hl),255
    ldir
    xor a
    ld (next_victim),a
    inc a
    ld (sprite_epoch),a
    ld hl,_slot_usage
    ld de,_slot_usage+1
    ld bc,63
    ld (hl),0
    ldir
    ret

; Transfer a 16-byte mask half or palette. A=0 moves rows down,
; A=1 moves rows up, and A=2 keeps only the last row in the first slot.
pl_shift_sprite_rows:
    cp 1
    jr z,shift_rows_up
    cp 2
    jr z,shift_rows_tail
    xor a
    ld (de),a
    inc de
    ld bc,15
    ldir
    inc hl
    ret
shift_rows_up:
    inc hl
    ld bc,15
    ldir
    xor a
    ld (de),a
    inc de
    ret
shift_rows_tail:
    ld bc,15
    add hl,bc
    ld a,(hl)
    inc hl
    ld (de),a
    inc de
    xor a
    ld b,15
shift_tail_fill:
    ld (de),a
    inc de
    djnz shift_tail_fill
    ret

SECTION CODE_5
PUBLIC _pl_sprite_cache_reset, _pl_sprite_cache_resolve
_pl_sprite_cache_reset:
    jp pl_sprite_cache_reset

; Stack entry retained for the legacy C callers.
_pl_sprite_cache_resolve:
    ld hl,2
    add hl,sp
    ld a,(hl)
    inc hl
    inc hl
    ld e,(hl)
    inc hl
    ld d,(hl)
    ex de,hl
    jp pl_sprite_cache_resolve_regs

SECTION code_compiler
; A = sprite count, HL = first SAT entry.
pl_sprite_cache_resolve_regs:
    push af
    push hl
    call next_epoch
    pop hl
    pop af
    or a
    ret z
    ld b,a
    ld c,0
    push ix
    inc hl
    inc hl
    push hl
    pop ix
resolve_next:
    ld l,(ix+0)
    ld h,(ix+1)
    ld de,_cache_slot
    add hl,de
    ld a,(hl)
    cp 255
    jr nz,resolve_ready
    bit 0,c
    jr nz,resolve_missing
    ; Keep bank 5 mapped for the remainder of this SAT.
    push bc
    call banked_call
    defw resolve_banked_tail,5
    pop bc
    pop ix
    ret
resolve_missing:
    or a
    sbc hl,de
    push bc
    call allocate_mask & 0ffffh
    pop bc
resolve_ready:
    ld e,a
    ld d,0
    ld hl,_slot_usage
    add hl,de
    ld a,(sprite_epoch)
    ld (hl),a
    ld a,e
    add a,a
    add a,a
    ld (ix+0),a
    ld (ix+1),0
    ld de,4
    add ix,de
    djnz resolve_next
    pop ix
    ret

; The displayed and staged SATs pin the previous and current epochs.
; Rebase on wrap so an old slot cannot look current 256 frames later.
next_epoch:
    ld a,(sprite_epoch)
    inc a
    jr nz,save_epoch
    ld hl,_slot_usage
    ld b,64
rebase_slot:
    ld a,(hl)
    inc a
    ld a,0
    jr nz,save_slot_epoch
    inc a
save_slot_epoch:
    ld (hl),a
    inc hl
    djnz rebase_slot
    ld a,2
save_epoch:
    ld (sprite_epoch),a
    ret

SECTION CODE_5
; IX points at the first missing entry. The caller stacked BC.
resolve_banked_tail:
    ld hl,3
    add hl,sp
    ld b,(hl)
    ld c,1
    push ix
    jp resolve_next

; HL = mask ID. Return the allocated physical slot in A.
allocate_mask:
    push hl
    ld a,(next_victim)
    ld c,a
find_slot:
    ld l,c
    ld h,0
    ld de,_slot_usage
    add hl,de
    ld e,(hl)
    ld a,(sprite_epoch)
    cp e
    jr z,slot_pinned
    dec a
    cp e
    jr nz,have_slot
slot_pinned:
    ld a,c
    inc a
    and 63
    ld c,a
    jr find_slot
have_slot:
    ld a,c
    inc a
    and 63
    ld (next_victim),a
    ld l,c
    ld h,0
    add hl,hl
    ld de,_cache_mask
    add hl,de
    ld e,(hl)
    inc hl
    ld d,(hl)
    ld a,c
    pop bc
    ld (hl),b
    dec hl
    ld (hl),c
    push af
    ld a,d
    and e
    inc a
    jr z,register_slot
    ld hl,_cache_slot
    add hl,de
    ld (hl),255
register_slot:
    ld hl,_cache_slot
    add hl,bc
    pop af
    ld (hl),a
    push af
    ld hl,0
    push hl
    ld l,a
    call times_32
    ld de,0a000h
    add hl,de
    push hl
    call get_mask_data
    push hl
    ld hl,32
    push hl
    call _sms2msx_vdp_upload_ram_atomic
    pop de
    pop de
    pop de
    pop de
    pop af
    ret

get_mask_data:
    ld l,c
    ld a,b
    and 1
    ld h,a
    push hl
    call times_32
    ld de,_pl_sprite_masks
    add hl,de
    ex (sp),hl
    ld a,b
    and 6
    jr z,unshifted_mask
    cp 4
    ld a,2
    jr z,shift_both_halves
    ld de,pl_sprite_edge_flags
    add hl,de
    ld a,(hl)
    and 1
shift_both_halves:
    pop hl
    ld de,shifted_mask
    push af
    call pl_shift_sprite_rows
    pop af
    call pl_shift_sprite_rows
    ld hl,shifted_mask
    ret
unshifted_mask:
    pop hl
    ret

times_32:
    add hl,hl
    add hl,hl
    add hl,hl
    add hl,hl
    add hl,hl
    ret

SECTION bss_compiler
_cache_slot: defs 1536
_cache_mask: defs 128
_slot_usage: defs 64
next_victim: defs 1
sprite_epoch: defs 1
shifted_mask: defs 32
