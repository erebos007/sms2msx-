; Titre, introduction, scenes entre les stages, « continuer » et fin : le code SMS tourne tel quel, affiche par
; src/backend/msx2plus/mode4_ecran.inc. Banque B_SCENES, vue en $4000 a la place du moteur des stages.
        section SCENES
        org $4000

; Appele par msx_wfc, page 0 = SEG_DECOR (copie des tuiles). A = numero d'attente
sc_pas:
        ld   b,a
        ld   a,(V_R1)
        or   a
        ld   hl,SC_VU
        jr   nz,sp_1
        ld   (hl),a                     ; ecran eteint : rien a dessiner
        jr   sp_9
sp_1:   ld   a,b
        cp   2
        push hl
        call z,sc_differe
        pop  hl
        ld   a,(V_R8)
        ld   (m4ec_x),a
        ld   a,(V_R9)
        cp   240                        ; 208 a 223, que vctrl a decales pour les stages
        jr   c,sp_10
        sub  32
sp_10:  ld   (m4ec_y),a
        push hl
        ld   hl,VISEE
        call me_cle                     ; cle des couleurs visees : nouvelle image, meme sans extinction
        ld   hl,(SC_CLE)
        or   a
        sbc  hl,de
        ld   (SC_CLE),de
        ld   a,h
        or   l
        pop  hl
        jr   z,sp_7
        ld   (hl),0
sp_7:   ld   a,(hl)
        or   a
        jr   nz,sp_2
        inc  (hl)                       ; le jeu vient d'allumer : couleurs visees, deja la ou au bout du fondu
        ld   hl,PALETTE
        ld   b,32
sp_3:   ld   a,(hl)
        inc  hl
        or   a
        jr   nz,sp_4
        djnz sp_3
        ld   hl,VISEE
        jr   sp_5
sp_4:   ld   hl,PALETTE
sp_5:   push hl
        ld   hl,PALETTE
        call m4ec_montre                ; noir avant de dessiner
        pop  hl
        call m4ec_allume
        jr   sp_9
sp_2:   ld   a,(DUS)                    ; en retard : on saute des dessins, jamais du temps
        cp   2
        jr   c,sp_8
        ld   a,(SC_SAUTS)
        inc  a
        cp   4
        jr   nc,sp_8
        ld   (SC_SAUTS),a
        jr   sp_9
sp_8:   xor  a
        ld   (SC_SAUTS),a
        call m4ec_dessine
sp_9:   ld   hl,DUS
sp_6:   ld   a,(hl)
        or   a
        jr   z,sp_6
        dec  (hl)
        ld   hl,(PAS)
        inc  hl
        ld   (PAS),hl
        ld   a,(V_R1)
        or   a
        ld   hl,PALETTE
        call nz,m4ec_montre
sc_fin: ret

; Attente 2 (VBlank_DeferredCopy) : defilement et rectangle de noms, demandes en $C6E2-$C6EB
sc_differe:
        ld   hl,$C6E2
        ld   a,(hl)
        or   a
        ret  z
        ld   (hl),0
        inc  hl
        ld   a,(hl)
        ld   (V_R8),a
        call seg_jeu
        ld   a,($C6EB)
        inc  a
        call m4_bank
        ld   hl,($C6E4)
        ld   de,($C6E6)
        ld   bc,($C6E8)
        ld   a,($C6EA)
        call VRAM_Copy
        jp   seg_decor

; Le jeu entre dans un mode. Rend HL = ou aller
sc_mode:
        ld   a,(SCENE)
        or   a
        call nz,m4ec_uni
        ld   a,(ram_GameMode)
        cp   7
        jr   z,sm_jeu
        cp   3
        jr   z,sm_demo
        dec  a
        jr   nz,sm_1
        ld   hl,DEJA
        cp   (hl)
        ld   (hl),1
        jr   nz,sm_1
        ld   hl,(CHOIX)                 ; premier passage : le stage choisi au menu, ou le jeu depuis le debut
        ld   a,h
        or   l
        jr   z,sm_1
        ld   a,7
        ld   (ram_GameMode),a
        ld   hl,msx_partie
        ret
