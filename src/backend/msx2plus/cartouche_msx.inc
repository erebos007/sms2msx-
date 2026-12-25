; Debut d'une cartouche MSX : en-tete, slot de la cartouche, page 2, recherche de la SCC. A mettre en tete de la banque 0,
; org $4000. Suit directement le code du jeu, interruptions coupees. Ecrit $FFE1 = slot de la cartouche.
; A definir : scc_cherche (scc_cherche.inc).

        defb "AB"
        defw boot
        defs 12
boot:
        di
        call $0138              ; RSLREG
        rrca
        rrca
        and  3
        ld   c,a
        ld   b,0
        ld   hl,$FCC1
        add  hl,bc
        or   (hl)
        ld   c,a
        inc  hl
        inc  hl
        inc  hl
        inc  hl
        ld   a,(hl)
        and  $0C
        or   c
        ld   ($FFE1),a          ; slot de la cartouche
        ld   h,$80
        call $0024              ; ENASLT : page 2
        ld   a,($FFE1)
        call scc_cherche
