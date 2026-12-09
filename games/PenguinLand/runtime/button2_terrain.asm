; Button 2 terrain timers for the playable cartridge. Class 40 uses
; the independent moving-block actor. See the C fixtures for H19 diagnostics.
SECTION CODE_4
PUBLIC _pl_b2_init, _pl_b2_request, _pl_b2_request_natural20, _pl_b2_service

defc NATURAL = 23

_pl_b2_init:
    ld hl,2
    add hl,sp
    ld a,(hl)
    inc hl
    ld h,(hl)
    ld l,a
    or h
    ret z
    ld d,h
    ld e,l
    inc de
    ld (hl),0
    ld bc,27
    ldir
    ret

_pl_b2_request:
    push ix
    ld ix,4
    add ix,sp
    ld e,(ix+0)
    ld d,(ix+1)
    ld a,d
    or e
    jr z,request_failed
    xor a
    ld hl,3
    add hl,de
    ld (hl),a
    inc hl
    ld (hl),a
    inc ix
    inc ix
    call check_request
    jr z,request_failed
    ld a,(ix+6)
    ld b,1
    cp 80h
    jr z,request_overlay
    cp 0a0h
    jr nz,request_failed
    inc b
    inc hl
    inc hl
    inc hl
    inc hl
request_overlay:
    ld a,(hl)
    or a
    jr nz,request_failed
    ld (hl),1
    inc hl
    ld (hl),32
    inc hl
    ld a,(ix+4)
    ld (hl),a
    ld (de),a
    inc hl
    inc de
    ld a,(ix+2)
    ld (hl),a
    ld (de),a
    inc de
    ld a,(ix+6)
    add a,10h
    ld (de),a
    inc de
    ld a,b
    ld (de),a
request_ok:
    ld l,1
    pop ix
    ret
request_failed:
    ld l,0
    pop ix
    ret

_pl_b2_request_natural20:
    push ix
    ld ix,4
    add ix,sp
    ld a,(ix+6)
    cp 20h
    jr nz,request_failed
    call check_request
    jr z,request_failed
    ld de,NATURAL
    add hl,de
    ld a,(hl)
    or a
    jr nz,request_failed
    ld (hl),1
    inc hl
    ld (hl),3
    inc hl
    ld (hl),0
    inc hl
    ld a,(ix+4)
    ld (hl),a
    inc hl
    ld a,(ix+2)
    ld (hl),a
    jr request_ok

; Common Small-C argument layout, last argument first in the stack.
; Return NZ and HL=state on success.
check_request:
    ld a,(ix+0)
    or a
    ret z
    ld a,(ix+4)
    cp 31
    jr nc,invalid_cell
    ld a,(ix+2)
    cp 109
    jr nc,invalid_cell
    or (ix+4)
    and 1
    jr nz,invalid_cell
    ld l,(ix+8)
    ld h,(ix+9)
    ld a,h
    or l
    ret
invalid_cell:
    xor a
    ret

_pl_b2_service:
    push ix
    ld ix,4
    add ix,sp
    ld l,(ix+4)
    ld h,(ix+5)
    ld e,(ix+0)
    ld d,(ix+1)
    ld c,0
    ld a,h
    or l
    jr z,service_done
    ld a,d
    or e
    jr z,service_done
    bit 0,(ix+2)
    jr z,natural_check
    push hl
    ld a,80h
    ld b,1
    call service_overlay
    pop hl
    push hl
    inc hl
    inc hl
    inc hl
    inc hl
    ld a,0a0h
    ld b,2
    call service_overlay
    pop hl
natural_check:
    bit 2,(ix+2)
    jr z,service_done
    push de
    ld de,NATURAL
    add hl,de
    pop de
    ld a,(hl)
    or a
    jr z,service_done
    inc hl
    dec (hl)
    jr nz,service_done
    inc hl
    inc (hl)
    ld b,(hl)
    ld a,b
    cp 6
    jr z,natural_expired
    dec hl
    ld (hl),4
    inc hl
    jr natural_write
natural_expired:
    dec hl
    dec hl
    ld (hl),0
    inc hl
    inc hl
natural_write:
    inc hl
    ld a,(hl)
    ld (de),a
    inc hl
    inc de
    ld a,(hl)
    ld (de),a
    inc de
    ld a,b
    cp 5
    ld a,0
    jr nc,natural_class_value
    ld a,60h
natural_class_value:
    ld (de),a
    inc de
    ld a,4
    ld (de),a
    inc de
    ld a,b
    ld (de),a
    inc c
service_done:
    ld l,c
    pop ix
    ret

service_overlay:
    push af
    ld a,(hl)
    or a
    jr z,overlay_wait
    inc hl
    dec (hl)
    jr nz,overlay_wait
    dec hl
    ld (hl),0
    inc hl
    inc hl
    ld a,(hl)
    ld (de),a
    inc de
    inc hl
    ld a,(hl)
    ld (de),a
    inc de
    pop af
    ld (de),a
    inc de
    ld a,b
    ld (de),a
    inc de
    xor a
    ld (de),a
    inc de
    inc c
    ret
overlay_wait:
    pop af
    ret
