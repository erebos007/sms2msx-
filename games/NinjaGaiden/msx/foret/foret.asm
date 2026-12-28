; Ninja Gaiden, foret (1-1), jouable sur MSX2+. Le code SMS tourne tel quel ; l'affichage est src/backend/msx2plus.
; Aucune VRAM SMS emulee : seules la table de noms (NOMS) et la palette (CRAM) ont une copie en RAM.
;
; Cartouche Konami SCC, 512 Ko, vue par banques de 16 Ko : banque 0 = demarrage et menu, 1 a 16 = banques SMS 0 a 15, 17 = moteur (vu en $4000),
; 18 et suivantes = poses et tuiles communes a toutes les parties. Les fiches des parties sont dans les trous (foret.py).
; Banque SMS 0 : copiee en RAM, page 0. Banque SMS 1 : page 1, sauf pendant le moteur.
; RAM $C000-$DFFF : celle du jeu. $E000-$FFDF : ce fichier et le moteur. Pendant le moteur, la page 0 montre un autre
; segment de RAM, SEG_DECOR : les donnees de la partie en cours.

        include "banques.inc"           ; ecrit par foret.py : adresses de la banque de tables
        include "jeu.inc"               ; adresses du code SMS : Init, GameMode_Loop

defc B_SMS1   = 2
defc B_MOTEUR = 17
defc B_SCENES = 31              ; ecrans fixes : scenes.asm
defc B_POSES  = 18              ; commun.py : fiches, motifs, couleurs

; ---- jeu
defc DECOR_X   = $C6C0
defc COL_ADR   = $C6CA
defc COL_PRETE = $C6CC
defc COL_NOMS  = $C600
defc PHASE     = $C6D9
defc PALETTE   = $C3E0
defc ANIM_PRET = $C800
defc ANIM_ETAPE = $C806
defc TUILES_NINJA = $C918
defc NINJA     = $CA20
defc NINJA_POSE = $CA29
defc STAGE     = $DFD0
defc ACTE      = $DFD1
defc PARITE    = $DFF9
defc PAUSE     = $DFFA
defc BANQUE2   = $DFFF

; ---- liaison
defc BRUT     = $EF00           ; objets du dernier passage : pose (16 bits), x, y ; 40 au plus
defc V_LATCH  = $EFA0
defc V_LO     = $EFA1
defc V_CODE   = $EFA2
defc V_ADR    = $EFA3
defc V_R1     = $EFA5
defc HUD_DE   = $EFA6           ; cases du HUD ecrites : de ... a
defc HUD_A    = $EFA7
defc PAL_NEUVE = $EFA8
defc P1       = $EFA9           ; banques physiques en page 1 et 2
defc P2       = $EFAA
defc DUS      = $EFAB           ; pas de jeu dus
defc SAUTS    = $EFAC
defc OBJ_N    = $EFAD
defc OBJ_NEUF = $EFAE
defc MANQUE   = $EFAF           ; poses inconnues, 8 bits
defc SPS      = $EFB0
defc PAS      = $EFB2           ; pas de jeu termines
defc PRET     = $EFB4
defc VU       = $EFB6           ; pas de jeu affiche
defc TOUCHE_P = $EFB8
defc SN_REG   = $EFB9
defc SN_OCT   = $EFE0           ; 32 octets
defc R9_VU    = $EFC7           ; et celle de la derniere image
defc V_R9     = $EFC6           ; ligne du decor en haut de l'image
defc CASLT    = $EFC8
defc ECRAN_NEUF = $EFC9        ; pose par sub_14E2 (foret.py) : tout le decor vient de changer
defc SEG_JEU  = $EFCA           ; segments de RAM vus en page 0 : code du jeu, donnees du decor ; celui en place
defc SEG_DECOR = $EFCB
defc SEG      = $EFCC
defc M4BG_KEPT = $EFCD           ; 1 = la partie en cours est rallumee : tuiles deja converties
defc A_ANIM   = $EFCE           ; etapes d'animation de la partie en cours
defc A_ACTE   = $EFCF           ; acte dont le decor est charge
defc CHARGEE  = $EFD0           ; stage * 4 + acte + 1 deplie dans SEG_DECOR ; 0 = aucun
defc FICHE    = $EFD1           ; banque et adresse de ses objets fixes
defc NOMS_NEUF = $EFD4         ; <> 0 : NOMS a change depuis la derniere lecture de bo_cases (boucles.asm)
defc SCENE    = $EFD5           ; 1 = ecran fixe (scenes.asm), 0 = stage
defc V_R8     = $EFD6           ; defilement horizontal des ecrans fixes
defc DEJA     = $EFD7           ; 1 = le choix du menu a servi
defc SC_VU    = $EFD8
defc SC_CLE   = $EFD9           ; 2 octets
defc SC_DEB   = $EFDB           ; 2 octets
defc SC_FIN   = $EFDD           ; 2 octets
defc SC_LON   = $EFDF
defc SC_SAUTS = $F077
defc VISEE    = $C3C0           ; couleurs au bout du fondu
defc CHOIX    = $FFE2           ; stage et acte choisis au menu
defc INVINCIBLE = $FFE4         ; 1 = option du menu
defc SN_SCC   = $FFE5           ; slot primaire de la SCC * 16, $FF = PSG seul
defc BO_CASES = $FFE6           ; 22 octets, a boucles.asm : adresse et noms des cases sous le heros
defc SN_BANQUE = P2             ; banque de 16 Ko a remettre en $9000 apres la SCC
defc SON_BANQUE = 7              ; musique du jeu : banque SMS et adresse
defc SON_JEU  = $8000
defc CRAM     = $F000
defc CIDX     = $F020
defc TMP_PAL  = $F040
defc NOMS     = $E800
defc LISTE    = $FE00
defc PILE     = $FFE0