sm_demo:
        ld   hl,$1AB1
        jr   sm_2
sm_jeu: ld   hl,$1507
sm_2:   ld   a,(SCENE)
        or   a
        ret  z
        ld   hl,msx_retour
        ret
sm_1:   ld   hl,SCENE
        ld   a,(hl)
        or   a
        jr   nz,sm_3
        ld   a,i
        push af
        di
        inc  (hl)
        ld   hl,M4EC_RAM
        ld   de,M4EC_RAM+1
        ld   bc,$AFF
        ld   (hl),a
        ldir
        ld   (SC_VU),a
        ld   (V_R8),a
        ld   (V_R9),a
        ld   (V_R1),a
        call m4ec_on
        di
        pop  af
        jp   po,sm_3
        ei
sm_3:   ld   a,(ram_GameMode)
        dec  a
        add  a,a
        ld   l,a
        ld   h,0
        ld   de,sc_modes
        add  hl,de
        ld   a,(hl)
        inc  hl
        ld   h,(hl)
        ld   l,a
        ret
sc_modes:                               ; GameMode_Table du jeu
        defw $8000,$B89B,0,$BB70,$BB5F,$8003,0,$8006,$B89E,$8009

; Gfx_LoadStream : HL = flux, sa banque en page 2, DE = adresse VRAM. La sortie sert elle-meme de fenetre de 2 Ko.
; Un stage a deja ses tuiles converties : il n'y a que la fenetre du jeu a effacer, comme le fait l'original.
sc_flux:
        ld   a,(SCENE)
        or   a
        jp   z,fx_9
        call seg_decor
        ld   a,d
        and  $3F
        ld   d,a
        push hl
        ld   hl,M4EC_TILES
        add  hl,de
        ex   de,hl
        pop  hl
        ld   (SC_DEB),de
        ld   c,(hl)
        inc  hl
        ld   b,(hl)
        inc  hl
        push hl
        add  hl,bc
        ld   (SC_FIN),hl
        pop  hl
fx_1:   ld   bc,(SC_FIN)
        ld   a,l
        sub  c
        ld   a,h
        sbc  a,b
        jp   nc,fx_8
        ld   a,(hl)
        inc  hl
        bit  7,a
        jr   z,fx_4
        bit  6,a
        jr   nz,fx_2
        and  $3F                        ; octets tels quels
        inc  a
        ld   c,a
        ld   b,0
        ldir
        jr   fx_1
fx_2:   push af                         ; motif de 1 a 4 octets, repete
        rrca
        rrca
        rrca
        and  3
        inc  a
        ld   (SC_LON),a
        pop  af
        bit  5,a
        jr   z,fx_3
        and  7
        ld   b,a
        ld   c,(hl)
        inc  hl
        jr   fx_5
fx_3:   and  7
        ld   c,a
        ld   b,0
fx_5:   inc  bc                         ; repetitions - 1
        push bc
        ld   a,(SC_LON)
        ld   c,a
        ld   b,0
        push de
        ldir
        ex   (sp),hl                    ; HL = debut du motif pose, pile = suite du flux
        pop  bc
        ex   (sp),hl                    ; HL = repetitions - 1, pile = debut
        push bc
        ld   b,h
        ld   c,l
        ld   a,(SC_LON)
fx_6:   dec  a
        jr   z,fx_7
        add  hl,bc
        jr   fx_6
fx_7:   ld   b,h
        ld   c,l
        pop  hl
        ex   (sp),hl
        ldir
        pop  hl
        jr   fx_1
