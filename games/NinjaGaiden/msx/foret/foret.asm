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
sauts:
        jp   h_ctrl_a
        nop
        jp   h_data_a
        nop
        jp   h_outc_a
        nop
        jp   h_outc_b
        nop
        jp   h_outc_d
        nop
        jp   h_outc_e
        nop
        jp   h_outc_h
        nop
        jp   h_outc_l
        nop
        jp   h_outi
        nop
        jp   h_outd
        nop
        jp   h_otir
        nop
        jp   h_in_stat
        nop
        jp   h_in_data
        nop
        jp   h_in_pad1
        nop
        jp   h_in_pad2
        nop
        jp   h_inc_a
        nop
        jp   h_inc_l
        nop
        jp   h_inc_c
        nop
        jp   rx                 ; irq : plus utilise
        nop
        jp   rx                 ; nop
        nop
h_son:  jp   rx                 ; son : voir msx_rst0
        nop

; Banque SMS A en $8000. Preserve tout.
        defs $0100-$
msx_bank_a:
        ld   (BANQUE2),a
        push af
        inc  a
        call m4_bank
        pop  af
        ret
; Page 0 : donnees du decor pour le moteur, ou code du jeu.
seg_decor:
        ld   a,(SEG_DECOR)
seg_a:  ld   (SEG),a
        out  ($FC),a
        ret
seg_jeu:
        ld   a,(SEG_JEU)
        jr   seg_a
; Banque physique A en $8000. Ne detruit que AF.
; Mapper Konami SCC (« konami5 ») : fenetres de 8 Ko, registres $5000, $7000, $9000 et $B000. Les numeros du programme
; restent ceux de banques de 16 Ko. P1 et P2 sont ecrits d'abord : une interruption entre deux registres les remet tous.
m4_bank:
        ld   (P2),a
        add  a,a
        ld   ($9000),a
        inc  a
        ld   ($B000),a
        ret
page1:
        ld   (P1),a
page1_a:
        add  a,a
        ld   ($5000),a
        inc  a
        ld   ($7000),a
        ret

; ---------------------------------------------------------------- acces VDP du code SMS : RST $00 + numero
        defs $0200-$              ; $ compte depuis le debut de la section
msx_rst0:
        ex   (sp),hl
        push af
        ld   a,(hl)
        inc  hl
        cp   h_son-sauts        ; le son d'abord : dix fois par pas de jeu
        jr   z,rst_1
        push hl
        ld   l,a
        ld   h,sauts/256
        jp   (hl)
rst_1:  pop  af
        ex   (sp),hl
        jp   sn76489
rx:
        pop  hl
        pop  af
        ex   (sp),hl
        ret

; Pile dans une routine h_ : +0 retour, +2 F, +3 A, +4 L, +5 H
h_ctrl_a:
        ld   hl,3
        add  hl,sp
        ld   a,(hl)
        call vctrl
        jr   rx
h_data_a:
        ld   hl,3
        add  hl,sp
        ld   a,(hl)
        call vdata
        jr   rx
h_outc_a:
        ld   hl,3
        jr   outc_1
h_outc_h:
        ld   hl,5
        jr   outc_1
h_outc_l:
        ld   hl,4
outc_1: add  hl,sp
        ld   a,(hl)
outc_2: call outc
        jr   rx
h_outc_b:
        ld   a,b
        jr   outc_2
h_outc_d:
        ld   a,d
        jr   outc_2
h_outc_e:
        ld   a,e
        jr   outc_2
h_outi:
        push de
        call source
        inc  de
        jr   outi_1
h_outd:
        push de
        call source
        dec  de
outi_1: ld   (hl),d
        dec  hl
        ld   (hl),e
        call outc
        pop  de
        dec  b
outi_2: ld   hl,2               ; N mis, Z selon B, retenue intacte
        add  hl,sp
        ld   a,(hl)
        and  1
        or   2
        inc  b
        dec  b
        jr   nz,outi_3
        or   $40
outi_3: ld   (hl),a
        jr   rx
h_otir:
        push de
otir_1: call source
        inc  de
        ld   (hl),d
        dec  hl
        ld   (hl),e
        call outc
        djnz otir_1
        pop  de
        jr   outi_2
; DE = HL du jeu, A = (DE) ; HL = adresse de son octet haut. Appele avec DE empile en plus.
source: ld   hl,9
        add  hl,sp
        ld   d,(hl)
        dec  hl
        ld   e,(hl)
        inc  hl
        ld   a,(de)
        ret

