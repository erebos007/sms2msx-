; Asset-free SCREEN5 fixture: shift a clean hidden page in place, then
; complete the 32-pixel edge from another page and CPU data. The safe
; variant uploads only rows whose source HMMM has completed.
org $4000
start:
    defb 'A','B'
    defw entry
    defs 12
defc mode=$c101
defc next_row=$c102
defc complete_row=$c103
defc upload_row=$c104
defc desc=$c200
defc VDPQ_BASE=$c300

entry:
    di
    ld sp,$dfef
    ld hl,registers
    ld b,registers_end-registers
    ld c,$99
    otir
    xor a
    ld (mode),a
    ld (next_row),a
    ld (complete_row),a
    ld (upload_row),a
    ld a,$a5
    ld ($c100),a
ready:
    ld a,(mode)
    or a
    jr z,ready
    call vdpq_init
    ld a,(mode)
    and 1
    ld hl,shift_left
    jr nz,load_shift
    ld hl,shift_right
load_shift:
    ld de,desc
    ld bc,15
    ldir
stripe_loop:
    call drain
    ld a,(next_row)
    ld (complete_row),a
    cp 192
    jr z,finish_edges
    ld (desc+2),a
    ld (desc+6),a
    ld hl,desc
    call submit
    ld a,(next_row)
    add a,32
    ld (next_row),a
    ld a,(mode)
    cp 3
    jr nc,write_edge
    ld a,(upload_row)
    ld hl,complete_row
    cp (hl)
    jr z,stripe_loop
write_edge:
    call edge_upload
    jr stripe_loop
finish_edges:
    ld a,(upload_row)
    cp 192
    call nz,edge_upload
    ld a,(mode)
    and 1
    ld hl,front_right
    jr nz,copy_front
    ld hl,front_left
copy_front:
    call submit
    call drain
    ld a,$5a
    ld ($c100),a
hold:
    jr hold

submit:
    call vdpq_enqueue
    or a
    jp nz,fail
    call vdpq_poll
    cp 2
    jp nz,fail
    ret
drain:
    call vdpq_poll
    or a
    jr nz,drain
    ret

; CPU edge data is in C400: 8 contiguous bytes per row. Set a VRAM port
; address for each row; at most one 32-row block is written per service.
edge_upload:
    ld a,(upload_row)
    ld l,a
    ld h,0
    add hl,hl
    add hl,hl
    add hl,hl
    ld de,$c400
    add hl,de
    push hl
    ld a,(upload_row)
    ld l,a
    ld h,0
    rept 7
    add hl,hl
    endr
    ld a,(mode)
    and 1
    jr z,address_ready
    ld a,l
    add a,120
    ld l,a
address_ready:
    ex de,hl
    pop hl
    ld b,32
edge_line:
    ld a,d
    and $40
    rlca
    rlca
    or 4
    out ($99),a
    ld a,$8e
    out ($99),a
    ld a,e
    out ($99),a
    ld a,d
    and $3f
    or $40
    out ($99),a
    push bc
    ld bc,$0898
    otir
    pop bc
    ld a,e
    add a,128
    ld e,a
    jr nc,edge_next
    inc d
edge_next:
    djnz edge_line
    xor a
    out ($99),a
    ld a,$8e
    out ($99),a
    ld a,(upload_row)
    add a,32
    ld (upload_row),a
    ret
fail:
    ld a,$ff
    ld ($c100),a
    jp hold

registers:
    defb 6,$80,$62,$81,$7f,$82,$ff,$83,3,$84,$3f,$85,8,$86,0,$87
    defb $2a,$88,0,$89,0,$8a,0,$8b,0,$8e,0,$8f,0,$92,0,$97
registers_end:
shift_left:  defw 32,512,0,512,224,32
             defb 0,0,$d0
shift_right: defw 222,512,254,512,224,32
             defb 0,4,$d0
front_right: defw 240,768,224,512,16,192
             defb 0,0,$d0
front_left:  defw 0,768,16,512,16,192
             defb 0,0,$d0
include "src/backend/msx2/vdp_command_queue.inc"
    defs $4000-($-start),$ff