defc M4BG_MODE   = $62
defc M4SKIP_DUE  = DUS
defc M4SKIP_RAM  = SAUTS
defc M4SKIP_MAX  = 5
defc M4BG_NAMES  = NOMS
defc M4SPR_RAM   = $F100
defc M4SPR_PLANS = 0
; Segment SEG_DECOR, vu en page 0 pendant le moteur. $0000-$00FF : copie des vecteurs du jeu, pour l'interruption
defc M4BG_HEAD  = $0100
defc M4TIL_MAP  = $0180
defc anim_table = $0200
defc M4TIL_LIST = $0400
defc M4BG_TABLE = $1000
defc M4SPR_MAP  = $2000
defc M4SPR_MAPN = 4096
defc M4TIL_RAM  = $F500
defc M4FIX_RAM   = $FA00
defc M4ANI_RAM   = $0600           ; dans SEG_DECOR
defc AN_ETAPE    = $0B00           ; animation du decor, dans SEG_DECOR : etape montree, attente, rythme
defc AN_ATTENTE  = $0B01
defc AN_RYTHME   = $0B02
defc M4BG_RAM    = $FC30
defc M4HUD_RAM   = $FD00
defc M4MOB_RAM   = $F080
defc M4PAG_RAM   = $F480          ; MSX2 : defilement par pages
defc M4PAG_Q     = $FB00
defc M4PAG_CQ    = $F600
defc M4PAG_BUF   = $3000          ; dans SEG_DECOR ; jamais en meme temps que M4MOB_BUF
defc M4MOB_VAR   = $0C00           ; dans SEG_DECOR
defc M4MOB_BUF   = $3000
; Ecrans fixes : a la place des donnees du moteur, que msx_retour remet a zero
defc M4EC_RAM    = $F100
defc M4EC_TILES  = $0100           ; dans SEG_DECOR
defc M4EC_TAB    = $3C00
defc M4EC_NAMES  = NOMS
defc M4EC_SAT    = $C300
defc M4EC_SALE   = $F070

; ================================================================ banque 0
        section BOOT
        org $4000
        include "cartouche_msx.inc"
        ei
        call menu
        di
        ld   hl,$4100           ; la liaison, placee ici par foret.py
        ld   de,$E000
        ld   bc,$0800
        ldir
        jp   demarre

; ================================================================ RAM $E000
        section LIAISON
        org $E000
        include "sms_sauts.inc"

        include "sms_banques.inc"

; ---------------------------------------------------------------- acces VDP du code SMS : RST $00 + numero
        defs $0200-$              ; $ compte depuis le debut de la section
        include "sms_ports.inc"

msx_names20:                    ; A colonnes de 5 noms, octet bas seulement
        ld   b,a
        ld   a,h
        and  $3F
        add  a,NOMS/256-$38
        ld   h,a
