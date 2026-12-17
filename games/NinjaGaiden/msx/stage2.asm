; Étage 2 : exécuté en RAM page 3 ($E000). Contient aussi le thunk de banque.
    include "../src/ram.inc"
    org $E000
    jp stage2_main
    include "shadow.asm"
    align 256
; msx_bank_a : A = banque SMS 0-15 -> fenêtre $8000-$BFFF (deux banques Konami de 8 Kio)
; Banque Konami = 1 + 2*A et 2 + 2*A (la banque 0 du fichier est le boot MSX).
; Préserve tous les registres et les drapeaux.
msx_bank_a:
    push af
    push bc
    ld (msx_bank_cur),a
    ld ($DFFF),a            ; miroir RAM SMS de $FFFF (relu par le jeu)
    add a,a
    inc a
    ld ($7000),a            ; ASCII8 : $8000-$9FFF
    inc a
    ld ($7800),a            ; ASCII8 : $A000-$BFFF
    pop bc
    pop af
    ret
msx_bank_cur: db 0

stage2_main:
    di
    ld sp,$FFE0
    in a,($A8)              ; page 3 courante = RAM (on s'y execute)
    rlca
    rlca
    and 3
    ld c,a                  ; C = slot primaire RAM
    ld b,0
    ld hl,$FCC1
    ld e,a
    ld d,0
    add hl,de
    bit 7,(hl)
    jr z,stage2_main__nex
    ld a,($FFFF)
    cpl
    rlca
    rlca
    and 3
    add a,a
    add a,a
    or $80
    ld b,a                  ; B = F000SSPP-like (sous-slot RAM)
stage2_main__nex:
    ld a,($FFE1)            ; slot cartouche mémorisé par le boot
    and 3
    ld d,a                  ; D = slot primaire cartouche
    ; A8 = RAM p3 | cart p2 | cart p1 | RAM p0
    ld a,c
    rrca
    rrca                    ; RAM << 6
    ld e,a
    ld a,d
    add a,a
    add a,a
    add a,a
    add a,a
    or e
    ld e,a
    ld a,d
    add a,a
    add a,a
    or e
    or c
    ld e,a                  ; E = valeur A8 (ASCII8 : cartouche en pages 1 et 2)
    bit 7,b
    jr z,stage2_main__noexp
    ld a,b
    rrca
    rrca
    and 3
    ld h,a
    add a,a
    add a,a
    or h
    ld h,a
    add a,a
    add a,a
    add a,a
    add a,a
    or h
    ld ($FFFF),a            ; sous-slot RAM identique sur les 4 pages
stage2_main__noexp:
    ld a,e
    out ($A8),a
    ; segments mapper : pages 0..2 distinctes de celui de la page 3
    in a,($FF)
    and 3                   ; les bits hauts lisent 1 (mapper 64 Kio)
    ld b,a                  ; B = segment page 3
    ld c,$FC
    ld e,0
stage2_main__seg:
    ld a,e
    cp b
    jr c,stage2_main__ok
    inc a
stage2_main__ok:
    out (c),a
    inc c
    inc e
    ld a,e
    cp 3
    jr nz,stage2_main__seg
    ; copie des banques SMS 0-1 (code fixe, 4 banques Konami) -> $0000-$7FFF
    ld hl,$8000
    ld de,0
    ld a,1
stage2_main__l:
    ld ($7000),a            ; ASCII8 : $8000-$9FFF
    push af
    ld bc,$2000
    ldir
    ld hl,$8000
    pop af
    inc a
    cp 3
    jr nz,stage2_main__l
    ld a,3
    ld ($6000),a            ; ASCII8 : $4000-$5FFF
    inc a
    ld ($6800),a            ; ASCII8 : $6000-$7FFF
    ; RAM SMS $C000-$DFFF a zero
    ld hl,$C000
    ld de,$C001
    ld bc,$1FFF
    ld (hl),0
    ldir
    ld a,2
    call msx_bank_a
    call vdp_init
    call vram_clear
    call shim_init
    di
    im 1
    jp $0071
vdp_init:
    ld hl,vdp_regs
    ld b,16
    ld c,0
vdp_init__v:
    ld a,(hl)
    inc hl
    out ($99),a
    ld a,c
    or $80
    out ($99),a
    inc c
    djnz vdp_init__v
    ret
vdp_regs:
    db $06,$60,$1F,$FF,$03,$FF,$0F,$00   ; R0..R7
    db $0A,$82,$00,$00,$00,$00,$00,$00   ; R8..R15

    include "shim.asm"
