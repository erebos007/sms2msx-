; Penguin Land sur MSX2 et MSX2+. Le code SMS tourne tel quel ; l'affichage est src/backend/msx2plus.
; Aucune VRAM SMS emulee : seules la table de noms (NOMS) et la palette (CRAM) ont une copie en RAM.
;
; Cartouche Konami SCC, 512 Ko, vue par banques de 16 Ko : banque 0 = demarrage, 1 a 8 = banques SMS 0 a 7, 9 = moteur du
; niveau (vu en $4000), 10 = ecrans fixes (vu en $4000), 11 = decor converti (vu en $8000), 12 et suivantes = sprites.
; Banque SMS 0 : copiee en RAM, page 0. Banque SMS 1 : page 1, sauf pendant le moteur.
; RAM $C000-$DFFF : celle du jeu. $E000-$FFDF : ce fichier et le moteur.

        include "jeu.inc"               ; adresses du code SMS : penguin.py

defc B_SMS1   = 2
defc B_MOTEUR = 9
defc B_SCENES = 10
defc B_DECOR  = 11
defc B_POSES  = 12
defc B_IMMO   = 18
defc B_IMAGES = 22

; ---- jeu
defc ram_Round = $C10B
defc PAUSE    = $C144
defc C124     = $C124           ; 1 = la scene d'attente precede la manche
defc BG_IMAGE = $C19C           ; animation du decor : image courante
defc SPRITE_N = $C146
defc SPRITE_ORDRE = $C149        ; 0 = objets poses du premier au dernier, sinon l'inverse
defc SPRITE_Y = $C300
defc SPRITE_XN = $C360
defc BANQUE2  = $DFFF
defc MANCHES  = $C10F           ; derniere manche au choix
defc ETAT     = $C110           ; $10 = titre
defc APPUIS   = $C114           ; touches nouvelles de ce pas : haut, bas, gauche, droite, bouton 1, bouton 2
defc C145     = $C145           ; titre : 0 = a dessiner, 1 = menu, 2 = choix de la manche
defc C2B2     = $C2B2
defc CURSEUR_Y = $C406
defc SON_VOULU = $DD03
defc SON_BANQUE = 0             ; musique du jeu : banque SMS (indifferente) et adresse
defc SON_JEU  = Sound_Update

; ---- liaison
defc OBJETS   = $EF00           ; un objet SMS par case de 4 octets : dessin (16 bits), x, y ; 22, ramenes en tete par ranger
defc BRUT     = OBJETS
defc V_LATCH  = $EFA0
defc V_LO     = $EFA1
defc V_CODE   = $EFA2
defc V_ADR    = $EFA3
defc V_R1     = $EFA5
defc HUD_DE   = $EFA6
defc HUD_A    = $EFA7
defc PAL_NEUVE = $EFA8
defc P1       = $EFA9
defc P2       = $EFAA
defc DUS      = $EFAB           ; pas de jeu dus
defc SAUTS    = $EFAC
defc OBJ_N    = $EFAD
defc MANQUE   = $EFAF           ; dessins inconnus, 8 bits
defc SPS      = $EFB0
defc PAS      = $EFB2           ; pas de jeu termines
defc PRET     = $EFB4
defc VU       = $EFB6           ; pas de jeu affiche
defc TOUCHE_P = $EFB8
defc SN_REG   = $EFB9
defc ETAPE    = $EFBA           ; drapeau de msx_wfc
defc IMG_PINGOUIN = $EFBB       ; motifs que le jeu a envoyes : pingouin, oeuf
defc IMG_OEUF = $EFBC
defc IMG_FOND = $EFBD
defc T_OEUF   = $EFBE           ; codes du titre, ajouts.inc
defc T_MANCHES = $EFBF
defc T_RANG   = $EFC0
defc T_BOUTON = $EFC1
defc T_BLANC  = $EFC2
defc CREDIT   = $EFC3           ; 1 = l'ecran de credits est demande
defc OBJ_VIEUX = $EFC4          ; 1 = OBJETS n'a pas ete refait, l'image devait etre sautee
defc V_R9     = $EFC6
defc SEG_JEU  = $EFCA
defc SEG_DECOR = $EFCB
defc SEG      = $EFCC
defc CHARGEE  = $EFD0           ; 1 = le decor est deja en VRAM
defc NOMS_NEUF = $EFD4
defc SCENE    = $EFD5           ; 1 = ecran fixe, 0 = niveau
defc V_R8     = $EFD6
defc SC_VU    = $EFD8           ; 1 = l'ecran fixe en cours est dessine
defc SCENE_VUE = SC_VU
defc SC_CLE   = $EFD9           ; 2 octets
defc SC_SAUTS = $EFDB
defc M4EC_NEUF = $EFDC
defc VIDE_SP  = $EFDD           ; 2 octets
defc SN_OCT   = $EFE0           ; 32 octets
defc SN_SCC   = $FFE5
defc SN_BANQUE = P2
defc SCC_RONDE = 1          ; timbres ronds, notes 1 et 2 doublees une octave dessous (choix du 26/12/2026)
defc FM_LA    = $FFE6           ; 1 = puce FM : le jeu la pilote lui-meme, comme sur SMS
defc CRAM     = $F000
defc CIDX     = $F020
defc TMP_PAL  = $F040
defc M4EC_SALE = $F070          ; 7 octets
defc NOMS     = $E800
defc LISTE    = $FE00           ; niveau
defc M4EC_SAT = $FE00           ; ecrans fixes : 64 y, puis 64 fois x et tuile
defc PILE     = $FFE0
defc PALETTE  = CRAM
defc M4EC_MIROIR = 1
defc M4EC_COPIES = 1
defc M4EC_IMAGES = B_IMAGES

