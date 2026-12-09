; Source C0 block decay. Five pending events retain absolute WORLD
; coordinates while the SMS event timer advances 86h through 81h.
SECTION CODE_1
PUBLIC _pl_c0_live_reset, _pl_c0_live_contact, _pl_c0_live_service
EXTERN banked_call, _pl_terrain_world_set2x2

defc SLOT_TAG = 0
defc SLOT_TIMER = 1
defc SLOT_NAME = 2
defc SLOT_X = 4
defc SLOT_Y = 5
defc SLOT_BYTES = 6
defc SLOT_COUNT = 5

_pl_c0_live_reset:
    ld hl,2
    add hl,sp
    ld e,(hl)
    inc hl
    ld d,(hl)
    ld (art),de
    ld hl,c0_slots
    ld de,c0_slots+1
    ld bc,SLOT_BYTES*SLOT_COUNT-1
    ld (hl),0
    ldir
    xor a
    ld (last_random),a
    ret

_pl_c0_live_contact:
    push ix
    push iy
    ld iy,6
    add iy,sp
    ld l,(iy+2)
    ld h,(iy+3)
    ld de,880
    or a
    sbc hl,de
    jp nc,contact_done
    add hl,de
    ld e,(iy+0)
    ld d,(iy+1)
    or a
    sbc hl,de
    jp c,contact_done
    ld a,h
    or a
    jp nz,contact_done
    ld a,l
    cp 192
    jp nc,contact_done
    ld l,(iy+2)
    ld h,(iy+3)
    srl h
    rr l
    srl h
    rr l
    srl h
    rr l
    ld a,l
    and 0feh
    ld d,a
    ld a,(iy+4)
    rrca
    rrca
    rrca
    and 1eh
    ld e,a
    ld ix,c0_slots
    ld hl,0
    ld b,SLOT_COUNT
find_slot:
    ld a,(ix+SLOT_TAG)
    or a
    jr z,possible_slot
    ld a,(ix+SLOT_X)
    cp e
    jr nz,next_slot
    ld a,(ix+SLOT_Y)
    cp d
    jr z,contact_done
    jr next_slot
possible_slot:
    ld a,l
    or h
    jr nz,next_slot
    push ix
    pop hl
next_slot:
    push bc
    ld bc,SLOT_BYTES
    add ix,bc
    pop bc
    djnz find_slot
    ld a,l
    or h
    jr z,contact_done
    push hl
    pop ix
    ld (ix+SLOT_TAG),86h
    ld (ix+SLOT_TIMER),1
    ld (ix+SLOT_X),e
    ld (ix+SLOT_Y),d
    ld a,d
contact_name_mod:
    sub 28
    jr nc,contact_name_mod
    add a,28
    ld l,a
    ld h,0
    add hl,hl
    add hl,hl
    add hl,hl
    add hl,hl
    add hl,hl
    add hl,hl
    ld a,e
    add a,a
    or l
    ld l,a
    ld de,3800h
    add hl,de
    ld (ix+SLOT_NAME),l
    ld (ix+SLOT_NAME+1),h
contact_done:
    pop iy
    pop ix
    ret

_pl_c0_live_service:
    push ix
    push iy
    ld iy,6
    add iy,sp
    ld ix,c0_slots
    ld b,SLOT_COUNT
c0_service_next:
    ld a,(ix+SLOT_TAG)
    or a
    jr z,c0_service_advance
    dec (ix+SLOT_TIMER)
    jr nz,c0_service_advance
    dec a
    and 15
    jr z,c0_finish_slot
    dec (ix+SLOT_TAG)
    ld (ix+SLOT_TIMER),16
    push bc
    ld c,60h
    cp 3
    jr nc,phase_class
    ld c,0
phase_class:
    cp 1
    jr z,final_variant
    neg
    add a,5
    add a,a
    add a,a
    jr apply_phase
final_variant:
    ld hl,last_random
    ld a,r
    and 15
    cp (hl)
    jr nz,save_variant
    inc a
    and 15
save_variant:
    ld (hl),a
    ld l,a
    ld h,0
    ld de,variants
    add hl,de
    ld a,(hl)
    add a,a
    add a,a
    add a,16
apply_phase:
    ld e,a
    ld d,0
    ld hl,(art)
    add hl,de
    ex de,hl
    ld l,(iy+2)
    ld h,(iy+3)
    push hl
    ld l,(ix+SLOT_X)
    ld h,0
    push hl
    ld l,(ix+SLOT_Y)
    push hl
    ld l,(iy+0)
    push hl
    ld l,c
    push hl
    push de
    call banked_call
    defw _pl_terrain_world_set2x2,4
    ld hl,12
    add hl,sp
    ld sp,hl
    pop bc
    jr c0_service_advance
c0_finish_slot:
    ld (ix+SLOT_TAG),0
    ld (ix+SLOT_TIMER),0
c0_service_advance:
    ld de,SLOT_BYTES
    add ix,de
    dec b
    jp nz,c0_service_next
    pop iy
    pop ix
    ret

variants: defb 0,0,1,0,0,0,2,0,0,0,3,0,0,0,3,0

SECTION bss_compiler
c0_slots: defs SLOT_BYTES*SLOT_COUNT
art: defw 0
last_random: defb 0