nm_1:   push hl
        push de
        ld   c,5
        ld   a,h                ; colonne entiere dans la table : sans controle a chaque nom
        sub  NOMS/256
        cp   5
        jr   nc,nm_2
        push bc
        ld   bc,$0040
        inc  de
        inc  de
        inc  de
        inc  de
        ld   a,(hl)
        ld   (de),a
        add  hl,bc
        inc  de
        inc  de
        inc  de
        inc  de
        ld   a,(hl)
        ld   (de),a
        add  hl,bc
        inc  de
        inc  de
        inc  de
        inc  de
        ld   a,(hl)
        ld   (de),a
        add  hl,bc
        inc  de
        inc  de
        inc  de
        inc  de
        ld   a,(hl)
        ld   (de),a
        add  hl,bc
        inc  de
        inc  de
        inc  de
        inc  de
        ld   a,(hl)
        ld   (de),a
        pop  bc
        jr   nm_7
nm_2:   inc  de
        inc  de
        inc  de
        inc  de
        ld   a,h
        sub  NOMS/256
        cp   7
        jr   nc,nm_4            ; hors de la table
        ld   a,(hl)
nm_3:   ld   (de),a
        ld   a,l
        add  a,$40
        ld   l,a
        jr   nc,nm_5
        inc  h
nm_5:   dec  c
        jr   nz,nm_2
nm_7:   pop  de
        inc  de
        pop  hl
        ld   a,l
        add  a,2
        and  $3E
        ld   c,a
        ld   a,l
        and  $C0
        or   c
        ld   l,a
        djnz nm_1
        ld   bc,$0040
        ret
nm_4:   xor  a
        jr   nm_3

; Une rangee de VRAM_Copy et VRAM_CopyDI (foret.py) : HL = adresse VRAM, DE = octets, un par case, B = largeur,
; A = attribut commun. Avance DE ; garde A et HL. Vers les noms d'un ecran fixe, sans passer par les ports.
msx_rangee:
        push hl
        ld   c,a
        ld   a,(SCENE)
        or   a
        jr   z,rg_1
        ld   a,h
        and  $3F
        sub  $38
        jr   nc,rg_2
rg_1:   ld   a,c
        rst  $18                ; ecrase C, garde A
        ld   c,a
rg_3:   ld   a,(de)
        inc  de
        call vdata
        ld   a,c
        call vdata
        djnz rg_3
        jr   rg_5
rg_2:   push hl
        add  a,M4EC_SALE & 255
        ld   l,a
        ld   h,M4EC_SALE/256
        ld   (hl),h             ; la rangee peut deborder sur les quatre suivantes
        inc  l
        ld   (hl),h
        add  a,NOMS/256-(M4EC_SALE&255)
        pop  hl
        ld   h,a
rg_4:   ld   a,(de)
        ld   (hl),a
        inc  de
        inc  hl
        ld   (hl),c
        inc  hl
        djnz rg_4
rg_5:   ld   a,c
        pop  hl
        ret

msx_vclear:                     ; $4000 -> $3F00 octets nuls
        ld   a,1
        ld   (NOMS_NEUF),a
        ld   hl,NOMS
        ld   de,NOMS+1
        ld   bc,1791
        ld   (hl),0
        ldir
        ld   a,(SCENE)
        or   a
        call nz,efface
        ld   bc,0
        xor  a
        ret
efface: ld   a,B_SCENES
        call page1
        call sc_efface
        jr   page1_jeu
; Gfx_LoadStream (foret.py) : B = banque, DE = adresse VRAM, HL = flux
msx_flux:
        ld   a,(BANQUE2)
        push af
        ld   a,b
        call msx_bank_a
        ld   a,B_SCENES
        call page1
        call sc_flux
        pop  af
        call msx_bank_a
page1_jeu:
        ld   a,B_SMS1
        jp   page1
; Tous les modes du jeu apres le mode 0 (foret.py) ; la banque du mode est deja en page 2
msx_mode:
        ld   a,B_SCENES
        call page1
        call sc_mode
        call page1_jeu
        jp   (hl)
; D'un ecran fixe a un stage, ou a la demonstration
msx_retour:
        ld   a,B_MOTEUR
        call page1
        call reprendre
        call page1_jeu
        jp   (hl)

msx_sat_upload:
        ld   hl,PARITE
        inc  (hl)
        ret