defc PAUSE_UN    = 1
; CPU_RAPIDE se definit a la construction : mode 5,37 MHz des MSX2+ Panasonic, voir build.sh
defc SMS_PORT_C  = 1
defc RETARD_LIGNE = 6
defc M4BG_MODE   = $62
defc M4BG_FIXE   = 1
defc M4SKIP_DUE  = DUS
defc M4SKIP_RAM  = SAUTS
defc M4SKIP_MAX  = 5
defc M4SKIP_LATE = 2
defc M4BG_NAMES  = NOMS
defc M4SPR_RAM   = $F100
defc M4SPR_PLANS = 0
defc M4BG_RAM    = $FC30
defc M4VER_RAM   = $F500
defc M4VER_SALE  = M4EC_SALE
defc M4VER_FAIT  = $F700
defc M4IMM_RAM   = $F600
; Segment SEG_DECOR, vu en page 0 pendant le moteur. $0000-$00FF : copie des vecteurs du jeu, pour l'interruption
defc M4VER_VU    = $1000
defc M4SPR_MAP   = $2000
defc M4SPR_MAPN  = 4096
; Ecrans fixes : a la place des donnees du moteur
defc M4EC_RAM    = $F100
defc M4EC_TILES  = $0100           ; dans SEG_DECOR
defc M4EC_TAB    = $3C00
defc M4EC_NAMES  = NOMS

; ================================================================ banque 0
        section BOOT
        org $4000
        include "cartouche_msx.inc"
        call fm_cherche
        ld   hl,$4200           ; la liaison, placee ici par penguin.py
        ld   de,$E000
        ld   bc,$0800
        ldir
        jp   demarre
        include "scc_cherche.inc"
        include "fm_cherche.inc"
        include "sms_demarre.inc"

; ================================================================ RAM $E000
        section LIAISON
        org $E000
        include "sms_sauts.inc"         ; jusqu'a $E053, puis sms_banques.inc impose $E100 et sms_ports.inc $E200 : on remplit
        include "frameskip_sur.inc"
; Sprites_Build dans un niveau (boucles.inc) : OBJETS = dessin, x et y des 22 objets, octet haut du dessin a 0 si l'objet est
; absent. La table des sprites ne sert pas et le jeu ne la relit jamais : elle dit seulement s'il y a quelque chose.
msx_objets:
        ld   hl,SPRITE_ORDRE
        ld   a,(hl)
        cpl
        ld   (hl),a
        m4skip_sur mob_0        ; image sautee a coup sur : la liste ne servirait pas
        ld   a,1
        ld   (OBJ_VIEUX),a
        ret
