; Travail inutile a eviter : ce que le jeu prepare pour une image qui sera sautee. ASM Z80, rien de propre a un jeu.
; Complete frameskip.inc. A inclure avant de s'en servir ; M4SKIP_LATE, M4SKIP_MAX, M4SKIP_DUE et M4SKIP_RAM definis avant.
;
;   m4skip_sur OUI       macro, avant la fin du pas : va a OUI si l'image de ce pas peut etre montree ; continue si
;                        m4skip_ask la sautera surement. Detruit AF
;
; Le pas en cours n'est pas encore retire de M4SKIP_DUE : il en faut donc M4SKIP_LATE + 1. Avec un de moins, on jette des
; images qui auraient ete montrees (mesure sur Penguin Land : de 24 a 14 par seconde).
; Si le jeu peut passer un pas sans refaire son travail, noter qu'il est perime et le refaire avant l'image suivante :
; msx_objets et mob_vieux dans games/PenguinLand/moteur/msx/penguin.asm.
MACRO m4skip_sur OUI
        ld   a,(M4SKIP_DUE)
        cp   M4SKIP_LATE+1
        jr   c,OUI
        ld   a,(M4SKIP_RAM)
        cp   M4SKIP_MAX
        jr   nc,OUI
ENDM
