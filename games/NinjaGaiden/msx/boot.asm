; Banque 0 du fichier (Konami) : en-tête cartouche et boot, visible en $4000-$5FFF.
    org $4000
    db "AB"
    dw boot
    dw 0,0,0,0,0,0
boot:
    di
    call $0138              ; RSLREG
    rrca
    rrca
    and 3
    ld c,a
    ld b,0
    ld hl,$FCC1
    add hl,bc
    or (hl)
    ld c,a
    inc hl
    inc hl
    inc hl
    inc hl
    ld a,(hl)
    and $0C
    or c
    ld ($FFE1),a            ; slot de la cartouche (F000SSPP)
    ld h,$80
    call $0024              ; ENASLT : page 2 = cartouche
    di                      ; ENASLT peut réactiver les IRQ
    ld hl,stage2_a
    ld de,$E000
    ld bc,stage2_a_end-stage2_a
    ldir
    ld hl,stage2_b
    ld de,$FF10
    ld bc,stage2_b_end-stage2_b
    ldir
    jp $E000
stage2_a:
    incbin "stage2_a.bin"
stage2_a_end:
stage2_b:
    incbin "stage2_b.bin"
stage2_b_end:
