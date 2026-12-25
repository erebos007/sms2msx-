; Attente d'image du jeu SMS et allumage de l'ecran : le moment ou le moteur travaille.
; Le jeu appelle msx_wfc a la place de sa boucle d'attente, HL = son drapeau, A = 0 au retour. Tous ses registres sont
; gardes : la pile du moteur est PILE, celle du jeu est rendue.
; A definir : SPS (2 octets), PILE, SCENE, B_MOTEUR, B_SCENES, B_SMS1 (banque physique de la banque SMS 1) ; et, a la
; meme adresse dans les banques B_MOTEUR et B_SCENES, la routine pas (A = valeur du drapeau) ; charger : prepare la
; partie en cours, retenue = pas de donnees ; msx_fin.
; Facultatif : SCENE_VUE (1 octet), remis a 0 quand un ecran fixe est rallume ; utile si le jeu l'eteint et le rallume
; entre deux attentes.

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
IFDEF SCENE_VUE
        jr   z,al_1
        xor  a
        ld   (SCENE_VUE),a
        ret
al_1:
ELSE
        ret  nz
ENDIF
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