msx_pal:
        ld   hl,PALETTE
        ld   de,CRAM
        ld   bc,32
        ldir
        ld   a,1
        ld   (PAL_NEUVE),a
        ret

; Fond d'un trou (sub_3643). Rend A = 0 si la chute tue, comme sur SMS. Invincible : depart de saut, comme loc_3473.
msx_trou:
        ld   a,($DFC4)
        or   a
        ret  z
        xor  a
        ld   (ix+30),a
        ld   (ix+31),a
        ld   (ix+11),a
        inc  a
        ld   (ix+17),a
        ld   (ix+8),$52
        ret
; A la place de l'appel qui posait les sprites d'un objet (IX). C = $40 : la liste SMS n'est plus a completer.
msx_objet:
        ld   a,c
        ld   c,$40
        push hl
        ld   hl,OBJ_N
        or   a                  ; premier objet du passage
        jr   nz,ob_1
        ld   (hl),a
        inc  a
        ld   (OBJ_NEUF),a
ob_1:   ld   l,(ix+6)           ; dessin de 0 tuile : rien a montrer
        ld   h,(ix+7)
        ld   a,(hl)
        or   a
        jr   z,ob_4
        ld   hl,OBJ_N
        ld   a,(hl)
        inc  (hl)
        add  a,a
        add  a,a
        ld   l,a
        ld   h,BRUT/256
        ld   a,ixl
        cp   NINJA & 255
        jr   nz,ob_2
        ld   a,ixh
        cp   NINJA/256
        jr   nz,ob_2
        ld   a,(NINJA_POSE)     ; le heros : son numero de dessin
        ld   (hl),a
        inc  l
        ld   (hl),1
        jr   ob_3
ob_2:   ld   a,(ix+6)
        ld   (hl),a
        inc  l
        ld   a,(ix+7)
        ld   (hl),a
ob_3:   inc  l
        ld   a,(ix+4)
        ld   (hl),a
        inc  l
        ld   a,(ix+2)
        ld   (hl),a
ob_4:   pop  hl
        ret

        include "sms_attente.inc"

; Mode 1 du jeu : la partie choisie au menu.
msx_partie:
        ld   a,B_MOTEUR
        call page1
        call partie
        ld   a,B_SMS1
        call page1
        jp   $1507
        include "sms_fin.inc"

demarre_2:
        ld   a,B_MOTEUR
        call page1
        call son_debut
        call initialiser
        ld   a,B_SMS1
        call page1
        ld   a,2
        call msx_bank_a
        im   1
        jp   Init

        include "sms_irq.inc"

LIAISON_FIN:

; ================================================================ banque 17, vue en $4000
        section MOTEUR
        org $4000

; Une image du jeu est terminee : A = numero d'attente. Prepare l'affichage, puis attend le prochain pas.
pas:
        push af
        call pause
        pop  bc
        ld   a,(V_R1)
        or   a
        jr   z,pas_9
        push bc
        call combat
        pop  bc
        ld   a,(ECRAN_NEUF)
        or   a
        call nz,ecran
        ld   a,b
        dec  a
        jr   z,pas_1
        cp   2
        jr   nz,pas_9
        ; attente 3 : tout l'ecran
        ld   hl,PARITE
        inc  (hl)
        ld   a,(PHASE)
        dec  a
        jr   z,pas_4
        cp   2
        jr   z,pas_5
        xor  a
        ld   (TUILES_NINJA),a
        jr   pas_6
pas_4:  call animer
        jr   pas_6
pas_5:  call palette
pas_6:  ld   a,(DECOR_X)
        ld   (m4pag_cur),a
        call colonne
        call hud
        call image
        jr   pas_9
pas_1:  ld   hl,PARITE          ; attente 1 : fondus
        inc  (hl)
        call palette
        ld   a,(V_R9)           ; le decor a pu trembler juste avant le gel
        ld   hl,R9_VU
        sub  (hl)
        ld   hl,OBJ_NEUF
        or   (hl)
        call nz,image
pas_9:
        call m4bg_idle
        ld   hl,DUS
        ld   a,(hl)
        or   a
        jr   z,pas_9
        dec  (hl)
        ld   hl,(PAS)
        inc  hl
        ld   (PAS),hl
        ret