h_in_stat:
        xor  a
        ld   (V_LATCH),a
in_1:   ld   hl,3
in_2:   add  hl,sp
        ld   (hl),a
        jp   rx
h_in_data:
        call vread
        jr   in_1
h_in_pad1:
        call manette
        jr   in_1
h_in_pad2:
        ld   a,$FF
        jr   in_1
h_inc_a:
        call inc_v
        jr   in_1
h_inc_l:
        call inc_v
        ld   hl,4
        jr   in_2
h_inc_c:
        call inc_v
        ld   c,a
        jp   rx
inc_v:  bit  0,c
        jp   z,vread
        xor  a
        ld   (V_LATCH),a
        ret

outc:   bit  0,c
        jr   z,vdata
; Port de controle. Ne detruit que AF et HL.
vctrl:
        ld   hl,V_LATCH
        bit  0,(hl)
        jr   nz,vc_1
        inc  (hl)
        inc  hl
        ld   (hl),a
        ret
vc_1:   ld   (hl),0
        ld   h,a
        rlca
        rlca
        and  3
        ld   (V_CODE),a
        cp   2
        ld   a,h
        jr   z,vc_2
        and  $3F
        ld   h,a
        ld   a,(V_LO)
        ld   l,a
        ld   (V_ADR),hl
        ret
vc_9:   ld   a,(V_LO)           ; ligne du haut, 0 a 223 : les lignes 208 a 223 sont en 240 a 255
        cp   208
        jr   c,vc_10
        add  a,32
vc_10:  ld   (V_R9),a
        ret
vc_8:   ld   a,(V_LO)
        ld   (V_R8),a
        ret
vc_2:   and  15                 ; registre : seuls l'allumage et la ligne du haut comptent, le reste vient de la RAM du jeu
        cp   9
        jr   z,vc_9
        cp   8
        jr   z,vc_8
        dec  a
        ret  nz
        ld   hl,V_R1
        ld   a,(V_LO)
        and  $40
        cp   (hl)
        ret  z
        ld   (hl),a
        or   a
        jp   nz,allume
        ld   a,i
        push af
        di
        ld   a,$20
        out  ($99),a
        ld   a,$81
        out  ($99),a
        pop  af
        ret  po
        ei
        ret

; Port de donnees : table de noms et palette ; les tuiles sont deja converties, on les ignore.
vdata:
        push de
        ld   e,a
        xor  a
        ld   (V_LATCH),a
        ld   hl,(V_ADR)
        ld   a,(V_CODE)
        cp   3
        jr   z,vd_3
        ld   a,h
        sub  $38
        cp   7
        jr   nc,vd_t
        ld   d,h
        or   a
        jr   nz,vd_1
        bit  7,l
        jr   nz,vd_1
        ld   a,l                ; rangees 0 et 1 : HUD
        rrca
        and  $3F
        push hl
        ld   hl,HUD_DE
        cp   (hl)
        jr   nc,vd_4
        ld   (hl),a
vd_4:   inc  hl
        cp   (hl)
        jr   c,vd_5
        ld   (hl),a
vd_5:   pop  hl
vd_1:   ld   a,h
        add  a,NOMS/256-$38
        ld   h,a
        ld   (hl),e
        ld   (NOMS_NEUF),a      ; A <> 0
        ld   e,l
        sub  NOMS/256-(M4EC_SALE&255)
        ld   l,a
        ld   h,M4EC_SALE/256
        ld   (hl),h
        ld   l,e
        ld   h,d
vd_2:   inc  hl
        ld   (V_ADR),hl
        pop  de
        ret
vd_t:   ld   a,(SCENE)           ; motif : garde pour les ecrans fixes seulement
        or   a
        jr   z,vd_2
        call seg_decor
        ld   a,h
        inc  h                  ; M4EC_TILES
        cp   $38
        jr   nc,vd_6
        ld   (hl),e
vd_6:   ld   h,a
        call seg_jeu
        jr   vd_2
vd_3:   ld   a,l
        and  31
        push hl
        ld   l,a
        ld   h,CRAM/256
        ld   (hl),e
        pop  hl
        ld   a,1
        ld   (PAL_NEUVE),a
        jr   vd_2

