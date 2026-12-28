; Mettre a zero un gros bloc de RAM, par la pile : 14 Ko en 28 ms au lieu de 92 avec LDIR (openMSX, 3,58 MHz). ASM Z80
; (z88dk-z80asm), sans appel BIOS, sans rien de propre a un jeu.
;
; Avant inclusion, definir :
;   VIDE_SP      2 octets de RAM, hors du bloc a effacer
; Facultatif : VIDE_COUPE = octet <> 0 quand une interruption de ligne doit tomber juste (m4ec_coupe, ecrans a deux palettes).
;
;   vide_rapide  HL = fin du bloc (premier octet garde), B = nombre de fois 128 octets, 1 a 255.
;                Interruptions coupees 4 lignes de suite au plus, et rendues dans l'etat ou elles etaient.
;                Si VIDE_COUPE est leve, passe a vide_lent
;   vide_lent    meme entree, par LDIR : n'arrete jamais les interruptions. A prendre si une autre coupure est en cours
; Detruisent AF, BC, DE, HL. La pile du jeu ne doit pas etre dans le bloc.

vide_rapide:
IFDEF VIDE_COUPE
        ld   a,(VIDE_COUPE)
        or   a
        jr   nz,vide_lent
ENDIF
        ld   a,i                ; relu si P/V = 0 : une interruption prise pendant LD A,I le met a 0 a tort (Z80 NMOS)
        jp   pe,ldai_1
        ld   a,i
ldai_1:
        ld   c,0
        jp   po,vr_1
        inc  c
vr_1:   ld   de,0
vr_2:   di
        ld   (VIDE_SP),sp
        ld   sp,hl
        REPT 64
        push de
        ENDR
        ld   sp,(VIDE_SP)
        bit  0,c
        jr   z,vr_3
        ei
vr_3:   ld   a,l
        sub  128
        ld   l,a
        jr   nc,vr_4
        dec  h
vr_4:   djnz vr_2
        ret

vide_lent:
        ld   c,0                        ; BC = octets, HL = debut
        srl  b
        rr   c
        or   a
        sbc  hl,bc
        ld   d,h
        ld   e,l
        inc  de
        dec  bc
        ld   (hl),0
        ldir
        ret