mob_0:  xor  a
        ld   (OBJ_VIEUX),a
        ld   (SPRITE_N),a
        ld   hl,$C402           ; +2 : present ; objets de 64 octets
        ld   bc,OBJETS+1
mob_1:  ld   de,64
mob_2:  ld   a,(hl)
        or   a
        jr   nz,mob_4
        ld   (bc),a
        ld   a,c
        add  a,4
        ld   c,a
        add  hl,de
        cp   89
        jr   nz,mob_2
mob_3:  ld   a,(SPRITE_N)
        ld   l,a
        ld   h,SPRITE_Y/256
        or   a
        jr   z,mob_9
        dec  l
        ld   (hl),l
        inc  l
mob_9:  ld   (hl),$D0
        ret
mob_4:  inc  l
        ld   e,(hl)             ; +3, +4 : table des dessins
        inc  l
        ld   d,(hl)
        ld   a,l
        add  a,7
        ld   l,a
        ld   a,(hl)             ; +11 : image
        add  a,a
        add  a,e
        ld   e,a
        jr   nc,mob_5
        inc  d
mob_5:  push hl
        ex   de,hl
        ld   e,(hl)
        inc  hl
        ld   d,(hl)
        ld   a,c
        cp   6
        jr   nc,mob_7
        dec  a
        jr   nz,mob_6
        ld   hl,-DESSIN_PINGOUIN ; dessin unique, motifs changes par le jeu : voir msx_pingouin
        add  hl,de
        ld   a,h
        or   l
        jr   nz,mob_7
        ld   de,(IMG_PINGOUIN)
        ld   d,1
        jr   mob_7
mob_6:  ld   hl,-DESSIN_OEUF
        add  hl,de
        ld   a,h
        or   l
        jr   nz,mob_7
        ld   de,(IMG_OEUF)
        ld   d,2
mob_7:  pop  hl
        dec  c
        ld   a,e
        ld   (bc),a
        inc  c
        ld   a,d
        ld   (bc),a
        inc  c
        dec  l
        dec  l
        dec  l
        ld   a,(hl)             ; +8 : x
        ld   (bc),a
        inc  c
        dec  l
        dec  l
        ld   a,(hl)             ; +6 : y
        ld   (bc),a
        ld   a,1
        ld   (SPRITE_N),a
        ld   de,60
        add  hl,de
        inc  c
        inc  c
        ld   a,c
        cp   89
        jr   nz,mob_1
        jr   mob_3

        include "sms_banques.inc"
; ---------------------------------------------------------------- un pas du jeu
; A la place de MainLoop_WaitVBlank et de l'attente de WaitFrame. Sur SMS, l'interruption fait ici la moitie du travail :
; manette, sprites, dessins du decor. Ici ce travail (corps_irq, code du jeu) se fait hors interruption, une fois par pas
; du ; puis le moteur montre le resultat.
msx_pas:
        push hl
        push de
        push bc
        push ix
        push iy
        call pause
        ei
        ld   hl,DUS
mp_1:   ld   a,(hl)
        or   a
        jr   z,mp_1
        dec  (hl)
        ld   a,(OBJ_VIEUX)
        or   a
        call nz,mob_vieux
        ld   hl,(PAS)
        inc  hl
        ld   (PAS),hl
        call corps_irq
        ld   hl,ETAPE
        ld   (hl),1
        call msx_wfc
        pop  iy
        pop  ix
        pop  bc
        pop  de
        pop  hl
        ret

; Image a montrer alors que la derniere liste a ete sautee, et que le jeu n'en a pas refait
mob_vieux:
        ld   a,(SCENE)
        or   a
        ret  nz
        ld   a,(hl)             ; DUS
        cp   M4SKIP_LATE
        jp   c,mob_0
        ld   a,(SAUTS)
        cp   M4SKIP_MAX
        ret  c
        jp   mob_0