vread:  xor  a
        ld   (V_LATCH),a
        ld   hl,(V_ADR)
        call lit_nom
        inc  hl
        ld   (V_ADR),hl
        ret
; A = octet de VRAM a l'adresse HL. Ne detruit que AF.
lit_nom:
        ld   a,h
        and  $3F
        sub  $38
        cp   7
        jr   nc,ln_1
        push hl
        add  a,NOMS/256
        ld   h,a
        ld   a,(hl)
        pop  hl
        ret
ln_1:   xor  a
        ret

; ---------------------------------------------------------------- routines SMS remplacees
msx_outi32:                     ; 32 OUTI
        push af
        ld   a,(V_CODE)
        cp   3
        jr   z,o32_1
        ld   a,(V_ADR+1)
        cp   $37
        jr   nc,o32_1
        ld   a,(SCENE)
        or   a
        jr   nz,o32_1
        push de
        ld   de,32
        add  hl,de
        push hl
        ld   hl,(V_ADR)
        add  hl,de
        ld   (V_ADR),hl
        pop  hl
        pop  de
        ld   a,b
        sub  32
        ld   b,a
        pop  af
        ret
o32_1:  push de
        ld   e,32
o32_2:  ld   a,(hl)
        inc  hl
        push hl
        call vdata
        pop  hl
        dec  b
        dec  e
        jr   nz,o32_2
        pop  de
        pop  af
        ret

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

; ---------------------------------------------------------------- attente d'image du jeu. HL = $C6E0
msx_wfc:
        ld   (SPS),sp
        ld   sp,PILE
        call tout
        ld   b,(hl)
        ld   a,(SCENE)
        or   a
        ld   a,B_MOTEUR
        jr   z,wf_1
        ld   a,B_SCENES
wf_1:   call page1
        call seg_decor
        ld   a,b
        call pas                ; ou sc_pas, a la meme adresse
        call seg_jeu
        ld   a,B_SMS1
        call page1
        ld   a,(BANQUE2)
        inc  a
        call m4_bank
        call rend
        ld   sp,(SPS)
        xor  a
        ld   (hl),a
        ret
; Empile tous les registres du jeu, puis les rend.
tout:   ex   (sp),iy
        push ix
        push hl
        push de
        push bc
        exx
        push hl
        push de
        push bc
        exx
        ex   af,af'
        push af
        ex   af,af'
        jp   (iy)
rend:   pop  iy
        ex   af,af'
        pop  af
        ex   af,af'
        exx
        pop  bc
        pop  de
        pop  hl
        exx
        pop  bc
        pop  de
        pop  hl
        pop  ix
        ex   (sp),iy
        ret

; Le jeu allume l'ecran : le decor est pret dans NOMS.
allume:
        ld   a,(SCENE)
        or   a
        ret  nz
        di
        ld   (SPS),sp
        ld   sp,PILE
        call tout
        ld   a,B_MOTEUR
        call page1
        call seg_decor
        call charger            ; retenue : partie sans donnees
        jp   c,msx_fin
        call seg_jeu
        ld   a,B_SMS1
        call page1
        ld   a,(BANQUE2)
        inc  a
        call m4_bank
        call rend
        ld   sp,(SPS)
        ei
        ret

; Mode 1 du jeu : la partie choisie au menu.
msx_partie:
        ld   a,B_MOTEUR
        call page1
        call partie
        ld   a,B_SMS1
        call page1
        jp   $1507
; Echap, ou partie sans donnees : retour au menu
msx_fin:
        di
        ld   a,B_MOTEUR
        call page1
        call vdp_defaut
        call sn_scc_muet
        xor  a                  ; la cartouche telle qu'a l'allumage, puis le BIOS en page 0
        call page1
        ld   a,1
        call m4_bank
        in   a,($A8)
        and  $FC
        out  ($A8),a
        jp   0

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

; ---------------------------------------------------------------- interruption
msx_isr:
        push af
        push bc
        push de
        push hl
        ld   a,B_MOTEUR
        call page1_a
        ld   a,(SCENE)
        or   a
        jr   nz,isr_e
        call m4pag_vite
        jp   z,isr_fin
        ld   b,RETARD_LIGNE-4   ; m4bg_line est regle sur le delai du BIOS
isr_1:  djnz isr_1
        call m4bg_line
        jr   isr_s