fx_4:   push af                         ; copie : 11 bits de distance, 4 de longueur
        and  $70
        rrca
        rrca
        rrca
        rrca
        ld   b,a
        pop  af
        add  a,a
        add  a,a
        add  a,a
        add  a,a
        ld   c,a
        ld   a,(hl)
        rrca
        rrca
        rrca
        rrca
        and  15
        or   c
        ld   c,a
        or   b
        jr   nz,fx_10
        ld   b,8                        ; distance 0 : un tour de fenetre
fx_10:  ld   a,(hl)
        inc  hl
        and  15
        add  a,2
        push hl
fx_11:  ld   h,d                        ; HL = DE - BC, zero avant le debut
        ld   l,e
        or   a
        sbc  hl,bc
        ld   (SC_LON),a
        jr   c,fx_12
        ld   a,b                        ; cas courant : tout est deja la, d'un seul tenant
        or   a
        jr   nz,fx_17
        ld   a,(SC_LON)
        dec  a
        cp   c
        jr   nc,fx_12
fx_17:  push de
        ld   de,(SC_DEB)
        ld   a,l
        sub  e
        ld   a,h
        sbc  a,d
        pop  de
        jr   c,fx_12
        ld   a,(SC_LON)
        ld   c,a
        ld   b,0
        ldir
        pop  hl
        jp   fx_1
fx_12:  push de
        ld   de,(SC_DEB)
        ld   a,h
        cp   $80                        ; negatif
        jr   nc,fx_13
        ld   a,l
        sub  e
        ld   a,h
        sbc  a,d
        jr   nc,fx_14
fx_13:  xor  a
        jr   fx_15
fx_14:  ld   a,(hl)
fx_15:  pop  de
        ld   (de),a
        inc  hl
        inc  de
        dec  bc                         ; motif plus long que la distance : la suite vient du tour d'avant
        ld   a,b
        or   c
        jr   nz,fx_16
        ld   bc,-2048
        add  hl,bc
        ld   bc,$7FFF
        ld   a,h
        cp   $C0
        jr   nc,fx_16
fx_16:  ld   a,(SC_LON)
        dec  a
        ld   (SC_LON),a
        jr   nz,fx_12
        pop  hl
        jp   fx_1
fx_8:   call seg_jeu
fx_9:   ld   hl,$D000
        ld   de,$D001
        ld   bc,$1F
        ld   (hl),0
        ldir
        ld   hl,$D000+$820
        ld   b,16
; Met a zero les B x 128 octets qui finissent avant HL, par la pile. Garde l'etat des interruptions. Chaque tour les
; coupe pendant 4 lignes : dans un stage, ou si la palette change en cours d'image, un LDIR les laisse passer
sc_vide:
        ld   a,(SCENE)
        or   a
        jr   z,sv_5
        ld   a,(m4ec_coupe)
        or   a
        jr   z,sv_6
sv_5:   ld   c,0                        ; BC = octets, HL = debut
        srl  b
        rr   c
        or   a
        sbc  hl,bc
        ld   d,h
        ld   e,l
        inc  de
        dec  bc
        ld   (hl),0
        ldir
        ret
sv_6:   ld   a,i
        ld   c,0
        jp   po,sv_1
        inc  c
sv_1:   ld   de,0
sv_2:   di
        ld   (SC_DEB),sp
        ld   sp,hl
        REPT 64
        push de
        ENDR
        ld   sp,(SC_DEB)
        bit  0,c
        jr   z,sv_3
        ei
sv_3:   ld   a,l
        sub  128
        ld   l,a
        jr   nc,sv_4
        dec  h
sv_4:   djnz sv_2
        ret

; Palette_Upload efface la VRAM : les noms par msx_vclear, les tuiles ici
sc_efface:
        call m4ec_tout
        call seg_decor
        ld   hl,M4EC_TILES+$3800
        ld   b,112
        call sc_vide
        jp   seg_jeu

        include "mode4_ecran.inc"
        align 256
        include "scenes.inc"            ; tools/mode4/ecrans.py : couleurs, m4ec_cartes
