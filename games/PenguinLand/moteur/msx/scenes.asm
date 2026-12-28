; Titre, presentation, scene d'attente, fin : le code SMS tourne tel quel, affiche par src/backend/msx2plus/mode4_ecran.inc.
; Banque B_SCENES, vue en $4000 a la place du moteur du niveau.
        section SCENES
        org $4000
        jp   sc_pas
        jp   sc_entrer

; Page 0 = SEG_DECOR (copie des tuiles)
sc_pas: call triche
        ld   a,(CREDIT)
        or   a
        jp   nz,credit
        ld   a,(V_R1)
        or   a
        ret  z                          ; ecran eteint : rien a dessiner
        ld   a,(V_R8)
        ld   (m4ec_x),a
        ld   a,(V_R9)
        cp   240                        ; 208 a 223, que vctrl a decales
        jr   c,sp_1
        sub  32
sp_1:   ld   (m4ec_y),a
        call sc_sprites
        ld   hl,PALETTE                 ; nouvelles couleurs : nouvel ecran
        call me_cle
        ld   hl,(SC_CLE)
        or   a
        sbc  hl,de
        ld   (SC_CLE),de
        jr   nz,sp_3
        ld   a,(SC_VU)                  ; ecran rallume : tout redessiner seulement si des motifs ont change
        or   a
        jr   nz,sp_4
        ld   a,(M4EC_NEUF)
        or   a
        jr   z,sp_4
sp_3:   ld   a,1
        ld   (SC_VU),a
        dec  a
        ld   (M4EC_NEUF),a
        ld   hl,PALETTE
        push hl
        call m4ec_montre
        pop  hl
        call m4ec_allume
        ld   hl,PALETTE
        call m4ec_montre
        xor  a
        ld   (DUS),a
        ld   hl,(PAS)
        ld   (VU),hl
        ret
sp_4:   ld   a,1
        ld   (SC_VU),a
        ld   a,(DUS)                    ; en retard : on saute des dessins, jamais du temps
        cp   2
        jr   c,sp_5
        ld   a,(SC_SAUTS)
        inc  a
        cp   8
        jr   nc,sp_5
        ld   (SC_SAUTS),a
        ret
sp_5:   xor  a
        ld   (SC_SAUTS),a
        call m4ec_dessine
        ld   hl,PALETTE
        call m4ec_montre
        ld   hl,(PAS)
        ld   (VU),hl
        ret

; Table des sprites du jeu -> M4EC_SAT. Le jeu pose ses objets du premier au dernier, puis du dernier au premier a l'image
; suivante, pour partager le clignotement. Ici l'ordre est rendu constant : seuls les sprites qui bougent sont redessines.
sc_sprites:
        ld   a,(SPRITE_ORDRE)
        or   a
        jr   z,ss_dir
        call seg_jeu                    ; les dessins du jeu sont en page 0
        ld   a,(SPRITE_N)
        ld   c,a                        ; C = fin des sprites de l'objet en cours, dans la table du jeu
        ld   b,22
        ld   hl,OBJETS
        ld   de,M4EC_SAT
ss_1:   push hl
        ld   a,(hl)
        inc  l
        ld   h,(hl)
        ld   l,a
        ld   a,h
        or   a
        jr   z,ss_4                     ; case vide
        cp   3
        jr   nc,ss_2
        ld   hl,DESSIN_PINGOUIN
        dec  a
        jr   z,ss_2
        ld   hl,DESSIN_OEUF
ss_2:   ld   a,c
        sub  (hl)
        jr   c,ss_err
        push bc
        ld   b,(hl)
        ld   c,a
        push bc
ss_3:   ld   l,c                        ; y, puis x et tuile
        ld   h,SPRITE_Y/256
        ld   a,(hl)
        ld   (de),a
        ld   a,c
        add  a,a
        add  a,SPRITE_XN & 255
        ld   l,a
        push de
        ld   a,e
        add  a,a
        add  a,64
        ld   e,a
        ld   a,(hl)
        ld   (de),a
        inc  l
        inc  e
        ld   a,(hl)
        ld   (de),a
        pop  de
        inc  c
        inc  e
        djnz ss_3
        pop  hl                         ; L = debut de cet objet
        pop  bc
        ld   c,l
ss_4:   pop  hl
        ld   a,l
        add  a,4
        ld   l,a
        djnz ss_1
        call seg_decor
        ld   a,c                        ; tout y est ?
        or   a
        jr   nz,ss_dir
        bit  6,e
        ret  nz
        ld   a,$D0
        ld   (de),a
        ld   a,(SPRITE_Y)
        cp   $D0
        ret  nz
        ld   (M4EC_SAT),a
        ret
ss_err: pop  hl
        call seg_decor
ss_dir: ld   hl,SPRITE_Y
        ld   de,M4EC_SAT
        ld   bc,64
        ldir
        ld   hl,SPRITE_XN
        ld   bc,128
        ldir
        ret

; Le niveau laisse la place a un ecran fixe. Interruptions coupees
sc_entrer:
        ld   hl,M4EC_RAM+$B00
        ld   b,$B00/128
        call vide_rapide
        xor  a
        ld   (SC_VU),a
        ld   (V_R8),a
        ld   hl,0
        ld   (SC_CLE),hl
        ld   hl,M4EC_SAT
        ld   de,M4EC_SAT+1
        ld   bc,63
        ld   (hl),$E0
        ldir
        inc  a
        ld   (SCENE),a
        ld   (M4EC_NEUF),a
        call m4ec_on
        di
        ret

        include "ajouts.inc"
        include "mode4_ecran.inc"
        include "vide_rapide.inc"
        align 256
        include "scenes.inc"            ; tools/mode4/ecrans.py : couleurs, m4ec_cartes