; Le jeu envoie les motifs du pingouin (HL = source, bank 3, ou 2 quand les commandes sont inversees) ou de l'oeuf.
; Le dessin affiche avec ces motifs est celui que Sprites_Build a deja note : il change de numero ici.
msx_pingouin:
        ld   a,(BANQUE2)
        cp   2
        ld   a,h
        res  7,a
        jr   nz,mpi_1
        add  a,40
mpi_1:  ld   (IMG_PINGOUIN),a
        ld   de,(OBJETS)
        dec  d
        jr   nz,mpi_2
        ld   (OBJETS),a
mpi_2:  add  hl,bc
        ld   bc,0
        xor  a
        ret
msx_oeuf:
        ld   a,h
        sub  $A8
        sla  l
        rla
        ld   (IMG_OEUF),a
        ld   de,(OBJETS+4)
        dec  d
        dec  d
        ret  nz
        ld   (OBJETS+4),a
        ret

; Tuiles animees du decor
msx_anime:
        ld   a,(SCENE)
        or   a
        jp   z,man_1
        ld   de,$6800
        ld   bc,$0080
        jp   msx_copie
man_1:  ld   a,(BG_IMAGE)
        ld   (IMG_FOND),a
        ret

; L'oeuf est perdu : retenue, et la manche s'arrete, sauf avec le code du titre
msx_perdu:
        ld   a,(T_OEUF)
        or   a
        ret  nz
        ld   a,$80
        ld   (ETAT),a
        scf
        ret

        include "sms_pause.inc"
        defs $0200-$                    ; $ compte depuis le debut de la section
        include "sms_ports.inc"
        include "sms_copies.inc"

; ---------------------------------------------------------------- d'un affichage a l'autre
; A la place de « ld bc,$8001 : call VDP_SetReg », ecran eteint, en tete de chaque ecran
msx_scene:
        call eteint
        ld   a,(SCENE)
        or   a
        ret  nz
        ld   a,B_SCENES
        jr   change
msx_manche:                     ; en tete de Round_Setup
        call eteint
        ld   a,(C124)           ; motifs du pingouin laisses par l'ecran precedent
        add  a,254
        ld   (IMG_PINGOUIN),a
        ld   (IMG_OEUF),a
        ld   a,(SCENE)
        or   a
        ret  z
        ld   a,B_MOTEUR
change: push hl
        push de
        push bc
        di
        ld   (SPS),sp
        ld   sp,PILE
        call page1
        call seg_decor
        call entrer             ; ou sc_entrer, a la meme adresse
        call seg_jeu
        ld   a,B_SMS1
        call page1
        ld   a,(BANQUE2)
        inc  a
        call m4_bank
        ld   sp,(SPS)
        ei
        pop  bc
        pop  de
        pop  hl
        ret
eteint: ld   a,$80
        call vctrl
        ld   a,$81
        jp   vctrl

; Fin du jeu, a la place de DisplayOff apres la premiere image : un pas de plus, que l'ecran de credits fait durer
msx_credit:
        ld   a,1
        ld   (CREDIT),a
        call WaitFrame
        jp   DisplayOff

        include "sms_attente.inc"
        include "sms_fin.inc"

demarre_2:
        ld   a,B_MOTEUR
        call page1
        call son_debut
        ld   a,1
        ld   (SCENE),a
        ld   a,B_SCENES
        call page1
        call seg_decor
        call entrer
        call seg_jeu
        ld   a,B_SMS1
        call page1
        xor  a
        call msx_bank_a
        im   1
        ld   sp,$C0FF
        jp   Init

        include "sms_irq.inc"
LIAISON_FIN:

; ================================================================ banque 9, vue en $4000 : le niveau
        section MOTEUR
        org $4000
        jp   pas_niveau         ; pas : appelee par msx_wfc
        jp   entrer_niveau      ; entrer : appelee par change

pas_niveau:
        ld   a,(V_R1)
        or   a
        ret  z
        ld   a,(CHARGEE)
        or   a
        ret  z
        call m4imm_efface
        jr   z,image
        ld   a,B_DECOR
        call m4_bank
        call m4ver_maj
        call m4imm_refait
