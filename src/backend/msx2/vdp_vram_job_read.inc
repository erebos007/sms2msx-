; Read a bounded chunk from a four-byte-record job in VRAM. Inline at
; the entry of a consumer loop: RET Z when the job has been consumed,
; otherwise fall through with B=record count and HL=scratch address.
; VDPJ_SET_PAGE selects the descriptor VRAM bank; the caller owns VDP.
    ld a,(VDPJ_COUNT)
    ld b,a
    ld a,(VDPJ_CURSOR)
    ld c,a
    ld a,b
    sub c
    ret z
    cp VDPJ_CHUNK
    jr c,vdpj_chunk_count
    ld a,VDPJ_CHUNK
vdpj_chunk_count:
    push af
    ld b,a
    ld a,c
    add a,b
    ld (VDPJ_CURSOR),a
    ld l,c
    ld h,0
    add hl,hl
    add hl,hl
    call VDPJ_SET_PAGE
    ld a,l
    out ($99),a
    ld a,h
    out ($99),a
    ld a,b
    add a,a
    add a,a
    ld b,a
    ld hl,VDPJ_SCRATCH
    ld c,$98
    inir
    pop af
    ld b,a
    ld hl,VDPJ_SCRATCH
