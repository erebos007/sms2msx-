; Independent native V9938 pattern upload benchmark.
; 16 destinations x 32 bytes, 8 independent immutable/mutable sources.
; Interface: A = resource ID 0..7, B = destination slot 0..15.
; Serialized calls: interrupts excluded / no external writers except via invalidation.
defc GEN = $c000
defc IDS = $c010
defc TAGS = $c020
defc DATA = $c100
defc ZERO = $c200
defc EXTERNAL = $c220

org $4000
defb "AB"
defw start,0,0,0
defs 6,0

start:
    ld a,5
    call $005f
    di
    ld sp,$f000
    xor a
    ld hl,GEN
    ld de,GEN+1
    ld bc,$023f
    ld (hl),a
    ldir
    ld hl,initial_data
    ld de,DATA
    ld bc,256
    ldir
    ld hl,EXTERNAL
    ld de,EXTERNAL+1
    ld bc,31
    ld (hl),$ff
    ldir
    call invalidate_all
    ; One 16K VRAM bank, fixed for the duration of this independent test.
    ld a,1
    out ($99),a
    ld a,$8e
    out ($99),a
    ld b,0
clear_loop:
    push bc
    ld hl,ZERO
    call write_slot
    pop bc
    inc b
    ld a,b
    cp 16
    jr nz,clear_loop
    ld ix,commands
next:
    ld d,(ix+0)
    ld b,(ix+1)
    ld a,(ix+2)
    inc ix
    inc ix
    inc ix
before_op:
    ld c,a
    ld a,d
    cp 255
    jp z,done
    or a
    jr z,render
    dec a
    jr z,mutate
    dec a
    jr z,external
    call invalidate_all
    jr after_op
render:
    ld a,c
IFDEF CACHE_ENABLED
    call cache_bind
ELSE
    call upload
ENDIF
    jr after_op
mutate:
    ld a,c
    call mutate_source
    jr after_op
external:
    push bc
    ld hl,EXTERNAL
    call write_slot
    pop bc
IFNDEF BROKEN_EXTERNAL
    call invalidate_slot
ENDIF
after_op:
    nop
    jr next
done:
    jr done

; All cached identities are invalid after mode/layout/reset changes.
; Generation wrap also uses this routine before allowing a new tag.
invalidate_all:
    ld hl,IDS
    ld de,IDS+1
IFDEF CACHE_V2
    ld bc,31
ELSE
    ld bc,15
ENDIF
    ld (hl),$ff
    ldir
    ret

invalidate_slot:
    ld a,b
IFDEF CACHE_V2
    add a,a
ENDIF
    add a,$10
    ld l,a
    ld h,$c0
    ld (hl),$ff
    ret

; Mutation is atomic relative to bind. Generation wrap invalidates ALL slots.
mutate_source:
    push af
    call source_address
    inc (hl)
    jr nz,mutate_generation
    inc hl
    inc (hl)
mutate_generation:
    pop af
    ld l,a
    ld h,$c0
    inc (hl)
    ret nz
IFDEF BROKEN_WRAP
    ret
ELSE
    jp invalidate_all
ENDIF

cache_bind:
IFDEF CACHE_V2
    ld d,a
    ld l,a
    ld h,$c0
    ld e,(hl)
    ld a,b
    add a,a
    add a,$10
    ld l,a
    ld a,(hl)
    cp d
    jr nz,cache_miss_v2
    inc l
    ld a,(hl)
    cp e
    ret z
cache_miss_v2:
    res 0,l
    ld a,d
    push hl
    push de
    call upload
    pop de
    pop hl
    ld (hl),d
    inc l
    ld (hl),e
    ret
ELSE
    ld c,a
    ld l,a
    ld h,$c0
    ld e,(hl)
    ld a,b
    add a,$10
    ld l,a
    ld a,(hl)
    cp c
    jr nz,cache_miss
    ld a,b
    add a,$20
    ld l,a
    ld a,(hl)
    cp e
    ret z
cache_miss:
    ld a,c
    push bc
    push de
    call upload
    pop de
    pop bc
    ; Publish tag only after synchronous upload completed.
    ld h,$c0
    ld a,b
    add a,$10
    ld l,a
    ld (hl),c
    ld a,b
    add a,$20
    ld l,a
    ld (hl),e
    ret
ENDIF

source_address:
IFDEF FAST_ADDRESS
    rrca
    rrca
    rrca
    ld l,a
    ld h,$c1
    ret
ELSE
    ld l,a
    ld h,0
    add hl,hl
    add hl,hl
    add hl,hl
    add hl,hl
    add hl,hl
    ld h,$c1
    ret
ENDIF
upload:
    call source_address
write_slot:
    ; HL data source, B destination; 32 bytes in fixed 16K VRAM bank.
IFDEF FAST_ADDRESS
    ld a,b
    rrca
    rrca
    rrca
    ld c,a
    and $e0
    out ($99),a
    ld a,c
    and 1
    or $40
    out ($99),a
ELSE
    push hl
    ld l,b
    ld h,0
    add hl,hl
    add hl,hl
    add hl,hl
    add hl,hl
    add hl,hl
    ld a,l
    out ($99),a
    ld a,h
    or $40
    out ($99),a
    pop hl
ENDIF
    ld bc,$2098
    otir
    ret

include "fixture.inc"
defs $8000-$,0