; Dernier combat (stage 7) : le jeu passe de l'acte 2 a l'acte 3 et change les motifs du decor sans eteindre l'ecran.
combat:
        ld   hl,(STAGE)
        ld   a,l
        cp   7
        ret  nz
        ld   a,(A_ACTE)
        cp   h
        jr   z,cb_1
        di
        call charger
        ei
        ret
cb_1:   cp   3                  ; 8-2 choisi au menu : le jeu ne peut y entrer que par la fin du 8-1
        ret  z
        ld   hl,(CHOIX)
        ld   a,h
        cp   3
        ret  nz
        ld   a,l
        cp   7
        ret  nz
        ld   a,1
        ld   ($C80D),a
        ret

; Le heros sort par un bord : le jeu change tout le decor d'un coup, ecran allume.
ecran:
        push bc
        call m4bg_redraw
        call m4mob_page
        pop  bc
        ld   a,1
        ld   (NOMS_NEUF),a
        dec  a
        ld   (ECRAN_NEUF),a
        ret

; ---------------------------------------------------------------- decor
colonne:
        ld   hl,COL_PRETE
        ld   a,(hl)
        or   a
        ret  z
        ld   (NOMS_NEUF),a
        ld   (hl),0
        ld   de,(COL_ADR)       ; adresse VRAM de la rangee 0 ou 2, bit 14 mis
        set  7,e
        ld   a,d
        and  $07
        or   NOMS/256
        ld   d,a
        ld   a,e
        rrca
        and  31
        push af
        ld   hl,COL_NOMS
        ld   b,22
co_1:   ld   a,(hl)
        inc  hl
        ld   (de),a
        inc  e
        ld   a,(hl)
        inc  hl
        ld   (de),a
        ld   a,e
        add  a,63
        ld   e,a
        jr   nc,co_2
        inc  d
co_2:   djnz co_1
        pop  af
        ld   hl,COL_NOMS
        jp   m4bg_column

hud:
        ld   hl,(HUD_DE)        ; L = premiere case, H = derniere
        ld   a,h
        sub  l
        ret  c
        inc  a
        ld   b,a
        ld   a,l
        ld   hl,64
        ld   (HUD_DE),hl
        ld   l,a
        ld   h,NOMS/512
        add  hl,hl
        jp   m4hud_put

animer:
        ld   hl,ANIM_PRET
        ld   a,(hl)
        or   a
        ret  z
        ld   (hl),0
        ld   a,(A_ANIM)
        or   a
        ret  z
        ld   hl,AN_ATTENTE
        inc  (hl)
        call m4ani_ready        ; le dessin precedent n'est pas fini : attendre, sans sauter d'etape
        ret  c
        ld   a,(AN_RYTHME)      ; un changement de la SMS sur AN_RYTHME
        ld   hl,AN_ATTENTE
        cp   (hl)
        jr   z,an_0
        ret  nc
an_0:   ld   (hl),0
        ld   hl,AN_ETAPE        ; la suite du jeu, a notre pas ; elle part de celle de la SMS
        ld   a,(hl)
        inc  a
        jr   nz,an_2
        ld   a,(ANIM_ETAPE)
an_2:   ld   de,A_ANIM
        ex   de,hl
        cp   (hl)
        ex   de,hl
        jr   c,an_3
        xor  a
an_3:   ld   (hl),a
        ld   l,a
        ld   h,0
        add  hl,hl
        add  hl,hl
        ld   de,anim_table
        add  hl,de
        ld   b,(hl)             ; deux fois : groupe, phase ; groupe 255 = rien a changer
        inc  hl
        ld   c,(hl)
        inc  hl
        ld   d,(hl)
        inc  hl
        ld   e,(hl)
        push de
        call an_1
        pop  bc
an_1:   ld   a,b
        ld   b,c
        cp   255
        ret  z
        jp   m4ani_set

; Par stage : 1 = rythme de la SMS (12,5 dessins/s), 2 = moitie. Cascades et lave : trop de surface pour tenir 1
rythmes:
        defb 1,1,1,2,1,2,1,1

        include "sms_palette.inc"

