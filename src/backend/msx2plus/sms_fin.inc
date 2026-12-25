; Retour au menu de la cartouche : rend le VDP, coupe la SCC, remet le BIOS et repart de zero.
; A definir : vdp_defaut (sms_vdp_defaut.inc), sn_scc_muet (sn76489_scc.inc), B_MOTEUR.
; Si FM_LA est defini (fm_cherche.inc) : fm_muet (fm_muet.inc), dans la meme banque.

; Echap, ou partie sans donnees : retour au menu
msx_fin:
        di
        ld   a,B_MOTEUR
        call page1
        call vdp_defaut
        call sn_scc_muet
IFDEF FM_LA
        call fm_muet
ENDIF
        xor  a                  ; la cartouche telle qu'a l'allumage, puis le BIOS en page 0
        call page1
        ld   a,1
        call m4_bank
        in   a,($A8)
        and  $FC
        out  ($A8),a
        jp   0