image:  call m4skip_ask         ; en retard, ou image precedente pas encore montree : sauter celle-ci
        ret  nz
        ld   a,(PAL_NEUVE)
        or   a
        call nz,palette_1
        ld   a,(IMG_FOND)
        ld   b,a
        xor  a
        call m4ver_anime
        ld   a,B_DECOR
        call m4_bank
        call haut
        push bc
        call m4ver_maj
        ld   a,(M4VER_FAIT)
        or   a
        call nz,m4imm_refait
        call ranger
        ld   a,B_POSES
        call m4_bank
        call traduire
        pop  bc
        push bc
        call m4imm_begin
        pop  bc
        push bc
        call m4spr_begin
        call objets
        call m4imm_end
        call m4spr_end
        pop  bc
        ld   hl,(PAS)
        ld   (PRET),hl
        ld   b,0
        jp   m4bg_scroll

; C = ligne de VRAM en haut de l'image
haut:   ld   a,(V_R9)           ; vctrl decale de 32 les lignes 208 a 223
        cp   240
        jr   c,ha_1
        sub  32
ha_1:   jp   m4ver_cam

; OBJETS -> BRUT, sans les cases vides. Tous les sprites caches si le jeu l'a demande.
ranger: xor  a
        ld   (OBJ_N),a
        ld   a,(SPRITE_Y)
        cp   $D0
        ret  z
        ld   hl,OBJETS
        ld   d,h
        ld   e,l
        ld   b,22
ra_1:   inc  l
        ld   a,(hl)
        dec  l
        or   a
        jr   z,ra_2
        push bc
        ldi
        ldi
        ldi
        ld   a,(hl)             ; mode4_objets attend y + 16, et la SMS montre un sprite une ligne plus bas que son y
        add  a,17
        ld   (de),a
        inc  l
        inc  e
        pop  bc
        ld   a,(OBJ_N)
        inc  a
        ld   (OBJ_N),a
        djnz ra_1
        ret
ra_2:   ld   a,l
        add  a,4
        ld   l,a
        djnz ra_1
        ret

        include "mode4_objets.inc"

; ---------------------------------------------------------------- chargement, interruptions coupees
; Un ecran fixe laisse la place au niveau : la RAM du moteur repart de zero
entrer_niveau:
        call son_coupe
        ld   hl,M4SPR_RAM
        ld   de,M4SPR_RAM+1
        ld   bc,$FDFF-M4SPR_RAM
        xor  a
        ld   (hl),a
        ldir
        ld   (SCENE),a
        ld   (CHARGEE),a
        ld   (IMG_FOND),a
        call m4bg_init
        ld   hl,64
        ld   (HUD_DE),hl
        ret

; Le jeu allume l'ecran : la premiere fois, tout preparer
charger:
        ld   a,(CHARGEE)
        or   a
        jr   nz,ch_1
        inc  a
        ld   (CHARGEE),a
        ld   a,B_DECOR
        call m4_bank
        call m4bg_load
        ld   hl,M4BG_CIDX
        ld   de,CIDX
        ld   bc,32
        ldir
        ld   a,(V_R9)
        call m4ver_init
        ld   a,B_POSES
        call m4spr_init
        call m4imm_load
        call palette_1
        call m4bg_vblank
ch_1:   ld   a,B_DECOR
        call m4_bank
        call haut
        push bc
        call m4ver_maj
        pop  bc
        ld   b,0
        call m4bg_scroll
        di
        call m4bg_vblank
        xor  a
        ld   (DUS),a
        ld   (SAUTS),a
        call son_reprend
        call m4bg_show
        or   a
        ret

        include "son_sms.inc"
        include "sms_vdp_defaut.inc"
        include "sms_palette.inc"
        include "mode4_bg.inc"
        include "mode4_vert.inc"
        include "frameskip.inc"
        include "mode4_spr.inc"
        include "mode4_immo.inc"
        align 256
        include "tables.inc"            ; penguin.py : couleurs, index des dessins

defc pas    = $4000
defc entrer = $4003

        include "scenes.asm"