; ---------------------------------------------------------------- image : objets et camera
image:
        call m4skip_ask         ; en retard, ou image precedente pas encore montree : sauter celle-ci
        ret  nz
        ld   a,(DECOR_X)
        ld   b,a
        call m4pag_cam
        jp   nz,m4bg_work       ; MSX2 : aucune page a montrer encore
        xor  a
        ld   (OBJ_NEUF),a
        call m4bg_work
        ld   a,B_POSES
        call m4_bank
        call traduire
        ld   a,(V_R9)
        ld   (R9_VU),a
        ld   a,(DECOR_X)
        ld   b,a
        ld   a,(V_R9)
        ld   c,a
        push bc
        call m4fix_begin
        pop  bc
        push bc
        call m4mob_begin
        call mobiles
        pop  bc
im_1:   push bc
        call m4spr_begin
        call objets
        call m4spr_again
        pop  bc
        jr   nz,im_1
        call secours
        call m4spr_end
        call m4fix_end
        ld   hl,(PAS)
        ld   (PRET),hl
        call m4bg_flush
        call m4mob_ready
        ld   a,(DECOR_X)
        ld   b,a
        ld   a,(V_R9)
        ld   c,a
        jp   m4bg_scrol2

        include "mode4_objets.inc"

; ---------------------------------------------------------------- chargement, interruptions coupees
initialiser:
        call seg_decor
        call m4bg_init
        call seg_jeu
        ld   hl,64
        ld   (HUD_DE),hl
        ret

; Fin des ecrans fixes : le moteur repart comme au demarrage. Rend HL = ou aller
reprendre:
        ld   a,i                ; relu si P/V = 0 : une interruption prise pendant LD A,I le met a 0 a tort (Z80 NMOS)
        jp   pe,ldai_3
        ld   a,i
ldai_3:
        push af
        di
        ld   hl,M4SPR_RAM-$80
        ld   de,M4SPR_RAM-$7F
        ld   bc,$FDFF-$F080
        xor  a
        ld   (hl),a
        ldir
        ld   (SCENE),a
        ld   (CHARGEE),a
        call initialiser
        pop  af
        jp   po,rp_1
        ei
rp_1:   ld   hl,$1AB1
        ld   a,(ram_GameMode)
        cp   3
        ret  z
        ld   a,(INVINCIBLE)
        ld   ($DFC4),a
        ld   hl,$1507
        ret

; Son : sur la SCC si le menu en a garde une, sinon sur le PSG
son_debut:
        call sn_init
        ld   a,(SN_SCC)
        inc  a
        ret  z
        jp   sn_scc_init
son_envoi:
        ld   a,(SN_SCC)
        inc  a
        jp   z,sn_tour
        jp   sn_scc_tour
        include "sn76489_ay.inc"
        include "sn76489_scc.inc"
partie:
        ld   hl,$C100
        ld   bc,$1EE0
        xor  a
        rst  $08
        ld   a,15
        call msx_bank_a
        ld   hl,$BD10
        ld   de,$DFC0
        ld   bc,6
        ldir
        ld   a,($DFC2)
        ld   ($DFC7),a
        ld   a,(INVINCIBLE)     ; mode cache du jeu SMS : ni coup, ni chute mortelle, pouvoir gratuit
        ld   ($DFC4),a
        ld   hl,$BB6C
        ld   de,$DFB8
        ld   bc,4
        ldir
        ld   hl,(CHOIX)
        ld   (STAGE),hl
        ld   a,h
        cp   3
        ld   a,l
        jr   z,pt_1
        cp   7
        jr   nz,pt_2
pt_1:   cp   7                  ; stage 7 : toujours par l'acte 2, voir combat
        jr   nz,pt_3
        ld   a,2
        ld   (ACTE),a
pt_3:   ld   hl,$1BF8           ; combat de fin : le temps, que l'acte precedent aurait mis
        ld   de,$DFB0
        ld   bc,5
        ldir
pt_2:   ld   a,2
        jp   msx_bank_a

        include "sms_vdp_defaut.inc"

