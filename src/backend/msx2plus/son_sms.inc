; Son d'un jeu SMS sur MSX : reunit la detection, l'envoi et le silence. ASM Z80, rien de propre a un jeu.
; Le pilote de son du jeu tourne tel quel, une fois par image (sms_irq.inc) ; ici, seule la sortie change :
;   puce FM (MSX-MUSIC, FM-PAC) si le jeu sait la jouer, sinon SCC, sinon PSG.
;
; Dans la banque du moteur, definir avant inclusion :
;   SN_REG, SN_OCT, SN_SCC, SN_BANQUE   voir sn76489*.inc
;   FM_LA        facultatif : le jeu a une version FM, redirigee par fm_directe (acces_vdp.py) ; octet rempli par
;                fm_cherche.inc, a mettre a la place de la detection du jeu
;   CPU_RAPIDE   facultatif : voir cpu_rapide.inc
;
;   son_debut    une fois, interruptions coupees
;   son_envoi    apres chaque tour de musique (appelee par sms_irq.inc)
;   son_coupe    ecran eteint pour un chargement : silence, et plus de musique, comme sur SMS ou l'interruption s'arrete.
;                Sinon la derniere note dure tout le chargement. Interruptions coupees
;   son_reprend  a l'allumage. Detruisent AF, BC, DE et HL

son_debut:
IFDEF CPU_RAPIDE
        call cpu_cherche
ENDIF
IFDEF FM_LA
        call fm_muet
ENDIF
        call sn_init
        ld   a,(SN_SCC)
        inc  a
        ret  z
        jp   sn_scc_init

son_envoi:
IFDEF FM_LA
        ld   a,(FM_LA)          ; en FM, le jeu demande a la console de couper le PSG
        or   a
        ret  nz
ENDIF
        ld   a,(SN_SCC)
        inc  a
        jp   z,sn_tour
        jp   sn_scc_tour

son_coupe:
        ld   a,$9F              ; volume 15 = muet, pour les quatre voix
son_c1: call sn76489
        add  a,$20
        jr   nc,son_c1
        call son_envoi
IFDEF FM_LA
        ld   a,(FM_LA)
        or   a
        call nz,fm_muet
ENDIF
        ld   a,1                ; un tour semble en cours : l'interruption n'en lance pas d'autre
        ld   (son_du),a
        ret

son_reprend:
        xor  a
        ld   (son_du),a
        ret

IFDEF CPU_RAPIDE
        include "cpu_rapide.inc"
ENDIF
IFDEF FM_LA
        include "fm_muet.inc"
ENDIF
        include "sn76489_ay.inc"
        include "sn76489_scc.inc"
