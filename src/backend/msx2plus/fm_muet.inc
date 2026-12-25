; Puce FM YM2413 : fait taire ses neuf voix et la batterie. ASM Z80, rien de propre a un jeu. Voir fm_cherche.inc.
;   fm_muet      sans effet s'il n'y a pas de puce. Detruit AF et BC
fm_muet:
        ld   c,$0E              ; $0E et $0F : batterie et essai
        call fm_zero
        inc  c
        call fm_zero
        ld   c,$20              ; $20 a $28 : touches relachees
fm_mu1: call fm_zero
        inc  c
        ld   a,c
        cp   $29
        jr   nz,fm_mu1
        ret
fm_zero:
        ld   a,c
        out  ($7C),a
        xor  a                  ; 12 cycles au moins apres le registre, 84 apres la donnee
        nop
        nop
        out  ($7D),a
        ld   b,6
fm_z1:  djnz fm_z1
        ret
