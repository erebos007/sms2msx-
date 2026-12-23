; SCREEN5 native opaque / transparent VRAM copy planner.
; Input HL -> 6 little-endian words SX,SY,DX,DY,W,H followed by flags.
; Flags: bit0 transparent source zero, bit1 force LMMM (reference).
; All coordinates clipped to 256x1024 address space; nonzero W,H.
; Returns CF=invalid, A=0; or CF=0, A=1..3, HL=BLIT_OUT.
; Private RAM BBASE..BBASE+BLIT_SIZE-1, all registers caller-save.
IFNDEF BBASE
defc BBASE=$c200
ENDIF
defc BSX=BBASE
defc BSY=BBASE+2
defc BDX=BBASE+4
defc BDY=BBASE+6
defc BW=BBASE+8
defc BH=BBASE+10
defc BFLAGS=BBASE+12
defc BCOUNT=BBASE+13
defc BDIR=BBASE+14
defc BPW=BBASE+15
defc BOP=BBASE+17
defc BLIT_OUT=BBASE+18
defc BLIT_SIZE=63 ; 18 scratch + 3*15 VDP registers R32..46
blit_plan:
    ld de,BBASE
    ld bc,13
    ldir
    xor a
    ld (BCOUNT),a
    ld (BDIR),a
    ld a,(BFLAGS)
    and $fc
    jp nz,blit_bad
    ld hl,(BW)
    ld a,h
    or l
    jp z,blit_bad
    ld hl,(BH)
    ld a,h
    or l
    jp z,blit_bad
    ; Check inclusive upper bounds on exclusive ends; reject wrap.
    ld hl,(BSX)
    ld de,(BW)
    ld bc,256
    call check_end
    jp c,blit_bad
    ld hl,(BDX)
    ld de,(BW)
    ld bc,256
    call check_end
    jp c,blit_bad
    ld hl,(BSY)
    ld de,(BH)
    ld bc,1024
    call check_end
    jp c,blit_bad
    ld hl,(BDY)
    ld de,(BH)
    ld bc,1024
    call check_end
    jp c,blit_bad
    ld iy,BLIT_OUT
    ; Determine overlap using abs(src-dst) < extent on both axes.
    ld hl,(BDX)
    ld de,(BSX)
    ld bc,(BW)
    call overlap_axis
    jr nc,no_overlap
    ld hl,(BDY)
    ld de,(BSY)
    ld bc,(BH)
    call overlap_axis
    jr nc,no_overlap
    ; Overlap: one command only. Direction follows destination displacement.
    ld hl,(BSX)
    ld de,(BDX)
    or a
    sbc hl,de
    jr nc,dir_y
    ld a,4
    ld (BDIR),a
dir_y:
    ld hl,(BSY)
    ld de,(BDY)
    or a
    sbc hl,de
    jr nc,whole_copy
    ld a,(BDIR)
    or 8
    ld (BDIR),a
whole_copy:
    ; Packed high-speed copy allowed only for even starts and width.
    ld a,(BFLAGS)
    or a
    jr nz,logical_whole
    ld a,(BSX)
    ld hl,BDX
    or (hl)
    ld hl,BW
    or (hl)
    and 1
    jr nz,logical_whole
    ld a,$d0
    jr emit_whole
no_overlap:
    ; Transparency or forced logical, or different source/dest parity.
    ld a,(BFLAGS)
    or a
    jr nz,logical_whole
    ld a,(BSX)
    ld hl,BDX
    xor (hl)
    and 1
    jr nz,logical_whole
    ; Same parity, disjoint source/dest: edge pixels + HMMM interior.
    ld a,(BSX)
    and 1
    jr z,copy_middle
    ld hl,1
    ld (BPW),hl
    ld a,$90
    call blit_emit
    call advance_piece
copy_middle:
    ld hl,(BW)
    res 0,l
    ld a,h
    or l
    jr z,copy_right
    ld (BPW),hl
    ld a,$d0
    call blit_emit
    call advance_piece
copy_right:
    ld hl,(BW)
    ld a,l
    or h
    jr z,blit_done
    ld (BPW),hl
    ld a,$90
    call blit_emit
    jr blit_done
logical_whole:
    ld a,(BFLAGS)
    and 1
    ld a,$90
    jr z,emit_whole
    or 8
emit_whole:
    ld hl,(BW)
    ld (BPW),hl
    call blit_emit
blit_done:
    ld a,(BCOUNT)
    ld hl,BLIT_OUT
    or a
    ret
blit_bad:
    xor a
    scf
    ret
; Carry if start+extent > bound or addition wraps.
check_end:
    add hl,de
    ret c
    ex de,hl
    ld h,b
    ld l,c
    or a
    sbc hl,de
    ret
; Carry if abs(HL-DE) < BC.
overlap_axis:
    or a
    sbc hl,de
    jr nc,overlap_abs
    ex de,hl
    ld hl,0
    or a
    sbc hl,de
overlap_abs:
    or a
    sbc hl,bc
    ret
advance_piece:
    ld de,(BPW)
    ld hl,(BSX)
    add hl,de
    ld (BSX),hl
    ld hl,(BDX)
    add hl,de
    ld (BDX),hl
    ld hl,(BW)
    or a
    sbc hl,de
    ld (BW),hl
    ret
; A=opcode, current starts and BPW. Direction chooses rightmost pixel
; or bottom row as start; HMMM ignores bit0 of X in SCREEN5.
blit_emit:
    ld (BOP),a
    ld hl,(BSX)
    call x_start
    call put_word
    ld hl,(BSY)
    call y_start
    call put_word
    ld hl,(BDX)
    call x_start
    call put_word
    ld hl,(BDY)
    call y_start
    call put_word
    ld hl,(BPW)
    call put_word
    ld hl,(BH)
    call put_word
    ld (iy+0),0 ; R44 not used
    ld a,(BDIR)
IFDEF BAD_DIR
    xor a
ENDIF
    ld (iy+1),a
    ld a,(BOP)
IFDEF BAD_TRANS
    and $f7
ENDIF
    ld (iy+2),a
    inc iy
    inc iy
    inc iy
    ld a,(BCOUNT)
    inc a
    ld (BCOUNT),a
    ret
x_start:
    ld a,(BDIR)
    and 4
    ret z
    ld de,(BPW)
    add hl,de
    dec hl
    ret
y_start:
    ld a,(BDIR)
    and 8
    ret z
    ld de,(BH)
    add hl,de
    dec hl
    ret
put_word:
    ld (iy+0),l
    ld (iy+1),h
    inc iy
    inc iy
    ret
