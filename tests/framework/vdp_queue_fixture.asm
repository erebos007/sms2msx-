; Independent CPU/VDP concurrency fixture, no game assets.
org $4000
start:
    defb 'A','B'
    defw entry
    defs 12
entry:
    di
    ld sp,$dfef
    ld hl,registers
    ld b,registers_end-registers
    ld c,$99
    otir
    xor a
    ld ($c101),a
    ld ($c102),a
    ld ($c103),a
    ld ($c104),a
    ld ($c105),a
    ld ($c106),a
    ld ($c107),a
    ld a,$a5
    ld ($c100),a
ready:
    ld a,($c101)
    or a
    jr z,ready
    call vdpq_init
measure_start:
    ld a,1
    ld ($c102),a
    ld hl,bad_cmd
    call vdpq_enqueue
    cp 2
    jp nz,fail
    ld hl,cmd0
    call enqueue_ok
    ld hl,cmd1
    call enqueue_ok
    ld hl,cmd2
    call enqueue_ok
    ld hl,cmd3
    call enqueue_ok
    ld hl,cmd4
    call vdpq_enqueue
    cp 1
    jp nz,fail
    call vdpq_poll
    cp 2
    jp nz,fail
    ld hl,cmd4
    call enqueue_ok
    ld a,($c101)
    cp 2
    jr nz,cooperative
blocking:
    call vdpq_poll
    or a
    jr nz,blocking
block_work:
    call chunk
    ld a,($c103)
    cp 160
    jr nz,block_work
    jr finish
cooperative:
    call vdpq_poll
    ld d,a
    ld a,($c103)
    cp 160
    jr z,no_work
    ld a,d
    cp 1
    jr nz,not_busy
    ld hl,$c104
    inc (hl)
not_busy:
    call chunk
    jr cooperative
no_work:
    ld a,d
    or a
    jr nz,cooperative
finish:
    ld a,$5a
    ld ($c102),a
hold:
    jr hold
fail:
    ld a,$ff
    ld ($c102),a
    jr hold
enqueue_ok:
    call vdpq_enqueue
    or a
    jp nz,fail
    ret
; 160 x 64 increments, identical logical workload, 10240 = 2800h.
chunk:
    ld hl,($c106)
    ld b,64
inner:
    inc hl
    djnz inner
    ld ($c106),hl
    ld hl,$c103
    inc (hl)
    ret
registers:
    defb 6,$80,$62,$81,$5f,$82,$ff,$83,3,$84,$3f,$85,8,$86,0,$87
    defb $2a,$88,0,$89,0,$8a,0,$8b,0,$8e,0,$8f,0,$92,0,$97
registers_end:
; All Y are absolute V9938 coordinates. Ordered dependent copies.
cmd0: defw 0,512,0,768,256,96
      defb 0,0,$d0
cmd1: defw 0,768,0,864,256,96
      defb 0,0,$d0
cmd2: defw 0,0,0,960,256,16
      defb $aa,0,$c0
cmd3: defw 0,0,3,704,248,16
      defb 3,0,$80
cmd4: defw 0,704,0,976,256,16
      defb 0,0,$98
bad_cmd: defw 0,0,0,0,8,8
         defb 0,0,$b0
defc VDPQ_BASE=$c200
include "src/backend/msx2/vdp_command_queue.inc"
    defs $4000-($-start),$ff