; La partie STAGE, ACTE : sa fiche (foret.py) est depliee dans SEG_DECOR, deja en page 0. Retenue s'il n'y en a pas.
charger:
        ld   a,(STAGE)
        and  7
        add  a,a
        add  a,a
        ld   hl,ACTE
        add  a,(hl)             ; stage * 4 + acte
        ld   c,a
        inc  a
        ld   hl,CHARGEE
        cp   (hl)
        ld   a,1
        jp   z,ch_4             ; meme partie, ecran rallume
        ld   (hl),c
        inc  (hl)
        ld   b,0
        ld   hl,parties
        add  hl,bc
        add  hl,bc
        add  hl,bc
        ld   a,(hl)
        call m4_bank
        inc  hl
        ld   e,(hl)
        inc  hl
        ld   a,(hl)
        or   a
        scf
        ret  z
        ld   d,a
        ex   de,hl
        ld   a,(ACTE)
        ld   (A_ACTE),a
        ld   de,M4BG_HEAD
        ld   bc,120
        ldir
        ld   de,M4TIL_MAP
        ld   bc,64
        ldir
        ld   a,(hl)             ; etapes d'animation
        inc  hl
        ld   (A_ANIM),a
        ld   a,255
        ld   (AN_ETAPE),a
        push hl
        ld   hl,rythmes
        ld   a,(STAGE)
        ld   c,a
        ld   b,0
        add  hl,bc
        ld   a,(hl)
        pop  hl
        ld   (AN_RYTHME),a
        xor  a
        ld   (AN_ATTENTE),a
        ld   a,(A_ANIM)
        or   a
        jr   z,ch_1
        ld   c,a
        ld   b,0
        sla  c
        rl   b
        sla  c
        rl   b
        ld   de,anim_table
        ldir
ch_1:   ld   a,(hl)             ; cellules, 0 = 256
        inc  hl
        ld   c,a
        ld   b,0
        or   a
        jr   nz,ch_2
        inc  b
ch_2:   sla  c
        rl   b
        ld   de,M4TIL_LIST
        ldir
        push hl
        ld   hl,M4BG_TABLE
        ld   de,M4BG_TABLE+1
        ld   bc,4095
        ld   (hl),0
        ldir
        pop  hl
        ld   c,(hl)             ; noms : nom, cellule
        inc  hl
        ld   b,(hl)
        inc  hl
ch_3:   ld   e,(hl)
        inc  hl
        ld   a,(hl)
        inc  hl
        or   M4BG_TABLE/256
        ld   d,a
        ld   a,(hl)
        inc  hl
        ld   (de),a
        dec  bc
        ld   a,b
        or   c
        jr   nz,ch_3
        ld   a,(P2)
        ld   (FICHE),a
        ld   (FICHE+1),hl       ; objets fixes
        xor  a
ch_4:   ld   (M4BG_KEPT),a
        ld   hl,(STAGE)         ; MSX2 : les parties qui defilent sont montrees par pages
        ld   a,h
        cp   3
        jr   z,ch_5             ; salles de boss
        ld   a,l
        cp   7                  ; 8-1
        jr   z,ch_5
        cp   6                  ; 7-2
        jr   nz,ch_6
        dec  h
        jr   z,ch_5
ch_6:   ld   a,(m4pag_38)
        jr   ch_7
ch_5:   xor  a
ch_7:   ld   (m4pag_on),a
        or   a
        jr   z,ch_8
        ld   a,l                ; foret sur MSX2 : pas de feuilles animees, le VDP est pris par le defilement
        or   a
        jr   nz,ch_8
        ld   (A_ANIM),a
ch_8:
        call m4bg_load
        ld   hl,M4BG_CIDX
        ld   de,CIDX
        ld   bc,32
        ldir
        ld   a,B_POSES
        call m4spr_init
        ld   a,(FICHE)
        call m4_bank
        ld   hl,(FICHE+1)
        call m4mob_load
        call m4fix_load
        di
        ld   hl,64
        ld   (HUD_DE),hl
        call palette_1
        ld   a,(DECOR_X)
        ld   b,a
        ld   a,(V_R9)
        ld   c,a
        call m4bg_scroll
        call m4bg_vblank
        ld   a,1
        ld   (NOMS_NEUF),a
        dec  a
        ld   (DUS),a
        ld   (SAUTS),a
        ld   (ECRAN_NEUF),a
        inc  a
        ld   (OBJ_NEUF),a
        call m4bg_show
        or   a
        ret

        include "sms_pause.inc"

        include "mode4_bg.inc"
        include "mode4_pag.inc"
        include "frameskip.inc"
        include "mode4_spr.inc"
        include "mode4_fix.inc"
        include "mode4_mob.inc"
        include "mode4_hud.inc"
        include "mode4_anim.inc"
        include "mode4_tiles.inc"
        align 256
        include "tables.inc"            ; foret.py : couleurs, parties

        include "scenes.asm"
        include "menu.asm"
        include "scc_cherche.inc"

        include "sms_demarre.inc"

