; Cherche une cartouche SCC (ou SCC+ dans son mode SCC) dans tous les slots. ASM Z80, rien de propre a un jeu.
;
;   scc_cherche  A = slot de notre cartouche, au format du BIOS. Remplit SN_SCC : slot primaire * 16, $FF si aucune.
;                BIOS en page 0 ; code et pile hors de la page 2. Interruptions coupees au retour. Detruit tout
;
; Notre cartouche est essayee d'abord : la SCC integree d'une cartouche au mapper Konami SCC. Ses autres sous-slots ne le
; sont pas : il faudrait en changer a chaque ecriture. Au retour, la banque en $9000 est a remettre par l'appelant.
; Si la SCC est dans un sous-slot, celui-ci reste choisi pour la page 2 de son slot : ne plus y toucher ensuite.

scc_cherche:
        push af
        ld   e,a
        ld   a,$FF
        ld   (SN_SCC),a
        ld   a,e
        and  3
        ld   c,a
        push de
        push bc
        ld   a,e
        ld   h,$80
        call $0024              ; ENASLT
        call cs_essai
        pop  bc
        pop  de
        jr   z,cs_vu
        ld   c,0                ; slot primaire
cs_1:   ld   a,e
        xor  c
        and  3
        jr   z,cs_3
        ld   b,0
        ld   hl,$FCC1
        add  hl,bc
        ld   a,(hl)
        and  $80
        or   c
cs_2:   push de
        push bc
        push af
        ld   h,$80
        call $0024              ; ENASLT
        call cs_essai
        pop  bc
        ld   a,b
        pop  bc
        pop  de
        jr   z,cs_vu
        bit  7,a
        jr   z,cs_3
        add  a,4                ; sous-slot suivant
        bit  4,a
        jr   z,cs_2
cs_3:   inc  c
        bit  2,c
        jr   z,cs_1
        jr   cs_4
cs_vu:  ld   a,c
        rlca
        rlca
        rlca
        rlca
        ld   (SN_SCC),a
cs_4:   pop  af
        ld   h,$80
        jp   $0024

; Z si la page 2 est une SCC : $9800 s'ecrit avec $3F en $9000, et plus avec 0. Une RAM est rendue intacte.
cs_essai:
        ld   hl,$9000
        ld   d,(hl)
        ld   (hl),$3F
        ld   h,$98
        call cs_ecrit
        jr   nz,cs_e1
        xor  a
        ld   ($9000),a
        call cs_ecrit
        jr   z,cs_e1
        xor  a
        ret
cs_e1:  ld   a,d
        ld   ($9000),a
        or   1
        ret
cs_ecrit:
        ld   a,(hl)
        ld   e,a
        cpl
        ld   (hl),a
        cp   (hl)
        ld   (hl),e
        ret
