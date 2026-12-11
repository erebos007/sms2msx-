; Immutable PNT upload snapshot. The caller owns the scheduler revision
; and acknowledges a slice only after its VRAM transaction completes.
IFDEF SMS2MSX_PNT_BANKED
SECTION CODE_4
ELSE
SECTION code_compiler
ENDIF
PUBLIC _pl_pnt_chunk_reset, _pl_pnt_chunk_abort, _pl_pnt_chunk_begin
PUBLIC _pl_pnt_chunk_begin_limited, _pl_pnt_chunk_peek, _pl_pnt_chunk_ack

defc BASE = 0
defc SIZE = 2
defc SENT = 3
defc IN_FLIGHT = 4
defc ACTIVE = 5
defc LIMIT = 6
defc BUFFER = 7

PUBLIC _sms2msx_pnt_chunk_abort
_sms2msx_pnt_chunk_abort:
_pl_pnt_chunk_abort:
PUBLIC _sms2msx_pnt_chunk_reset
_sms2msx_pnt_chunk_reset:
_pl_pnt_chunk_reset:
    ld hl,2
    add hl,sp
    ld e,(hl)
    inc hl
    ld d,(hl)
    ld a,d
    or e
    ret z
    ex de,hl
    xor a
    ld b,6
reset_header:
    ld (hl),a
    inc hl
    djnz reset_header
    ld (hl),8
    ret

PUBLIC _sms2msx_pnt_chunk_begin
_sms2msx_pnt_chunk_begin:
_pl_pnt_chunk_begin:
    push ix
    ld ix,4
    add ix,sp
    ld c,8
    jr begin_slice
PUBLIC _sms2msx_pnt_chunk_begin_limited
_sms2msx_pnt_chunk_begin_limited:
_pl_pnt_chunk_begin_limited:
    push ix
    ld ix,4
    add ix,sp
    ld c,(ix+0)
    inc ix
    inc ix
begin_slice:
    ld a,c
    cp 8
    jr z,begin_size
    cp 16
    jr z,begin_size
    cp 32
    jr nz,begin_fail
begin_size:
    ld a,(ix+0)
    or a
    jr z,begin_fail
    cp 33
    jr nc,begin_fail
    ld b,a
    cp 1
    jr z,begin_pointers
    and 7
    jr nz,begin_fail
begin_pointers:
    ld e,(ix+2)
    ld d,(ix+3)
    ld a,d
    or e
    jr z,begin_fail
    ld l,(ix+6)
    ld h,(ix+7)
    ld a,h
    or l
    jr z,begin_fail
    push iy
    push hl
    pop iy
    ld a,(iy+ACTIVE)
    or a
    jr nz,begin_busy
    ld a,(ix+4)
    ld (iy+BASE),a
    ld a,(ix+5)
    ld (iy+BASE+1),a
    ld (iy+SIZE),b
    ld (iy+SENT),0
    ld (iy+IN_FLIGHT),0
    ld (iy+LIMIT),c
    ld c,b
    ld b,0
    push bc
    ld bc,BUFFER
    add hl,bc
    pop bc
    ex de,hl
    ldir
    ld (iy+ACTIVE),1
    pop iy
    ld hl,1
    pop ix
    ret
begin_busy:
    pop iy
begin_fail:
    ld hl,0
    pop ix
    ret

PUBLIC _sms2msx_pnt_chunk_peek
_sms2msx_pnt_chunk_peek:
_pl_pnt_chunk_peek:
    push ix
    push iy
    ld ix,6
    add ix,sp
    ld a,(ix+0)
    or (ix+1)
    jr z,peek_fail
    ld a,(ix+2)
    or (ix+3)
    jr z,peek_fail
    ld a,(ix+4)
    or (ix+5)
    jr z,peek_fail
    ld l,(ix+6)
    ld h,(ix+7)
    ld a,h
    or l
    jr z,peek_fail
    push hl
    pop iy
    ld a,(iy+ACTIVE)
    or a
    jr z,peek_fail
    call slice_size
    jr z,peek_fail
    ld (iy+IN_FLIGHT),1
    ld l,(ix+0)
    ld h,(ix+1)
    ld (hl),a
    ld e,(iy+SENT)
    ld d,0
    ld l,(iy+BASE)
    ld h,(iy+BASE+1)
    add hl,de
    ld c,(ix+4)
    ld b,(ix+5)
    ld a,l
    ld (bc),a
    inc bc
    ld a,h
    ld (bc),a
    push iy
    pop hl
    ld bc,BUFFER
    add hl,bc
    add hl,de
    ld c,(ix+2)
    ld b,(ix+3)
    ld a,l
    ld (bc),a
    inc bc
    ld a,h
    ld (bc),a
    ld hl,1
    jr peek_return
peek_fail:
    ld hl,0
peek_return:
    pop iy
    pop ix
    ret

PUBLIC _sms2msx_pnt_chunk_ack
_sms2msx_pnt_chunk_ack:
_pl_pnt_chunk_ack:
    push iy
    ld hl,4
    add hl,sp
    ld e,(hl)
    inc hl
    ld d,(hl)
    ld a,d
    or e
    jr z,ack_partial
    push de
    pop iy
    ld a,(iy+ACTIVE)
    or a
    jr z,ack_partial
    ld a,(iy+IN_FLIGHT)
    or a
    jr z,ack_partial
    ld (iy+IN_FLIGHT),0
    call slice_size
    add a,(iy+SENT)
    ld (iy+SENT),a
    cp (iy+SIZE)
    jr nz,ack_partial
    ld (iy+ACTIVE),0
    ld hl,1
    pop iy
    ret
ack_partial:
    ld hl,0
    pop iy
    ret

slice_size:
    ld a,(iy+SIZE)
    sub (iy+SENT)
    ret z
    cp (iy+LIMIT)
    ret c
    ld a,(iy+LIMIT)
    or a
    ret