isr_e:  ld   a,B_SCENES         ; ecran fixe : peut-etre le changement de palette en cours d'image
        call page1_a
        call m4ec_isr
        ld   b,a
        ld   a,B_MOTEUR
        call page1_a
        ld   a,b
        jr   isr_v
isr_s:  in   a,($99)
isr_v:  rla
        jp   nc,isr_fin
        ld   hl,DUS
        ld   a,(hl)
        cp   5
        jr   nc,isr_2
        inc  (hl)
isr_2:  in   a,($AA)            ; Echap : retour au menu
        ld   b,a
        and  $F0
        or   7
        out  ($AA),a
        in   a,($A9)
        ld   c,a
        ld   a,b
        out  ($AA),a
        bit  2,c
        jp   z,msx_fin
        ex   af,af'
        push af
        exx
        push bc
        push de
        push hl
        push ix
        push iy
        ld   a,(SCENE)
        or   a
        jr   nz,vb_fin
        ld   a,(m4bg_dirty)
        push af
        call m4bg_vblank
        pop  af
        ld   hl,m4bg_dirty
        sub  (hl)               ; 1 si une image vient d'etre montree
        jr   z,vb_fin
        ld   hl,(PRET)
        ld   (VU),hl
vb_fin:
        ld   hl,son_du
        inc  (hl)
        ld   a,(hl)
        dec  a
        jr   nz,vb_sans         ; la musique de l'image d'avant n'est pas finie : elle fera ce tour ensuite
        ld   a,(P1)
        ld   b,a
        ld   a,(P2)
        ld   c,a
        push bc
        ld   a,(BANQUE2)
        push af
        ld   a,(SEG)
        push af
        call seg_jeu
        ld   a,7
        call msx_bank_a
vb_son: ld   a,B_SMS1
        call page1
        ei
        call $8000              ; musique et bruitages
        ld   a,B_MOTEUR
        call page1
        call son_envoi
sn_fait:
        di
        ld   hl,son_du
        dec  (hl)
        jr   nz,vb_son
        ld   a,(SCENE)
        or   a
        call z,m4pag_fin
        pop  af
        call seg_a
        pop  af
        ld   (BANQUE2),a
        pop  bc
        ld   a,c
        call m4_bank
        ld   a,b
        ld   (P1),a
vb_sans:
        pop  iy
        pop  ix
        pop  hl
        pop  de
        pop  bc
        exx
        pop  af
        ex   af,af'
isr_fin:
        ld   a,(P1)
        call page1_a
        pop  hl
        pop  de
        pop  bc
        pop  af
        ei
        ret

son_du: defb 0                  ; tours de musique dus
        include "manette_sms.inc"
        include "sn76489.inc"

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

; ---------------------------------------------------------------- palette : celle du jeu, traduite
palette:
        ld   hl,PALETTE
        ld   de,CRAM
        ld   b,8
pa_1:   ld   a,(de)             ; presque toujours la meme : quatre comparaisons par tour
        cp   (hl)
        jr   nz,pa_4
        inc  hl
        inc  e
        ld   a,(de)
        cp   (hl)
        jr   nz,pa_4
        inc  hl
        inc  e
        ld   a,(de)
        cp   (hl)
        jr   nz,pa_4
        inc  hl
        inc  e
        ld   a,(de)
        cp   (hl)
        jr   nz,pa_4
        inc  hl
        inc  e
        djnz pa_1
        ld   a,(PAL_NEUVE)
        or   a
        ret  z
pa_4:   ld   hl,PALETTE
        ld   de,CRAM
        ld   bc,32
        ldir
palette_1:
        xor  a
        ld   (PAL_NEUVE),a
        ld   hl,CIDX
        ld   de,TMP_PAL
        ld   b,32
pa_2:   ld   a,(hl)
        inc  hl
        push hl
        inc  a
        jr   z,pa_3
        dec  a
        ld   l,a
        ld   h,CRAM/256
        ld   a,(hl)
        and  63
        add  a,a
pa_3:   ld   l,a
        ld   h,couleurs/256
        ld   a,(hl)
        ld   (de),a
        inc  hl
        inc  e
        ld   a,(hl)
        ld   (de),a
        inc  e
        pop  hl
        djnz pa_2
        ld   hl,TMP_PAL
        jp   m4bg_palette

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

; BRUT -> LISTE : nombre, puis adresse de la fiche, x, y
traduire:
        xor  a
        ld   (LISTE),a
        ld   a,(OBJ_N)
        or   a
        ret  z
        ld   b,a
        ld   de,LISTE+1
        ld   hl,BRUT
