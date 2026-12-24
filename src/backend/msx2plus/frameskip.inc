; Frameskip adaptatif : le jeu garde sa vitesse, seules des images sautent. ASM Z80, rien de propre a un jeu.
; S'utilise avec mode4_bg.inc.
;
; Avant inclusion, definir :
;   M4SKIP_DUE   octet que l'interruption de VBlank augmente de 1 et que la boucle du jeu diminue de 1 par pas
;   M4SKIP_RAM   1 octet de RAM, mis a 0 au depart
;   M4SKIP_MAX   images sautees de suite, au plus (3 par defaut)
;   M4SKIP_LATE  retard, en pas, a partir duquel une image saute (2 par defaut : un pas de retard se rattrape seul)
;
;   m4skip_ask   rend Z s'il faut construire l'image de ce pas, NZ s'il faut la sauter. Une fois les colonnes, le HUD
;                et les tuiles animees du pas donnes. Interruptions permises. Detruit AF, BC, DE et HL
;
; Une image prete n'est jamais remplacee : elle serait perdue.

IFNDEF M4SKIP_MAX
defc M4SKIP_MAX  = 3
ENDIF
IFNDEF M4SKIP_LATE
defc M4SKIP_LATE = 2
ENDIF

m4skip_ask:
        ld   a,(m4bg_dirty)
        or   a
        jr   z,m4skip_2
        call m4bg_flush         ; l'image precedente attend son decor : le finir
m4skip_1:
IFDEF M4PAG_RAM
        call m4bg_idle          ; en attendant, avancer les pages
ENDIF
        ld   a,(m4bg_dirty)
        or   a
        jr   z,m4skip_2
        ld   a,(M4SKIP_DUE)     ; en avance : attendre qu'elle soit montree plutot que perdre celle-ci
        or   a
        jr   z,m4skip_1
        ret
m4skip_2:
        ld   hl,M4SKIP_RAM
        ld   a,(M4SKIP_DUE)
        cp   M4SKIP_LATE
        jr   c,m4skip_3
        inc  (hl)
        ld   a,(hl)
        cp   M4SKIP_MAX+1
        jr   nc,m4skip_3
        or   a
        ret
m4skip_3:
        xor  a
        ld   (hl),a
        ret
