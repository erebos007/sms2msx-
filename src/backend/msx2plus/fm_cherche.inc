; Cherche la puce FM YM2413 : MSX-MUSIC interne, sinon FM-PAC. ASM Z80, rien de propre a un jeu.
; C'est la puce de l'unite FM de la Master System : memes registres, ports $7C (registre) et $7D (donnee) au lieu de $F0 et $F1.
;
;   fm_cherche   remplit FM_LA (1 octet de RAM) : 1 = puce trouvee et ouverte, 0 = aucune. BIOS en page 0. Detruit tout
;
; L'interne d'abord : ouvrir en plus une FM-PAC ferait jouer les deux puces.

fm_cherche:
        ld   a,$18              ; $4018 : « APRLOPLL », interne ; puis $401C : « OPLL » seul, cartouche
fc_0:   ld   (FM_LA),a
        ld   c,0                ; slot primaire
fc_1:   ld   b,0
        ld   hl,$FCC1
        add  hl,bc
        ld   a,(hl)
        and  $80
        or   c
fc_2:   push bc
        ld   b,a                ; slot essaye
        ld   a,(FM_LA)
        ld   l,a
        ld   h,$40
fc_3:   push bc
        ld   a,b
        call $000C              ; RDSLT, garde HL
        ld   c,a
        ld   a,l
        sub  $18
        ld   e,a
        ld   d,0
        push hl
        ld   hl,fc_nom
        add  hl,de
        ld   a,(hl)
        pop  hl
        cp   c
        pop  bc
        jr   nz,fc_4
        inc  l
        bit  5,l
        jr   z,fc_3
        ld   a,(FM_LA)          ; trouvee
        cp   $18
        ld   a,1
        ld   (FM_LA),a
        ld   a,b
        pop  bc
        ret  z
        ld   hl,$7FF6           ; FM-PAC : ouvrir ses ports
        push af
        call $000C
        or   1
        ld   e,a
        pop  af
        jp   $0014              ; WRSLT
fc_4:   ld   a,b
        pop  bc
        bit  7,a
        jr   z,fc_5
        add  a,4                ; sous-slot suivant
        bit  4,a
        jr   z,fc_2
fc_5:   inc  c
        bit  2,c
        jr   z,fc_1
        ld   a,(FM_LA)
        add  a,4
        cp   $20
        jr   nz,fc_0
        xor  a
        ld   (FM_LA),a
        ret
fc_nom: defm "APRLOPLL"