tr_1:   push bc
        ld   c,(hl)
        inc  l
        ld   a,(hl)
        inc  l
        push hl
        ld   l,a
        dec  a
        jr   z,tr_3
        ld   h,pose_haut/256    ; autres objets : adresse du dessin. Liste des dessins de meme octet haut
        ld   a,(hl)
        inc  h
        ld   h,(hl)
        ld   l,a
        ld   a,h
        or   a
        jr   z,tr_8
        ld   b,(hl)
        inc  hl
        ld   a,c
tr_2:   cp   (hl)
        inc  hl
        jr   z,tr_6
        inc  hl
        inc  hl
        djnz tr_2
        jr   tr_8
tr_6:   ld   c,(hl)
        inc  hl
        ld   b,(hl)
        jr   tr_4
tr_3:   ld   l,c                ; le heros : son numero de dessin
        ld   h,pose_ninja/256
        ld   c,(hl)
        inc  h
        ld   b,(hl)
        inc  b
        dec  b
        jr   z,tr_8
tr_4:   ex   de,hl
        ld   (hl),c
        inc  l
        ld   (hl),b
        inc  l
        ex   de,hl
        pop  hl
        ld   a,(hl)             ; x
        ld   (de),a
        inc  e
        xor  a
        ld   (de),a
        inc  e
        inc  l
        ld   a,(hl)             ; y - 16
        sub  16
        ld   (de),a
        inc  e
        sbc  a,a
        ld   (de),a
        inc  e
        inc  l
        push hl
        ld   hl,LISTE
        inc  (hl)
        pop  hl
        jr   tr_5
tr_8:   ld   hl,MANQUE          ; dessin inconnu : objet non affiche
        inc  (hl)
        pop  hl
        inc  l
        inc  l
tr_5:   pop  bc
        djnz tr_1
        ret

; Le heros d'abord ; les autres dans un ordre, puis dans l'autre quand il en manque.
objets:
        ld   a,(LISTE)
        or   a
        ret  z
        ld   hl,LISTE+1
        ld   b,a
        call poser
        dec  b
        ret  z
        ld   de,6
        ld   a,(m4spr_lost)
        rra
        jr   nc,ob_12
        ld   a,b
        dec  a
        jr   z,ob_12
ob_11:  add  hl,de
        dec  a
        jr   nz,ob_11
        ld   de,-12
        jr   ob_13
ob_12:  ld   de,0
ob_13:  call poser
        add  hl,de
        djnz ob_13
        ret

; Les objets que le decor peut porter : dessines en bitmap, retires de LISTE (octet haut de la fiche a 0).
mobiles:
        ld   a,(m4mob_tot)
        or   a
        ret  z
        ld   a,(LISTE)
        or   a
        jp   z,m4mob_end
        ld   b,a
        ld   hl,LISTE+1
        ld   a,B_POSES
        call m4_bank
mo_1:   push bc
        push hl
        ld   c,(hl)
        inc  hl
        ld   b,(hl)
        dec  bc
        ld   a,(bc)
        add  a,a
        jr   nc,mo_2            ; numero d'objet mobile : 128 a 255
        rrca
        inc  hl
        ld   e,(hl)
        inc  hl
        ld   d,(hl)
        inc  hl
        ld   c,(hl)
        inc  hl
        ld   b,(hl)
        ex   de,hl
        ld   d,b
        ld   e,c
        call m4mob_put
        jr   c,mo_2
        pop  hl
        push hl
        inc  hl
        ld   (hl),0
mo_2:   pop  hl
        ld   de,6
        add  hl,de
        pop  bc
        djnz mo_1
        jp   m4mob_end

; Pose l'objet en HL, avance de 6. Preserve B et DE.
poser:  push bc
        push de
        ld   a,B_POSES
        call m4_bank
        ld   c,(hl)
        inc  hl
        ld   b,(hl)
        inc  hl
        ld   e,(hl)
        inc  hl
        ld   d,(hl)
        inc  hl
        push de
        ld   e,(hl)
        inc  hl
        ld   d,(hl)
        inc  hl
        ex   (sp),hl
        ld   a,b
        or   a
        jr   z,po_2             ; deja dessine par mobiles
        dec  bc
        ld   a,(bc)             ; son numero d'objet fixe, 0 = aucun, 128 et plus = mobile
        inc  bc
        dec  a
        jp   m,po_1
        inc  a
        push bc
        push de
        push hl
        call m4fix_put
        pop  hl
        pop  de
        pop  bc
        jr   nc,po_2
