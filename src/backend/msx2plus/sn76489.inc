; Puce sonore de la Master System (SN76489) : retient ce que le jeu lui ecrit. ASM Z80, rien de propre a un jeu.
; L'envoi vers une puce du MSX est dans sn76489_ay.inc (PSG) et sn76489_scc.inc (cartouche SCC).
;
; Avant inclusion, definir SN_REG : 1 octet de RAM, et SN_OCT : 32 octets, adresse multiple de 32.
;
;   sn76489  A           octet que le jeu SMS ecrit sur le port $7F. Preserve tout
;
; Les jeux reecrivent a chaque image des valeurs qui ne changent pas, et une note en deux octets : sn76489 ne fait que
; retenir l'octet, le calcul n'a lieu qu'une fois, a l'envoi.

; SN_OCT : + registre (0 a 7), dernier octet avec numero ; + 8 + registre, octet de suite des notes ;
;          + 16 + registre, non nul si le registre a change
defc SN_NEUF = SN_OCT+16

sn76489:
        push hl
        push af
        ld   h,a
        rlca
        jr   nc,sn_d
        rlca
        rlca
        rlca
        and  7
        ld   (SN_REG),a
sn_c:   add  a,SN_OCT & 255
        ld   l,a
        ld   a,h
        ld   h,SN_OCT/256
        cp   (hl)
        jr   z,sn_vu
        ld   (hl),a
        res  3,l
        set  4,l
        ld   (hl),1
sn_vu:  pop  af
        pop  hl
        ret
sn_d:   ld   a,(SN_REG)
        bit  0,a
        jr   nz,sn_x
        cp   6
        jr   z,sn_x
        or   8
        jr   sn_c
sn_x:   rrca                    ; octet de suite d'un volume ou du bruit : il regle les memes bits
        rrca
        rrca
        rrca
        or   $80
        ld   l,a
        ld   a,h
        and  15
        or   l
        ld   h,a
        ld   a,(SN_REG)
        jr   sn_c
