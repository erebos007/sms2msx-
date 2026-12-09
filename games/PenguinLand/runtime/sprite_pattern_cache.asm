; Mode 2 mask residency. A slot referenced by the displayed SAT or
; already assigned to the staged SAT cannot be overwritten.
SECTION CODE_5
PUBLIC _pl_sprite_cache_reset, _pl_sprite_cache_resolve
EXTERN _pl_sprite_masks, _sms2msx_vdp_upload_ram_atomic

_pl_sprite_cache_reset:
    ld hl,_cache_slot
    ld de,_cache_slot+1
    ld bc,639
    ld (hl),255
    ldir
    xor a
    ld (next_victim),a
    ld hl,_slot_usage
    ld de,_slot_usage+1
    ld bc,63
    ld (hl),0
    ldir
    ret

_pl_sprite_cache_resolve:
    push ix
    ld hl,4
    add hl,sp
    ld b,(hl)
    ld a,b
    or a
    jr z,retire_slots
    inc hl
    inc hl
    ld e,(hl)
    inc hl
    ld d,(hl)
    inc de
    inc de
    push de
    pop ix
resolve_next:
    ld l,(ix+0)
    ld h,(ix+1)
    ld de,_cache_slot
    add hl,de
    ld a,(hl)
    cp 255
    jr nz,resolve_ready
    or a
    sbc hl,de
    push bc
    call allocate_mask
    pop bc
resolve_ready:
    ld e,a
    ld d,0
    ld hl,_slot_usage
    add hl,de
    set 1,(hl)
    add a,a
    add a,a
    ld (ix+0),a
    ld (ix+1),0
    ld de,4
    add ix,de
    djnz resolve_next
retire_slots:
    pop ix
    ld hl,_slot_usage
    ld b,64
retire_next:
    srl (hl)
    inc hl
    djnz retire_next
    ret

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
    ld a,(hl)
    or a
    jr z,have_slot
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
    ld l,c
    ld h,b
    call times_32
    ld de,_pl_sprite_masks
    add hl,de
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

times_32:
    add hl,hl
    add hl,hl
    add hl,hl
    add hl,hl
    add hl,hl
    ret

SECTION bss_compiler
_cache_slot: defs 512
_cache_mask: defs 128
_slot_usage: defs 64
next_victim: defs 1
