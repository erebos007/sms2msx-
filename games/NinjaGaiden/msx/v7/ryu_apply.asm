; Couleurs fixes de Ryu par stage (v7). Banque 51 (ASCII8), visible en $A000-$BFFF, apres le moteur (fin en $A75D).
; Appelee par un saut a la place du dernier saut de pal_changed (etage 2) : le moteur est actif, interruptions inhibees.
; Pour chaque ligne de ryu_tab (4 octets de garde = CRAM[0..3] du decor, 4 cases de la palette MSX), si la garde correspond,
; chaque couleur de sprite de Ryu (ryu_col) trouvee dans CRAM[17..31] est redirigee vers sa case (LUTS) et la case recoit la couleur fixe.
; Tables calculees par minimisation de sum(usage de la case x distance de couleur), voir docs/BACKLOG_FIN_DE_PORTAGE.md.
CRAM       equ $F020
LUTS       equ $F050
PALBUF     equ $F060
    org $A760
ryu_apply:
    ld ix,ryu_tab
ra_st:
    ld a,(ix+0)
    cp $FF
    jp z,$E2AE
    ld hl,CRAM
    cp (hl)
    jr nz,ra_next
    inc hl
    ld a,(ix+1)
    cp (hl)
    jr nz,ra_next
    inc hl
    ld a,(ix+2)
    cp (hl)
    jr nz,ra_next
    inc hl
    ld a,(ix+3)
    cp (hl)
    jr z,ra_found
ra_next:
    ld de,$0008
    add ix,de
    jr ra_st
ra_found:
    ld iy,ryu_col
    ld b,$04
ra_c:
    ld e,(ix+4)
    ld a,(iy+0)
    ld hl,CRAM+17
    ld c,$01
    ld d,$0F
ra_s:
    cp (hl)
    jr z,ra_hit
    inc hl
    inc c
    dec d
    jr nz,ra_s
    jr ra_nx
ra_hit:
    push bc
    ld b,$00
    ld hl,LUTS
    add hl,bc
    ld (hl),e
    ld a,e
    add a,a
    ld l,a
    ld h,$00
    ld bc,PALBUF
    add hl,bc
    ld a,(iy+1)
    ld (hl),a
    inc hl
    ld a,(iy+2)
    ld (hl),a
    pop bc
ra_nx:
    inc ix
    ld de,$0003
    add iy,de
    djnz ra_c
    jp $E2AE
ryu_col:
    db $2B,$72,$05
    db $16,$52,$02
    db $3A,$57,$05
    db $35,$27,$02
ryu_tab:
    db $00,$2A,$15,$00,7,12,14,10
    db $39,$00,$3F,$2A,14,13,5,6
    db $00,$00,$1A,$0F,8,3,15,2
    db $10,$20,$34,$39,14,9,10,11
    db $10,$20,$35,$39,10,11,9,7
    db $00,$34,$02,$07,4,11,10,5
    db $00,$00,$3F,$03,5,12,8,15
    db $00,$00,$3F,$2A,13,12,6,7
    db $FF