po_1:   call m4spr_pose
po_2:   call m4bg_work
        pop  hl
        pop  de
        pop  bc
        ret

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
        ld   a,i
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

; Avant de redemarrer pour le menu (il a besoin du BIOS) : interruptions du VDP et defilement a zero.
vdp_defaut:
        ld   a,(SCENE)          ; m4pag_38 a pu etre efface
        or   a
        call nz,m4bg_init
        xor  a
        ld   b,a
        call m4bg_wreg
        ld   a,15               ; interruption de ligne en attente : la lire, sinon le BIOS y tourne sans fin
        ld   b,1
        call m4bg_wreg
        in   a,($99)
        ld   a,15
        ld   b,0
        call m4bg_wreg
        ld   hl,vdp_zero
        ld   a,(m4pag_38)
        or   a
        jr   z,vdef_1
        ld   hl,vdp_zero+3       ; pas de R#25 a R#27
vdef_1: ld   a,(hl)
        inc  a
        ret  z
        dec  a
        ld   b,0
        push hl
        call m4bg_wreg
        pop  hl
        inc  hl
        jr   vdef_1
vdp_zero:
        defb 25,26,27,0,1,23,18,19,255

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

; ---------------------------------------------------------------- touche P : bouton Pause de la console
pause:
        in   a,($AA)
        and  $F0
        or   4
        out  ($AA),a
        in   a,($A9)
        and  $20
        ld   hl,TOUCHE_P
        cp   (hl)
        ret  z
        ld   (hl),a
        or   a
        ret  nz
        ld   hl,PAUSE
        ld   a,(hl)
        cpl
        ld   (hl),a
        ret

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

; Appele une fois, cartouche en pages 1 et 2, RAM en page 3. Met la RAM en page 0 et y copie la banque SMS 0.
demarre:
        di
        ld   sp,PILE
        in   a,($A8)            ; RAM de la page 3 -> page 0
        rlca
        rlca
        and  3
        ld   c,a                ; son slot
        ld   b,0
        ld   hl,$FCC1
        add  hl,bc
        bit  7,(hl)
        jr   z,de_1
        ld   a,($FFFF)
        cpl
        rlca
        rlca
        and  3
        ld   b,a
        ld   a,($FFFF)
        cpl
        and  $FC
        or   b
        ld   ($FFFF),a          ; meme sous-slot en page 0
de_1:   in   a,($A8)
        and  $FC
        or   c
        out  ($A8),a
        in   a,($FF)            ; memory mapper : un segment libre en page 0
        and  3
        ld   b,a
        xor  a
        cp   b
        jr   nz,de_2
        inc  a
de_2:   out  ($FC),a
        ld   a,2                ; banque 1 du jeu
        ld   ($9000),a
        inc  a
        ld   ($B000),a
        ld   hl,$8000
        ld   de,0
        ld   bc,$4000
        ldir
        in   a,($FF)            ; second segment libre : memes 256 premiers octets
        and  3
        ld   b,a
        ld   a,2
        cp   b
        jr   nz,de_3
        inc  a
de_3:   ld   c,a
        ld   a,b
        cp   1
        sbc  a,a
        and  1
        ld   b,a                ; celui du code : 0, ou 1 si la page 3 a pris le 0
        push bc
        ld   hl,0
        ld   de,NOMS
        ld   bc,$100
        ldir
        pop  bc
        push bc
        ld   a,c
        out  ($FC),a
        ld   hl,NOMS
        ld   de,0
        ld   bc,$100
        ldir
        pop  bc
        push bc
        ld   a,b
        out  ($FC),a
        ld   hl,$C000           ; RAM du jeu, variables de liaison, moteur
        ld   de,$C001
        ld   bc,$1FFF
        ld   (hl),0
        ldir
        ld   hl,NOMS
        ld   de,NOMS+1
        ld   bc,$15FF
        ld   (hl),0
        ldir
        pop  bc
        ld   a,b
        ld   (SEG_JEU),a
        ld   (SEG),a
        ld   a,c
        ld   (SEG_DECOR),a
        jp   demarre_2

