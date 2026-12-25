; Defilement horizontal sur V9938 (MSX2), qui n'a ni R#25, ni R#26, ni R#27. ASM Z80 (z88dk-z80asm), sans appel BIOS,
; sans rien de propre a un jeu. S'utilise avec mode4_bg.inc, qui reconnait la puce : sur V9958, rien ne change.
;
; Avant inclusion des fichiers mode4, definir :
;   M4PAG_RAM    64 octets de RAM exclusifs, visibles pendant l'interruption
;   M4PAG_Q      256 octets de RAM exclusifs, adresse multiple de 256, visibles pendant l'interruption
;   M4PAG_CQ     256 octets de RAM exclusifs, de meme
;   M4PAG_BUF    3072 octets de RAM exclusifs, adresse multiple de 1024 ; inutiles pendant l'interruption
; puis, avant m4bg_load : m4pag_on = 1 si m4pag_38 = 1 et si le decor de l'ecran defile en largeur, 0 sinon (salle fixe : la
; page 0 est montree telle quelle, et mode4_mob.inc reste utilisable).
; A chaque image :
;   m4pag_cam    B       camera qui sera donnee a m4bg_scroll ; a appeler avant tout objet
; et dans l'interruption, une fois la musique servie, interruptions coupees :
;   m4pag_vite           en tete : rend Z si c'etait une interruption de ligne sous le HUD, deja servie ; il n'y a plus qu'a sortir
;   m4pag_fin            relance une copie pendant le bord de l'ecran
;
; Principe. La page 0 reste l'anneau de 256 x 256 ou travaillent colonnes, objets fixes et tuiles animees. On montre les
; pages 2 et 3 : la page montree est decalee de -7 a +8 pixels par R#18, l'autre est preparee 16 pixels plus loin.
; Seules les bandes qui changent sont recopiees : a l'arrivee d'une colonne, chaque bloc de 16 pixels recoit la liste des
; bandes qui different du bloc situe 32 pixels a gauche, soit l'ecart entre deux versions de la meme page. Le HUD est montre depuis la page 0, sans decalage ; R#2 et R#18 changent a la ligne 16.
; L'image visible fait 240 pixels, de 8 a 247 : le reste de la page est mis a la couleur du bord, et suit R#18.
; Tuiles animees : elles avancent d'une phase a chaque page neuve ; decor arrete, une page neuve est faite expres.
;
; Les copies attendent dans une file (M4PAG_Q) ; l'interruption de ligne lance la suivante quand la precedente doit etre
; finie : le Z80 n'a pas a scruter le VDP. Les colonnes entrantes passent par une file a elles (M4PAG_CQ), en quelques
; morceaux deja dessines ailleurs dans l'anneau plutot que cellule par cellule (m4pag_morc).
; Page en retard : la plus proche reste montree, au bout de sa course ; decor et objets restent justes entre eux.
;
; R#18 ne doit jamais changer pendant une commande du VDP (la VRAM serait abimee) : l'interruption attend la fin de la
; copie, et rien n'est lance entre le VBlank et la ligne 16, sauf de quoi finir avant.
; Limites : registre 9 SMS a 0 au chargement ; 253 cellules par ecran.

defc m4pag_on    = M4PAG_RAM            ; 1 = pages en service
defc m4pag_38    = M4PAG_RAM+1          ; 1 = V9938
defc m4pag_front = M4PAG_RAM+2          ; page montree, 0 ou 1
defc m4pag_haut  = M4PAG_RAM+3          ; 1 = du VBlank a la ligne 16
defc m4pag_lock  = M4PAG_RAM+4          ; 1 = commande en cours d'ecriture
defc m4pag_px    = M4PAG_RAM+6          ; x de l'anneau au bord gauche de chaque page
defc m4pag_ok    = M4PAG_RAM+8          ; 1 = page complete
defc m4pag_l     = M4PAG_RAM+10         ; largeur du masque gauche, 0 a 14 ; le droit fait 16 moins cela
defc m4pag_need  = M4PAG_RAM+12         ; page demandee
defc m4pag_nl    = M4PAG_RAM+13         ; son masque
defc m4pag_sn    = M4PAG_RAM+14         ; a ajouter au x des sprites
defc m4pag_n18   = M4PAG_RAM+15         ; R#18 demande
defc m4pag_r2    = M4PAG_RAM+16         ; R#2 et R#18 affiches
defc m4pag_r18   = M4PAG_RAM+17
defc m4pag_dir   = M4PAG_RAM+18         ; 16 ou -16
defc m4pag_x     = M4PAG_RAM+19         ; camera
defc m4pag_still = M4PAG_RAM+20         ; images depuis son dernier mouvement
defc m4pag_job   = M4PAG_RAM+21         ; 0 repos, 1 et 2 balayage, 3 a 6 bords, 7 fini
defc m4pag_jp    = M4PAG_RAM+22         ; page en travaux
defc m4pag_jx    = M4PAG_RAM+23
defc m4pag_c     = M4PAG_RAM+25         ; bloc suivant de la page, 1 a 14, et sens de la marche
defc m4pag_cg    = M4PAG_RAM+26
defc m4pag_mod   = M4PAG_RAM+27         ; 0 = page decalee de 32 pixels vers la droite, 1 = vers la gauche, 2 = tout recopier
defc m4pag_seq   = M4PAG_RAM+28         ; numero de la page en travaux
defc m4pag_neuf  = M4PAG_RAM+30         ; 1 = la page cachee est plus recente
defc m4pag_eau   = M4PAG_RAM+31         ; 1 = tuiles animees changees
defc m4pag_rsx   = M4PAG_RAM+32         ; rectangle en cours : source, ligne, destination, largeur, lignes restantes
defc m4pag_ry    = M4PAG_RAM+33
defc m4pag_rdx   = M4PAG_RAM+34
defc m4pag_rnx   = M4PAG_RAM+35
defc m4pag_rh    = M4PAG_RAM+36
defc m4pag_rc    = M4PAG_RAM+38         ; $D0 copie, $C0 remplissage
defc m4pag_qw    = M4PAG_RAM+39         ; file : ecriture, lecture
defc m4pag_qr    = M4PAG_RAM+40
defc m4pag_want  = M4PAG_RAM+41         ; page qui convient a la camera
defc m4pag_lig   = M4PAG_RAM+42         ; ligne de la derniere interruption
; File : SX, Y, DX, NX, NY, page, commande (0 : page finie, son numero en SX), duree de 4 lignes de
; haut, en lignes d'ecran. Le lancement coupe un rectangle trop long pour le temps qui reste (NY et Y avancent alors dans la file).
defc M4PAG_QMAX  = 10*8
defc m4pag_w     = M4PAG_RAM+54         ; nombre de bandes + 1
defc m4pag_el    = M4PAG_RAM+55         ; masque gauche de la page en travaux
defc m4pag_edge  = M4PAG_RAM+56         ; couleur du bord, sur deux pixels
defc m4pag_w0    = M4PAG_RAM+46
defc m4pag_att   = M4PAG_RAM+47         ; seconde copie de bord, remise a plus tard : a faire, x, x de l'anneau, page, largeur, commande
defc m4pag_mp    = M4PAG_RAM+44         ; premieres commandes du bloc precedent, dans la file
defc m4pag_ani   = M4PAG_RAM+60         ; 1 = le decor a des tuiles animees
defc m4pag_vus   = M4PAG_RAM+58         ; 16 bits : pages montrees, pour les mesures

; Contenu de l'anneau : 32 colonnes de 32 octets, un numero de cellule par rangee, $FF = toujours a recopier (objet
; fixe, tuile animee). Puis, par bloc de deux colonnes, ses bandes : nombre + 1 (0 = inconnu), puis (rangee, hauteur) :
; ce qui differe du bloc situe 32 pixels a gauche. Une page est redessinee deux crans apres : seules ces bandes changent.
defc m4pag_list  = M4PAG_BUF+$0400
; File des colonnes, 8 octets par morceau : SX, SY, page source, DX, DY, NY, rien, 1 = dernier de sa colonne. Elle passe avant
; l'autre. Un morceau : des cellules deja dessinees ailleurs dans l'anneau, sur les memes rangees, ou une cellule de la page 1.

defc m4pag_cqw   = M4PAG_RAM+62         ; ecriture, lecture
defc m4pag_cqr   = M4PAG_RAM+63
defc m4pag_cdx   = M4PAG_BUF+$0500
defc m4pag_bs    = M4PAG_BUF+$0501
defc m4pag_cur   = M4PAG_RAM+43         ; camera du pas en cours, donnee par le jeu avant m4bg_column
defc M4PAG_H     = M4BG_COLN*8
defc M4PAG_Y     = M4BG_COL0*8
; Ecart, en pixels, au-dela duquel une page ne vaut plus la peine d'etre montree
defc M4PAG_LOIN  = 40
; Duree d'une commande, au plus, en lignes d'ecran
IFNDEF M4PAG_VB
defc M4PAG_VB    = 125                  ; lancee au VBlank ; 60 en NTSC
ENDIF
defc M4PAG_IM    = 110                  ; dans l'image

; ---------------------------------------------------------------- mise en route
; S#1 : numero de la puce. Appele par m4bg_init.
m4pag_puce:
        ld   a,1
        out  ($99),a
        ld   a,$8F
        out  ($99),a
        in   a,($99)
        and  $3E
        ld   b,1
        jr   z,m4pag_u1
        dec  b
m4pag_u1:
        xor  a
        out  ($99),a
        ld   a,$8F
        out  ($99),a
        ld   a,b
        ld   (m4pag_38),a
        xor  a
        ld   (m4pag_on),a
        ld   (m4pag_haut),a
        ld   (m4pag_sn),a
        ret

; Fin de m4bg_load, l'anneau dessine : pages noires, tout reste a faire.
m4pag_load:
        ld   hl,m4pag_front
        ld   de,m4pag_front+1
        ld   bc,57
        ld   (hl),0
        ldir
        ld   a,(m4pag_on)
        or   a
        jr   nz,m4pag_ld1
        ld   a,(m4pag_38)               ; decor fixe apres un decor par pages : revenir a la page 0, sans decalage
        or   a
        ret  z
        ld   b,$1F
        ld   a,2
        call m4bg_wreg
        ld   b,0
        ld   a,18
        jp   m4bg_wreg
m4pag_ld1:
        ld   a,(M4BG_EDGE)
        and  15
        ld   b,a
        add  a,a
        add  a,a
        add  a,a
        add  a,a
        or   b
        ld   (m4pag_edge),a
        ld   a,16
        ld   (m4pag_dir),a
        ld   a,$5F
        ld   (m4pag_r2),a
        ld   a,(M4BG_X)
        ld   (m4pag_cur),a
        ld   hl,M4PAG_BUF               ; les rangees inutiles ne ressemblent a rien : m4pag_morc s'y arrete
        ld   de,M4PAG_BUF+1
        ld   bc,$03FF
        ld   (hl),$FF
        ldir
        ld   hl,0
        ld   (m4pag_cqw),hl
        xor  a
m4pag_o1:
        push af
        ld   d,0
        ld   e,M4BG_COLN
        call m4pag_noms
        pop  af
        push af
        call m4pag_ff
        pop  af
        inc  a
        cp   32
        jr   nz,m4pag_o1
        call m4pag_tout
        xor  a
        ld   hl,m4bg_cmd                ; pages 2 et 3 : HMMV de 256 x 512
        ld   de,m4bg_cmd+1
        ld   bc,14
        ld   (hl),a
        ldir
        ld   a,2
        ld   (m4bg_cmd+7),a
        dec  a
        ld   (m4bg_cmd+9),a
        inc  a
        ld   (m4bg_cmd+11),a
        ld   a,(m4pag_edge)
        ld   (m4bg_cmd+12),a
        ld   a,$C0
        ld   (m4bg_cmd+14),a
        call m4bg_copy
        call m4bg_wait
        xor  a                          ; m4bg_cmd tel que m4bg_draw le laisse au HUD
        ld   (m4bg_cmd+7),a
        ld   (m4bg_cmd+9),a
        ld   (m4bg_cmd+11),a
        ld   (m4bg_cmd+12),a
        inc  a
        ld   (m4bg_cmd+3),a
        ld   a,8
        ld   (m4bg_cmd+8),a
        ld   (m4bg_cmd+10),a
        ld   a,$D0
        ld   (m4bg_cmd+14),a
        ret

; ---------------------------------------------------------------- camera
; x0 = (B + 8) & $F0, s = x0 - B, de -7 a 8 : place de la page a l'ecran.
m4pag_cam:
        ld   a,(m4pag_on)
        or   a
        ret  z
        xor  a
        ld   (m4bg_dirty),a
        ld   hl,m4pag_x
        ld   a,b
        sub  (hl)
        ld   (hl),b
        inc  hl                         ; m4pag_still
        jr   nz,m4pag_a1
        inc  (hl)
        jr   nz,m4pag_a2
        dec  (hl)
        jr   m4pag_a2
m4pag_a1:
        ld   (hl),0
        rla
        ld   a,16
        jr   nc,m4pag_a3
        ld   a,-16
m4pag_a3:
        ld   (m4pag_dir),a
m4pag_a2:
        ld   a,b
        add  a,8
        and  $F0
        ld   (m4pag_want),a
; Page a montrer : la plus proche. Rend Z, ou NZ si aucune n'est complete.
m4pag_vis:
        ld   a,(m4pag_front)
        ld   e,a
        ld   a,(m4pag_neuf)             ; a egalite, la plus recente
        xor  e
        ld   e,a
        call m4pag_loin
        ld   d,a
        push de
        ld   a,e
        xor  1
        ld   e,a
        call m4pag_loin
        ld   b,e
        pop  de
        cp   d
        jr   nc,m4pag_a4
        ld   d,a
        ld   e,b
m4pag_a4:
        ld   a,d
        cp   M4PAG_LOIN
        jr   c,m4pag_a5
        or   1
        ret
m4pag_a5:
        ld   d,0
        ld   hl,m4pag_px
        add  hl,de
        ld   a,(hl)
        ld   (m4pag_need),a
        ld   b,a
        ld   a,(m4pag_x)
        sub  b
        ld   (m4pag_sn),a
        jp   m,m4pag_a6
        cp   8
        jr   c,m4pag_a7
        ld   a,7
        jr   m4pag_a7
m4pag_a6:
        cp   -8
        jr   nc,m4pag_a7
        ld   a,-8
m4pag_a7:
        ld   b,a
        and  15
        ld   (m4pag_n18),a
        ld   a,b
        add  a,8
        and  $FE
        ld   (m4pag_nl),a
        xor  a
        ret

; A = pixels de trop entre la camera et ce que la page E peut montrer ; 255 si elle n'est pas complete. D detruit.
m4pag_loin:
        ld   d,0
        ld   hl,m4pag_ok
        add  hl,de
        ld   a,(hl)
        dec  a
        ret  nz
m4pag_loin2:
        dec  hl
        dec  hl
        ld   a,(m4pag_x)
        sub  (hl)
        jp   m,m4pag_a8
        sub  7
        ret  nc
        xor  a
        ret
m4pag_a8:
        neg
        sub  8
        ret  nc
        xor  a
        ret

; ---------------------------------------------------------------- acces au VDP
; C = $8F. Rend Z si une commande peut partir : m4pag_lock est alors pose. Detruit A et B.
m4pag_ask:
        ld   a,2
        di
        out  ($99),a
        ld   a,c
        out  ($99),a
        in   a,($99)
        ld   b,a
        xor  a
        out  ($99),a
        ld   a,c
        out  ($99),a
        bit  0,b
        jr   nz,m4pag_k9
        ld   a,(m4pag_haut)
        or   a
        jr   z,m4pag_k1
        bit  6,b                        ; image commencee : attendre la ligne 16
        jr   z,m4pag_k8
m4pag_k1:
        ld   a,1
        ld   (m4pag_lock),a
        ei
        xor  a
        ret
m4pag_k8:
        inc  a
m4pag_k9:
        ei
        ret

; ---------------------------------------------------------------- la page demandee est-elle prete ?
; Rend Z, A = 0 et E = son numero.
m4pag_pret:
        ld   a,(m4pag_front)
        ld   e,a
        ld   a,(m4pag_neuf)
        or   a
        jr   z,m4pag_t1
        ld   a,e
        xor  1
        ld   e,a
m4pag_t1:
        call m4pag_t2
        ret  z
        ld   a,e
        xor  1
        ld   e,a
        call m4pag_t2
        ret  z
m4pag_perdu:
        xor  a                          ; reprise entre-temps : l'image demandee n'existe plus
        ld   (m4bg_dirty),a
        inc  a
        ret
m4pag_t2:
        ld   d,0
        ld   hl,m4pag_ok
        add  hl,de
        ld   a,(hl)
        dec  a
        ret  nz
        dec  hl
        dec  hl
        ld   a,(m4pag_need)
        cp   (hl)
        ret  nz
        xor  a
        ret

; ---------------------------------------------------------------- VBlank
; L'image prete devient l'image affichee ; E = sa page.
m4pag_show:
        ld   a,(m4pag_front)
        cp   e
        jr   z,m4pag_h1
        ld   a,e
        ld   (m4pag_front),a
        xor  a
        ld   (m4pag_neuf),a
        ld   hl,(m4pag_vus)
        inc  hl
        ld   (m4pag_vus),hl
        ld   a,e
m4pag_h1:
        rrca
        rrca
        rrca
        or   $5F
        ld   (m4pag_r2),a
        ld   a,(m4pag_n18)
        ld   (m4pag_r18),a
        ret

; A = 1 : le HUD est separe ; 0 : pas de HUD a l'ecran. Fin de m4bg_vblank.
m4pag_vb:
        ld   (m4pag_haut),a
        ld   c,$99
        call m4pag_ce
        ld   a,(m4pag_haut)
        or   a
        ld   b,$1F
        ld   d,0
        jr   nz,m4pag_v1
        ld   a,(m4pag_r2)
        ld   b,a
        ld   a,(m4pag_r18)
        ld   d,a
m4pag_v1:
        ld   a,2
        call m4bg_wreg
        ld   b,d
        ld   a,18
        call m4bg_wreg
; Bords : la page montree suit R#18.
        ld   a,(m4pag_lock)             ; une commande est a moitie ecrite : a l'image suivante
        or   a
        ret  nz
        call m4pag_marge
        ld   a,(m4pag_haut)
        or   a
        ret  z
        ld   a,(m4pag_att)              ; le VDP est pris par un bord, et l'autre suivra
        or   a
        ret  nz
        ld   c,$99
        call m4pag_ce
        ld   b,M4PAG_VB
        jp   m4pag_go
m4pag_marge:
        call m4pag_reste
        ld   a,(m4pag_front)
        ld   e,a
        ld   d,0
        ld   hl,m4pag_ok
        add  hl,de
        ld   a,(hl)
        or   a
        ret  z
        ld   hl,m4pag_px
        add  hl,de
        ld   b,(hl)                     ; B = x de l'anneau
        ld   hl,m4pag_l
        add  hl,de
        ld   a,(m4pag_r18)              ; masque voulu : 8 - s, pair
        add  a,8
        and  15
        and  $FE
        ld   c,(hl)
        sub  c
        ret  z
        jr   c,m4pag_v3
        cp   8                          ; 8 pixels au plus a la fois
        jr   c,m4pag_v2
        ld   a,8
m4pag_v2:
        ld   d,a                        ; de plus en plus a gauche : noir en C, decor en 240 + C
        add  a,c
        ld   (hl),a
        push bc
        push de
        ld   a,c
        call m4pag_noir
        pop  de
        pop  bc
        ld   a,c
        add  a,240
        ld   c,a
        add  a,b
        ld   b,a
        ld   h,$D0
        jr   m4pag_v5
m4pag_v3:
        neg
        cp   8
        jr   c,m4pag_v4
        ld   a,8
m4pag_v4:
        ld   d,a
        ld   a,c
        sub  d
        ld   (hl),a
        ld   c,a
        push bc
        push de
        call m4pag_bord
        pop  de
        pop  bc
        ld   a,c
        add  a,240
        ld   c,a
        ld   h,$C0
; Le Z80 n'attend pas la premiere : la seconde partira apres la musique, ou au plus tard sous le HUD.
m4pag_v5:
        ld   a,1
        ld   (m4pag_att),a
        ld   (m4pag_att+1),bc           ; C = x, B = x de l'anneau
        ld   (m4pag_att+3),de
        ld   a,h
        ld   (m4pag_att+5),a
        ret
; La seconde copie, si elle attend encore. Rend Z s'il n'y en a pas. Interruptions coupees, m4pag_lock a 0.
m4pag_reste:
        ld   hl,m4pag_att
        ld   a,(hl)
        or   a
        ret  z
        ld   (hl),0
        ld   bc,(m4pag_att+1)
        ld   de,(m4pag_att+3)
        ld   a,(m4pag_att+5)
        ld   h,a
        call m4pag_b1
        or   1
        ret
; A = x, D = largeur, E = page
m4pag_noir:
        ld   c,a
        ld   h,$C0
        jr   m4pag_b1
; A = x, B = x de l'anneau au bord de la page
m4pag_bord:
        ld   c,a
        add  a,b
        ld   b,a
        ld   h,$D0
m4pag_b1:
        push bc
        ld   c,$99
        call m4pag_ce
        ld   a,32
        out  ($99),a
        ld   a,$91
        out  ($99),a
        pop  bc
        ld   l,c
        ld   c,$9B
        out  (c),b                      ; SX
        xor  a
        out  ($9B),a
        ld   a,M4PAG_Y
        out  ($9B),a
        xor  a
        out  ($9B),a
        out  (c),l                      ; DX
        out  ($9B),a
        ld   a,M4PAG_Y
        out  ($9B),a
        ld   a,e
        add  a,2
        out  ($9B),a
        out  (c),d                      ; NX
        xor  a
        out  ($9B),a
        ld   a,M4PAG_H
        out  ($9B),a
        xor  a
        out  ($9B),a
        ld   a,(m4pag_edge)
        out  ($9B),a
        xor  a
        out  ($9B),a
        out  (c),h
        ret

; Attend la fin de la commande, interruptions coupees. C = $99. Detruit A.
m4pag_ce:
        ld   a,2
        out  ($99),a
        ld   a,$8F
        out  ($99),a
m4pag_e1:
        in   a,($99)
        rra
        jr   c,m4pag_e1
        xor  a
        out  ($99),a
        ld   a,$8F
        out  ($99),a
        ret

; Une copie de plus dans ce qui reste du bord de l'ecran.
m4pag_fin:
        ld   a,(m4pag_haut)
        ld   hl,m4pag_on
        and  (hl)
        ret  z
        ld   a,(m4pag_lock)
        or   a
        ret  nz
        ld   a,2
        out  ($99),a
        ld   a,$8F
        out  ($99),a
        in   a,($99)
        ld   b,a
        xor  a
        out  ($99),a
        ld   a,$8F
        out  ($99),a
        bit  0,b
        ret  nz
        bit  6,b
        ret  z
        push bc
        call m4pag_reste
        pop  bc
        ret  nz
        ld   b,M4PAG_VB/3
; Lance la premiere commande de la file, s'il y en a une. B = lignes d'ecran
; disponibles : un rectangle trop long est coupe. VDP libre, interruptions coupees. Rend A = sa duree, 0 si rien n'est parti.
m4pag_go:
        ld   hl,(m4pag_cqw)             ; un morceau de colonne attend : lui d'abord, les pages la recopieront
        ld   a,h
        cp   l
        jp   nz,m4pag_goc
        call m4pag_marque
        ld   a,0
        ret  z
        ld   a,b
        ld   (m4pag_w0),a
        ld   a,l                        ; combien de fois 4 lignes ?
        add  a,4
        ld   l,a
        ld   e,(hl)                     ; E = lignes du rectangle
        add  a,3
        ld   l,a
        ld   d,(hl)                     ; D = duree de 4 lignes
        ld   a,d                        ; 16 ou 32 pixels de large, presque toujours : duree 3/4 ou 3/2 de sa hauteur
        cp   3
        jr   z,m4pag_z9
        cp   6
        jr   nz,m4pag_za
m4pag_z9:
        ld   a,e
        rrca
        rrca
        and  63
        ld   c,a
        ld   a,e
        sub  c
        bit  0,d
        jr   nz,m4pag_zb
        add  a,a
        jr   c,m4pag_za
m4pag_zb:
        ld   c,a
        ld   a,b
        sub  c
        jr   c,m4pag_za
        ld   c,e                        ; il tient en entier
        ld   e,0
        jr   m4pag_z3
m4pag_za:
        ld   c,0
        ld   a,d                        ; par 16 lignes d'abord
        add  a,a
        add  a,a
        ld   d,a
        ld   a,e
        sub  16
        jr   c,m4pag_z6
        ld   e,a
        ld   a,b
m4pag_z5:
        sub  d
        jr   c,m4pag_z7
        ld   b,a
        ld   a,c
        add  a,16
        ld   c,a
        ld   a,e
        sub  16
        ld   e,a
        ld   a,b
        jr   nc,m4pag_z5
m4pag_z7:
        ld   a,e
m4pag_z6:
        add  a,16
        ld   e,a
        srl  d
        srl  d
        or   a
        ld   a,b
        jr   z,m4pag_z3
m4pag_z1:
        sub  d
        jr   c,m4pag_z2
        inc  c
        inc  c
        inc  c
        inc  c
        dec  e
        dec  e
        dec  e
        dec  e
        jr   nz,m4pag_z1
        jr   m4pag_z3
m4pag_z2:
        add  a,d
m4pag_z3:
        ld   b,a
        ld   a,(m4pag_w0)
        sub  b
        ld   d,a                        ; D = duree
        ld   a,c
        or   a
        ret  z
        push de
        ld   a,l
        sub  7
        ld   l,a
        ld   b,c
        ld   a,32
        out  ($99),a
        ld   a,$91
        out  ($99),a
        ld   a,(hl)                     ; SX
        out  ($9B),a
        xor  a
        out  ($9B),a
        inc  l
        ld   c,(hl)
        ld   a,c                        ; SY
        out  ($9B),a
        add  a,b
        ld   (hl),a                     ; la suite du rectangle, s'il en reste
        xor  a
        out  ($9B),a
        inc  l
        ld   a,(hl)                     ; DX
        out  ($9B),a
        xor  a
        out  ($9B),a
        ld   a,c                        ; DY
        out  ($9B),a
        inc  l
        ld   d,(hl)                     ; D = NX
        inc  l
        ld   (hl),e
        inc  l
        ld   a,(hl)
        out  ($9B),a
        ld   a,d                        ; NX
        out  ($9B),a
        xor  a
        out  ($9B),a
        ld   a,b                        ; NY
        out  ($9B),a
        xor  a
        out  ($9B),a
        inc  l
        ld   a,(m4pag_edge)
        out  ($9B),a
        xor  a
        out  ($9B),a
        ld   a,(hl)                     ; commande
        out  ($9B),a
        ld   a,e
        or   a
        jr   nz,m4pag_z4
        inc  l
        inc  l
        ld   a,l
        ld   (m4pag_qr),a
        call m4pag_marque               ; ensuite, la fin d'une page ?
m4pag_z4:
        pop  af
        add  a,2
        ret

; Morceau de colonne en A dans sa file ; B, et le resultat, comme m4pag_go. 8 pixels de large : 2 lignes par ligne d'ecran.
m4pag_goc:
        ld   l,a
IFDEF M4FIX_RAM
        ld   a,(m4fix_seq)              ; tranche d'objet en cours : elle passe avant la colonne
        or   a
        ld   a,0
        ret  nz
ENDIF
        ld   a,b
        and  $7E
        add  a,a
        ret  z
        ld   d,a
        ld   h,M4PAG_CQ/256
        ld   a,l
        add  a,5
        ld   l,a
        ld   a,(hl)
        sub  d
        jr   nc,m4pag_gc1
        ld   d,(hl)
        xor  a
m4pag_gc1:
        ld   (hl),a                     ; reste
        ld   e,a
        ld   a,l
        sub  5
        ld   l,a
        ld   a,32
        out  ($99),a
        ld   a,$91
        out  ($99),a
        ld   c,$9B
        outi                            ; SX
        xor  a
        out  ($9B),a
        ld   a,(hl)                     ; SY
        out  ($9B),a
        add  a,d
        ld   (hl),a
        inc  l
        outi                            ; sa page
        nop
        outi                            ; DX
        xor  a
        out  ($9B),a
        ld   a,(hl)                     ; DY
        out  ($9B),a
        add  a,d
        ld   (hl),a
        xor  a
        out  ($9B),a
        ld   a,8                        ; NX
        out  ($9B),a
        xor  a
        out  ($9B),a
        ld   a,d                        ; NY
        out  ($9B),a
        xor  a
        out  ($9B),a
        nop
        out  ($9B),a
        nop
        out  ($9B),a
        ld   a,$D0
        out  ($9B),a
        ld   a,e
        or   a
        jr   nz,m4pag_gc2
        inc  l
        inc  l
        inc  l
        ld   a,(hl)
        inc  l
        ld   e,a
        ld   a,l
        ld   (m4pag_cqr),a
        dec  e
        jr   nz,m4pag_gc2
        ld   hl,m4bg_qn                 ; colonne finie, a cette copie pres
        dec  (hl)
m4pag_gc2:
        ld   a,d
        srl  a
        add  a,2
        ret

; Consomme les marques de fin de page en tete de file. Rend Z si la file est vide, sinon L = prochaine commande.
m4pag_marque:
        ld   hl,(m4pag_qw)
        ld   a,h
        cp   l
        ret  z
        add  a,6
        ld   l,a
        ld   h,M4PAG_Q/256
        ld   a,(hl)
        or   a
        ld   a,l
        jr   nz,m4pag_z8
        add  a,2
        ld   (m4pag_qr),a
        ld   a,l
        sub  6
        ld   l,a
        ld   a,(m4pag_seq)
        cp   (hl)
        jr   nz,m4pag_marque            ; abandonnee depuis
        ld   a,(m4pag_jp)
        ld   e,a
        ld   d,0
        ld   hl,m4pag_l
        add  hl,de
        ld   a,(m4pag_el)
        ld   (hl),a
        ld   hl,m4pag_ok
        add  hl,de
        ld   a,1
        ld   (hl),a
        ld   (m4pag_neuf),a
        xor  a
        ld   (m4pag_job),a
        jr   m4pag_marque
m4pag_z8:
        sub  6
        ld   l,a
        or   1
        ret

; Interruption de ligne, sous le HUD : copie suivante, puis prochain rendez-vous. S#2 choisi.
m4pag_ras:
        ld   a,(m4pag_att)
        or   a
        jr   nz,m4pag_y7
m4pag_y8:
        ld   hl,(m4pag_cqw)
        ld   a,h
        cp   l
        jr   nz,m4pag_y9
        ld   hl,(m4pag_qw)
        ld   a,h
        cp   l
        ld   d,44
        jr   z,m4pag_y5                 ; files vides : m4pag_step lancera la premiere commande
m4pag_y9:
        ld   a,(m4pag_lock)
        or   a
        ld   d,10
        jr   nz,m4pag_y5
        in   a,($99)
        rra
        jr   c,m4pag_y5                 ; pas finie
        ld   a,(m4pag_lig)              ; finie avant le VBlank
        sub  188
        neg
        cp   M4PAG_IM
        jr   c,m4pag_y2
        ld   a,M4PAG_IM
m4pag_y2:
        ld   b,a
        call m4pag_go
        ld   d,a
        or   a
        jr   nz,m4pag_y5
        ld   d,30
m4pag_y5:
        ld   a,(m4pag_lig)
        add  a,d
        cp   188
        jr   c,m4pag_y6
        ld   a,250                      ; plus rien avant le VBlank
m4pag_y6:
        ld   (m4pag_lig),a
        out  ($99),a
        ld   a,$93
        out  ($99),a
        ret

m4pag_y7:
        ld   a,(m4pag_lock)             ; bord en retard
        or   a
        jr   nz,m4pag_y8
        call m4pag_reste
        ld   a,2
        out  ($99),a
        ld   a,$8F
        out  ($99),a
        ld   d,10
        jr   m4pag_y5

; A appeler en tete d'interruption, avant tout delai : les interruptions de ligne sous le HUD n'ont pas besoin de la mise
; au point de m4bg_line. Rend Z si tout est fait : ne pas lire S#0. Detruit AF, BC, DE et HL.
m4pag_vite:
        ld   a,(m4pag_haut)
        or   a
        ret  nz
        ld   a,(m4pag_on)
        dec  a
        ret  nz
        ld   a,(m4bg_lock)
        dec  a
        ret  nz
        inc  a                          ; S#1
        out  ($99),a
        ld   a,$8F
        out  ($99),a
        in   a,($99)
        rra
        jr   nc,m4pag_f1
        ld   a,2
        out  ($99),a
        ld   a,$8F
        out  ($99),a
        call m4pag_ras
        xor  a
        out  ($99),a
        ld   a,$8F
        out  ($99),a
        xor  a
        ret
m4pag_f1:
        xor  a
        out  ($99),a
        ld   a,$8F
        out  ($99),a
        or   a
        ret

; Fin du HUD, a la place de la suite de m4bg_line : memes instants, puis R#2 et R#18.
m4pag_line:
        ld   a,1                        ; S#1
        out  ($99),a
        ld   a,$8F
        out  ($99),a
        in   a,($99)
        rra
        jp   nc,m4bg_l9
        ld   a,2
        out  ($99),a
        ld   a,$8F
        out  ($99),a
        ld   a,(m4pag_on)
        ld   hl,m4pag_haut
        cp   (hl)
        jr   z,m4pag_l5
        call m4pag_ras
        jp   m4bg_l9
m4pag_l5:
        ld   a,(m4bg_swap)
        out  ($99),a
        ld   a,$90
        out  ($99),a
        ld   b,3
m4pag_la:
        djnz m4pag_la
m4pag_l4:
        in   a,($99)                    ; aucune commande pendant le changement de R#18
        rra
        jr   c,m4pag_l4
m4pag_l0:
        in   a,($99)
        and  $20
        jr   nz,m4pag_l0
m4pag_l1:
        in   a,($99)                    ; fin de la ligne 13
        and  $20
        jp   z,m4pag_l1
        ld   b,11
m4pag_l2:
        djnz m4pag_l2
        ld   hl,m4bg_palt
        ld   bc,$009A
        nop
        in   a,($99)                    ; fin de la ligne 14
        and  $20
        jr   nz,m4pag_l3
        ld   hl,m4bg_palt
        ld   hl,m4bg_palt
m4pag_l3:
        outi
        outi
        outi
        outi
        outi
        outi
        outi
        outi
        ld   a,(m4pag_on)
        or   a
        jp   z,m4bg_l9
        ld   a,(m4pag_r2)
        out  ($99),a
        ld   a,$82
        out  ($99),a
        ld   a,(m4pag_r18)
        out  ($99),a
        ld   a,$92
        out  ($99),a
        xor  a
        ld   (m4pag_haut),a
        ld   a,16
        ld   (m4pag_lig),a
        call m4pag_ras
        jp   m4bg_l9

; ---------------------------------------------------------------- travail de fond
; Appele par m4bg_rest, VDP libre et m4pag_lock pose. Rend Z quand il n'y a rien a faire.
m4pag_step:
        ld   a,(m4pag_haut)             ; bord de l'ecran : il reste au moins les lignes du HUD
        or   a
        ld   b,16
        jr   nz,m4pag_s4
        ld   a,(m4pag_lig)              ; bas de l'image : elle ne finirait pas avant le VBlank, qui l'attendrait
        cp   250
        jr   z,m4pag_s1
        ld   b,M4PAG_IM/2
m4pag_s4:
        di
        call m4pag_go
        ei
m4pag_s1:
        xor  a
        ld   (m4pag_lock),a
; Remplit la file, sans toucher au VDP : une commande de plus. Rend Z quand il n'y a rien a faire.
m4pag_next:
        ld   hl,(m4pag_qw)
        ld   a,l
        sub  h
        cp   M4PAG_QMAX
        jr   c,m4pag_s2
        or   a
        ret
m4pag_s2:
        call m4pag_choix
        ret  z
        ld   a,(m4pag_job)
        cp   8                          ; tout est dans la file
        jr   nz,m4pag_s3
        xor  a
        ret
m4pag_s3:
        cp   3
        jp   nc,m4pag_bords
        jp   m4pag_scan

; Ce qu'il faut faire maintenant : (jp, jx, jk). Rend Z si rien.
m4pag_choix:
        ld   a,(m4pag_want)
        ld   c,a
        ld   a,(m4pag_job)              ; page commencee, encore utile : la finir
        or   a
        jr   z,m4pag_c0
        ld   a,(m4pag_jx)
        cp   c
        jr   z,m4pag_c0a
        ld   a,(m4pag_still)            ; camera arretee : elle attendrait des colonnes qui ne viendront pas
        cp   6
        jr   nc,m4pag_c0
        ld   a,(m4pag_front)            ; tant qu'elle est au moins aussi pres que celle qu'on voit
        ld   e,a
        call m4pag_loin
        ld   b,a
        ld   a,(m4pag_jp)
        ld   e,a
        ld   d,0
        ld   hl,m4pag_ok
        add  hl,de
        call m4pag_loin2
        dec  a
        cp   b
        jr   c,m4pag_c0a
        inc  a
        jr   nz,m4pag_c0
m4pag_c0a:
        or   1
        ret
m4pag_c0:
        ld   a,(m4pag_neuf)             ; page finie, pas encore montree : la garder si elle est plus proche
        or   a
        jr   z,m4pag_c1
        ld   a,(m4pag_front)
        ld   e,a
        call m4pag_loin
        ld   b,a
        ld   a,e
        xor  1
        ld   e,a
        call m4pag_loin
        cp   M4PAG_LOIN                 ; trop loin, m4pag_cam ne la montrera jamais
        jr   nc,m4pag_c1
        cp   b
        jr   c,m4pag_c1a
        or   a
        jr   nz,m4pag_c1
        cp   b
        jr   nz,m4pag_c1
m4pag_c1a:
        xor  a
        ret
m4pag_c1:
        ld   a,(m4bg_dirty)             ; une image attend le VBlank avec la page cachee : ne pas y toucher
        or   a
        jr   z,m4pag_c1b
        ld   a,(m4pag_front)
        xor  1
        ld   e,a
        call m4pag_t2
        ret  z
m4pag_c1b:
        ld   a,(m4pag_front)            ; la page qui convient est-elle la ?
        ld   e,a
        call m4pag_t5
        jr   z,m4pag_c3
        ld   a,e
        xor  1
        ld   e,a
        call m4pag_t5
        ret  z                          ; oui, cachee : la prochaine image la montrera
        ld   a,(m4pag_still)            ; non : viser la ou la camera sera, si elle bouge
        cp   6
        jr   nc,m4pag_c1c
        ld   a,(m4pag_front)            ; d'abord la page cachee deux crans plus loin : peu a redessiner
        xor  1
        ld   e,a
        ld   d,0
        ld   hl,m4pag_px
        add  hl,de
        ld   a,(m4pag_dir)
        ld   c,a
        add  a,a
        add  a,(hl)
        ld   b,a
        ld   a,(m4pag_want)
        cp   b
        jr   z,m4pag_c1c
        add  a,c
        cp   b
        jr   z,m4pag_c1f
        ld   a,(m4pag_x)                ; sinon la ou sera la camera quand elle sera finie
        add  a,c
        add  a,8
        and  $F0
m4pag_c1f:
        ld   c,a
        ld   hl,(m4pag_px)              ; deja la : alors celle qui convient maintenant
        ld   de,(m4pag_ok)
        dec  e
        jr   nz,m4pag_c1d
        cp   l
        jr   z,m4pag_c1c
m4pag_c1d:
        dec  d
        jr   nz,m4pag_c1e
        cp   h
        jr   nz,m4pag_c1e
m4pag_c1c:
        ld   a,(m4pag_want)
        ld   c,a
m4pag_c1e:
        ld   d,0
        ld   a,(m4pag_front)
        xor  1
        ld   e,a
        jp   m4pag_c8
; Z si la page E est complete et convient a la camera
m4pag_t5:
        ld   d,0
        ld   hl,m4pag_ok
        add  hl,de
        ld   a,(hl)
        dec  a
        ret  nz
        dec  hl
        dec  hl
        ld   a,(m4pag_want)
        cp   (hl)
        ret
m4pag_c3:
IFDEF M4ANI_RAM
        ld   a,(m4pag_job)              ; entre deux pages : le tour des tuiles animees
        or   a
        jr   nz,m4pag_c4
        ld   a,(m4ani_busy)
        or   a
        jr   z,m4pag_c4
        xor  a
        ret
m4pag_c4:
ENDIF
        ld   a,(m4pag_front)
        xor  1
        ld   e,a
        ld   a,(m4pag_want)
        ld   c,a
        ld   a,(m4pag_still)
        cp   6
        jr   c,m4pag_c5
        ld   a,(m4pag_eau)              ; decor arrete : une page pour la nouvelle phase
        or   a
        jr   nz,m4pag_c8
        ld   a,(m4pag_job)              ; et finir celle qui est commencee
        or   a
        jr   z,m4pag_c6
        ld   a,(m4pag_jx)
        cp   c
        jr   z,m4pag_c8
        jr   m4pag_c7
m4pag_c6:
        ld   a,(m4pag_ani)              ; decor arrete et anime : garder le VDP pour lui
        or   a
        jr   z,m4pag_c7
        xor  a
        ret
m4pag_c7:
m4pag_c5:
        ld   a,(m4pag_dir)
        add  a,c
        ld   c,a
        ld   d,0
        ld   hl,m4pag_ok
        add  hl,de
        ld   a,(hl)
        or   a
        jr   z,m4pag_c8
        dec  hl
        dec  hl
        ld   a,(hl)
        cp   c
        jr   nz,m4pag_c8
        ld   a,(m4pag_eau)              ; deja faite ; camera presque arretee et tuiles animees changees : les montrer
        or   a
        ret  z
        ld   a,(m4pag_still)
        cp   2
        ld   a,(m4pag_want)
        ld   c,a
        jr   nc,m4pag_c8
        xor  a
        ret
; E = page, C = x0
m4pag_c8:
        ld   hl,m4pag_jp
        ld   a,(m4pag_job)
        or   a
        jr   z,m4pag_d1
        ld   a,(hl)
        cp   e
        jr   nz,m4pag_d1
        inc  hl
        ld   a,(hl)
        dec  hl
        cp   c
        jr   nz,m4pag_d1
        or   1
        ret
; Nouvelle page
m4pag_d1:
        ld   (hl),e
        inc  hl
        ld   (hl),c
        xor  a
        ld   (m4pag_eau),a
        ld   (m4pag_neuf),a
        ld   (m4pag_mp+1),a
        ld   d,a
        ld   hl,m4pag_ok
        add  hl,de
        ld   b,(hl)
        ld   (hl),a
        dec  hl
        dec  hl
        ld   a,c                        ; decalage depuis son contenu actuel
        sub  (hl)
        ld   (hl),c
        dec  b
        ld   b,2
        jr   nz,m4pag_d2                ; contenu inconnu
        ld   b,0
        or   a                          ; meme place : les bandes de +32 contiennent toutes les cases animees
        jr   z,m4pag_d2
        cp   32
        jr   z,m4pag_d2
        inc  b
        cp   -32
        jr   z,m4pag_d2
        inc  b
m4pag_d2:
        ld   a,b
        ld   (m4pag_mod),a
        ld   hl,m4pag_seq
        inc  (hl)
        ; masque prevu au moment ou elle sera montree
        ld   a,(m4pag_want)
        cp   c
        ld   a,(m4pag_nl)
        jr   z,m4pag_d4
        ld   a,(m4pag_dir)
        rla
        ld   a,0
        jr   nc,m4pag_d4
        ld   a,14
m4pag_d4:
        ld   (m4pag_el),a
        ld   hl,$0101                   ; blocs de gauche a droite
        ld   a,(m4pag_dir)
        rla
        jr   nc,m4pag_d5
        ld   hl,$FF0E                   ; ou de droite a gauche : les derniers sont ceux que le jeu dessine
m4pag_d5:
        ld   (m4pag_c),hl
        ld   a,1
        ld   (m4pag_job),a
        or   a
        ret

; A = (jx - camera) / 8, signe : a ajouter au numero d'une colonne de la page pour avoir sa place dans l'image, 0 a 31.
; Le jeu n'a dessine que celles de 1 a 31. Garde BC et DE.
m4pag_rel:
        push bc
        ld   a,(m4pag_cur)
        and  $F8
        ld   c,a
        ld   a,(m4pag_jx)
        sub  c
        sra  a
        sra  a
        sra  a
        pop  bc
        ret

; ---------------------------------------------------------------- un bloc de deux colonnes
m4pag_scan:
        ld   a,(m4pag_c)
        or   a
        jr   z,m4pag_q1
        cp   15
        jr   nz,m4pag_q2
m4pag_q1:
        ld   a,3
        ld   (m4pag_job),a
        jp   m4pag_bords
m4pag_q2:
        add  a,a
        ld   c,a
        call m4pag_rel                  ; ses deux colonnes sont-elles dans l'anneau ?
        add  a,c
        dec  a                          ; places 1 a 32 : la 0 est deja celle de la 32
        cp   31
        jr   c,m4pag_q4
        rla                             ; pas encore la : attendre. Deja sortie par l'autre bout : page a abandonner
        sbc  a,a
        ld   hl,m4pag_dir
        xor  (hl)
        rla
        call c,m4pag_x7
        xor  a
        ret
m4pag_q4:
        ld   a,c
        add  a,a
        add  a,a
        add  a,a
        ld   (m4pag_rdx),a
        ld   b,a
        ld   a,(m4pag_jx)
        add  a,b
        ld   (m4pag_rsx),a
        ld   l,a                        ; 16 x bloc de l'anneau = place de ses bandes
        ld   h,m4pag_list/256
        ld   a,(m4pag_mod)
        or   a
        jr   z,m4pag_q5
        dec  a
        jr   nz,m4pag_q6
        ld   a,l
        add  a,32
        ld   l,a
m4pag_q5:
        ld   a,(hl)
        or   a
        jr   nz,m4pag_q7
m4pag_q6:
        ld   hl,m4pag_plein
        ld   a,(hl)
m4pag_q7:
        ex   de,hl
        ld   hl,(m4pag_c)               ; au suivant
        ld   b,a
        ld   a,l
        add  a,h
        ld   (m4pag_c),a
        ex   de,hl
        ld   de,(m4pag_mp)              ; E = commandes du bloc precedent, D = 0 si aucune
        ld   a,(m4pag_qw)
        ld   (m4pag_w),a
m4pag_r1:
        dec  b
        jr   z,m4pag_r9
        inc  l
        ld   c,(hl)
        ld   a,c
        add  a,M4BG_COL0
        add  a,a
        add  a,a
        add  a,a
        ld   (m4pag_ry),a
        inc  l
        ld   a,(hl)
        add  a,a
        add  a,a
        add  a,a
        ld   (m4pag_rh),a
        push hl
        push bc
        push de
        call m4pag_joint
        pop  de
        ld   a,e
        add  a,8
        ld   e,a
        pop  bc
        pop  hl
        jr   m4pag_r1
m4pag_r9:
        ld   a,(m4pag_w)                ; rien de neuf dans la file : le bloc d'avant s'est elargi
        ld   hl,m4pag_qw
        cp   (hl)
        jr   z,m4pag_r8
        ld   (m4pag_mp),a
        ld   a,1
        ld   (m4pag_mp+1),a
m4pag_r8:
        or   1
        ret
m4pag_plein:
        defb 2,0,M4BG_COLN

; La bande prolonge-t-elle la commande E de la file, pas encore lancee ? Alors l'elargir ; sinon une commande de plus.
m4pag_joint:
        dec  d
        jr   nz,m4pag_j9
        ld   a,(m4pag_w)                ; une commande de ce bloc-ci ?
        cp   e
        jr   z,m4pag_j9
        ld   d,M4PAG_Q/256
        di
        ld   hl,m4pag_qr
        ld   a,e
        sub  (hl)
        ld   b,a
        ld   a,(m4pag_qw)
        sub  (hl)
        dec  a
        cp   b
        jr   c,m4pag_j8                 ; deja partie
        ld   hl,m4pag_ry
        inc  e
        ld   a,(de)
        cp   (hl)
        jr   nz,m4pag_j8
        inc  e
        inc  e
        inc  e
        ld   hl,m4pag_rh
        ld   a,(de)
        cp   (hl)
        jr   nz,m4pag_j8
        dec  e
        ex   de,hl                      ; HL = NX
        ld   a,(m4pag_cg)
        rla
        jr   c,m4pag_j5
        ld   a,(m4pag_rsx)              ; suite a droite, sauf au bout de l'anneau
        or   a
        jr   z,m4pag_j8
        dec  l
        ld   a,(hl)
        inc  l
        add  a,(hl)
        ld   b,a
        ld   a,(m4pag_rdx)
        cp   b
        jr   nz,m4pag_j8
        jr   m4pag_j6
m4pag_j5:
        ld   a,(m4pag_rsx)
        cp   $F0
        jr   z,m4pag_j8
        dec  l
        ld   a,(m4pag_rdx)
        ld   b,a
        add  a,16
        cp   (hl)
        jr   nz,m4pag_j8
        ld   (hl),b
        dec  l
        dec  l
        ld   a,(m4pag_rsx)
        ld   (hl),a
        inc  l
        inc  l
        inc  l
m4pag_j6:
        ld   a,(hl)
        add  a,16
        ld   (hl),a
        call m4pag_dur
        inc  l
        inc  l
        inc  l
        inc  l
        ld   (hl),a
        ei
        ret
m4pag_j8:
        ei
m4pag_j9:
        ld   a,16
        ld   (m4pag_rnx),a
        ld   a,$D0
        ld   (m4pag_rc),a
        ld   a,(m4pag_jp)
; Rectangle de plus dans la file, page A
m4pag_bloc:
        ld   b,a
        ld   a,(m4pag_qw)
        ld   e,a
        ld   d,M4PAG_Q/256
        ld   hl,m4pag_rsx
        ldi                             ; SX, Y, DX, NX, NY
        ldi
        ldi
        ld   a,(hl)
        ldi
        inc  bc
        inc  bc
        inc  bc
        inc  bc
        call m4pag_dur
        ld   c,a
        ld   a,(hl)
        ld   (de),a
        inc  e
        ld   a,b
        add  a,2
        ld   (de),a
        inc  e
        ld   a,(m4pag_rc)
        ld   (de),a
        inc  e
        ld   a,c
        ld   (de),a
        inc  e
        ld   a,e
        ld   (m4pag_qw),a
        or   1
        ret

; A = pixels de large -> duree de 4 lignes, en lignes d'ecran : 1,4 par case. Detruit C.
m4pag_dur:
        add  a,7
        rrca
        rrca
        rrca
        and  31
        ld   c,a
        add  a,a
        add  a,c
        add  a,7
        rrca
        rrca
        rrca
        and  31
        add  a,c
        ret

; ---------------------------------------------------------------- bandes d'un bloc
; Toutes, d'apres la camera : l'anneau vient d'etre refait. Celles qu'on ne peut pas connaitre restent a 0.
m4pag_tout:
        ld   hl,m4pag_list
        xor  a
m4pag_o2:
        ld   (hl),a
        inc  l
        jr   nz,m4pag_o2
        ld   a,(m4pag_cur)              ; premier bloc entier de l'anneau
        add  a,15
        and  $F0
        ld   b,13
m4pag_o3:
        ld   d,a                        ; 16 x bloc
        add  a,32
        push af
        push bc
        ld   e,a
        ld   a,d
        call m4pag_paire
        pop  bc
        pop  af
        sub  16
        djnz m4pag_o3
        ret

; Compare les blocs A et E (16 x leur numero), E a 32 pixels a droite de A : ses bandes. Detruit tout sauf IY.
m4pag_paire:
        push ix
        ld   d,0
        ld   ixl,e
        ld   ixh,m4pag_list/256
        ld   l,a
        ld   h,d
        add  hl,hl                      ; 64 octets par bloc
        add  hl,hl
        ex   de,hl
        add  hl,hl
        add  hl,hl
        ld   a,h
        add  a,M4PAG_BUF/256
        ld   h,a
        ld   a,d
        add  a,M4PAG_BUF/256
        ld   d,a
        push ix
        ld   bc,$0100                   ; B = bandes + 1, C = premiere rangee sous la derniere
m4pag_g1:
        ld   a,(de)
        cp   (hl)
        jr   nz,m4pag_g4
        inc  a
        jr   z,m4pag_g4
        set  5,l
        set  5,e
        ld   a,(de)
        cp   (hl)
        jr   nz,m4pag_g3
        inc  a
        jr   z,m4pag_g3
        res  5,l
        res  5,e
m4pag_g2:
        inc  l
        inc  e
        ld   a,l
        and  31
        cp   M4BG_COLN
        jr   c,m4pag_g1
        pop  ix
        ld   (ix+0),b
        pop  ix
        ret
m4pag_g3:
        res  5,l
        res  5,e
m4pag_g4:                               ; rangee differente
        ld   a,l
        and  31
        dec  b
        jr   z,m4pag_g5
        inc  b
        sub  c                          ; deux rangees justes au plus : les prendre avec
        cp   9
        jr   c,m4pag_g6
        ld   a,b
        cp   8                          ; plus de place : allonger la derniere
        jr   nc,m4pag_g6
        jr   m4pag_g5b
m4pag_g5:
        inc  b
m4pag_g5b:
        inc  b
        inc  ix
        ld   a,l
        and  31
        ld   (ix+0),a
        inc  ix
m4pag_g6:
        ld   a,l
        and  31
        inc  a
        ld   c,a
        sub  (ix-1)
        ld   (ix+0),a
        jr   m4pag_g2

; ---------------------------------------------------------------- bords de la page
m4pag_bords:
        ld   hl,m4pag_job
        ld   a,(hl)
        inc  (hl)
        ld   hl,(m4pag_el-1)
        ld   l,a
        ld   a,16
        sub  h
        ld   c,a                        ; C = 16 - masque
        ld   b,$D0
        ld   a,l
        sub  3
        jr   z,m4pag_i1                 ; decor a gauche
        dec  a
        jr   z,m4pag_i2                 ; noir a gauche
        dec  a
        jr   z,m4pag_i3                 ; decor a droite
        dec  a
        jr   nz,m4pag_i9
        ld   a,h                        ; noir a droite
        add  a,240
        ld   b,$C0
        jr   m4pag_i5
m4pag_i1:
        ld   a,h
        jr   m4pag_i5
m4pag_i2:
        ld   c,h
        ld   b,$C0
        jr   m4pag_i5
m4pag_i3:
        ld   c,h
        ld   a,240
m4pag_i5:
        ld   e,a                        ; E = x, C = largeur, B = commande
        ld   a,c
        or   a
        jr   z,m4pag_bords
        ld   (m4pag_rnx),a
        ld   a,e
        ld   (m4pag_rdx),a
        ld   a,(m4pag_jx)
        add  a,e
        ld   (m4pag_rsx),a
        ld   a,b
        ld   (m4pag_rc),a
        ld   a,M4PAG_Y
        ld   (m4pag_ry),a
        ld   a,M4PAG_H
        ld   (m4pag_rh),a
        ld   a,(m4pag_jp)
        jp   m4pag_bloc
m4pag_i9:                               ; page complete quand la file en sera la
        ld   a,(m4pag_qw)
        ld   l,a
        ld   h,M4PAG_Q/256
        ld   a,(m4pag_seq)
        ld   (hl),a
        ld   a,l
        add  a,6
        ld   l,a
        ld   (hl),0
        inc  l
        ld   (hl),0
        dec  l
        ld   a,8
        ld   (m4pag_job),a              ; avant la marque : c'est l'interruption qui le remet a 0
        ld   a,l
        add  a,2
        ld   (m4pag_qw),a
        or   1
        ret
; ---------------------------------------------------------------- contenu de l'anneau
; La colonne vient d'etre donnee : DE = fin de ses M4BG_COLN cellules, precedees de son numero. Detruit A, BC, DE et HL.
m4pag_col:
        ld   hl,-M4BG_COLN-1
        add  hl,de
        ld   a,(hl)
        push af
        inc  hl
        call m4pag_ring
        ld   bc,M4BG_COLN
        ldir
        pop  af
        push af
        call m4pag_morc
        pop  af
        push af
        call m4pag_ff
        pop  bc                         ; B = colonne
        ld   a,(m4pag_cur)
        rrca
        rrca
        rrca
        ld   c,a
        ld   a,b
        sub  c                          ; 32 = entree par la droite, 1 = par la gauche
        dec  a
        and  $10                        ; NZ : par la droite
        ld   c,a
        ld   a,b
        rrca
        rrca
        rrca
        rrca
        rrca                            ; retenue = numero impair ; 16 x bloc
        ld   a,b
        push af
        add  a,a
        add  a,a
        add  a,a
        and  $F0
        ld   e,a
        pop  af
        bit  4,c
        jr   z,m4pag_l8
        bit  0,b
        jr   z,m4pag_l9                 ; il manque la seconde
        ld   a,e
        sub  32
        jp   m4pag_paire
m4pag_l8:
        ld   a,b
        rra
        jr   c,m4pag_l9
        call m4pag_l9
        ld   a,e
        add  a,32
        ld   d,e
        ld   e,a
        ld   a,d
        jp   m4pag_paire
m4pag_l9:
        ld   l,e                        ; bandes inconnues : bloc entier
        ld   h,m4pag_list/256
        ld   (hl),0
        ret

; La colonne A, deja notee dans l'anneau, mais pas ses tuiles animees : morceaux a copier. La plus longue suite de rangees
; identiques, dans quelques colonnes proches ou juste au-dessus ; 6 rangees suffisent pour ne pas chercher plus loin.
; L'anneau et sa copie en RAM disent toujours la meme chose : n'importe quelle colonne peut servir. Detruit AF, BC, DE et HL.
m4pag_morc:
        push ix
        push iy
        ld   c,a
        add  a,a
        add  a,a
        add  a,a
        ld   (m4pag_cdx),a
        ld   a,(m4pag_cur)              ; de quel cote est le decor ?
        rrca
        rrca
        rrca
        ld   b,a
        ld   a,c
        sub  b
        dec  a
        and  $10
        ld   iyh,a
        ld   a,c
        call m4pag_ring
        ld   hl,M4BG_COLN
        add  hl,de
        ld   (hl),$FE                   ; borne
        ld   a,(m4pag_cqw)
        ld   ixl,a
        ld   ixh,M4PAG_CQ/256
m4pag_m1:
        ld   iyl,0                      ; meilleure longueur
        ld   a,iyh
        or   a
        jr   z,m4pag_m2
        ld   bc,-4*32
        call m4pag_essai
        ld   bc,-2*32
        call m4pag_essai
        ld   bc,-8*32
        call m4pag_essai
        ld   bc,-1*32
        call m4pag_essai
        ld   bc,-1                      ; la cellule du dessus, repetee
        call m4pag_essai
        ld   bc,-16*32
        call m4pag_essai
        ld   bc,-6*32
        call m4pag_essai
        ld   bc,-12*32
        call m4pag_essai
        jr   m4pag_m3
m4pag_m2:
        ld   bc,4*32
        call m4pag_essai
        ld   bc,2*32
        call m4pag_essai
        ld   bc,8*32
        call m4pag_essai
        ld   bc,1*32
        call m4pag_essai
        ld   bc,-1
        call m4pag_essai
        ld   bc,16*32
        call m4pag_essai
        ld   bc,6*32
        call m4pag_essai
        ld   bc,12*32
        call m4pag_essai
m4pag_m3:
        ld   a,iyl
        or   a
        jr   nz,m4pag_m4
        ld   a,(de)                     ; nulle part : sa cellule, page 1
        ld   c,a
        add  a,a
        add  a,a
        add  a,a
        ld   (ix+0),a
        ld   a,c
        rrca
        rrca
        and  $38
        ld   (ix+1),a
        ld   (ix+2),1
        inc  iyl
        jr   m4pag_m5
m4pag_m4:
        ld   hl,(m4pag_bs)
        ld   a,h
        rrca
        rrca
        and  $C0
        ld   c,a
        ld   a,l
        rrca
        rrca
        and  $38
        or   c
        ld   (ix+0),a
        ld   a,l
        call m4pag_my
        ld   (ix+1),a
        ld   (ix+2),0
m4pag_m5:
        ld   a,(m4pag_cdx)
        ld   (ix+3),a
        ld   a,e
        call m4pag_my
        ld   (ix+4),a
        ld   a,iyl
        add  a,a
        add  a,a
        add  a,a
        ld   (ix+5),a
        ld   (ix+7),0
        ld   a,ixl
        add  a,8
        ld   ixl,a
        ld   a,e
        add  a,iyl
        ld   e,a
        and  31
        cp   M4BG_COLN
        jp   nz,m4pag_m1
        ld   a,$FF
        ld   (de),a
        ld   a,ixl
        ld   e,a
        dec  a
        ld   l,a
        ld   h,M4PAG_CQ/256
        ld   (hl),1
        ld   a,e
        ld   (m4pag_cqw),a
        pop  iy
        pop  ix
        ret
; Rangee dans A -> ligne de l'anneau
m4pag_my:
        and  31
        add  a,a
        add  a,a
        add  a,a
        add  a,M4PAG_Y
        ret
; Combien de rangees, depuis DE, sont celles de DE + BC ? Garde DE ; IYL et m4pag_bs = la meilleure.
m4pag_essai:
        ld   h,d
        ld   l,e
        add  hl,bc
        ld   a,h
        and  3
        or   M4PAG_BUF/256
        ld   h,a
        ld   a,(de)
        cp   (hl)
        ret  nz
        ld   c,e
m4pag_es1:
        inc  l
        inc  e
        ld   a,(de)
        cp   (hl)
        jr   z,m4pag_es1
        ld   a,e
        sub  c
        ld   e,c
        cp   iyl
        ret  z
        ret  c
        ld   iyl,a
        ld   c,a
        ld   a,l
        sub  c
        ld   l,a
        ld   (m4pag_bs),hl
        ld   a,c
        cp   6
        ret  c
        pop  hl
        jp   m4pag_m3

; Les tuiles animees de la colonne A : toujours a recopier.
m4pag_ff:
IFDEF M4ANI_RAM
        ld   c,a
        call m4ani_block
        ld   a,c
        call m4pag_ring
        ld   a,e
        ld   (m4pag_w),a
m4pag_w2:
        ld   a,(hl)                     ; hauteur
        or   a
        ret  z
        ld   b,a
        inc  l
        ld   a,(hl)
        rrca
        rrca
        rrca
        and  31
        sub  M4BG_COL0
        ld   c,a
        ld   a,(m4pag_w)
        add  a,c
        ld   e,a
        inc  l
        inc  l
        inc  l
        ld   a,$FF
m4pag_w3:
        ld   (de),a
        inc  e
        djnz m4pag_w3
        jr   m4pag_w2
ELSE
        ret
ENDIF

; DE = cellules de la colonne A de l'anneau. Garde BC et HL.
m4pag_ring:
        rrca
        rrca
        rrca
        ld   d,a
        and  $E0
        ld   e,a
        ld   a,d
        and  3
        add  a,M4PAG_BUF/256
        ld   d,a
        ret

; Relit la table de noms : colonne A, E rangees a partir de D (0 = M4BG_COL0). Les tuiles animees restent en phase 0.
m4pag_noms:
        ld   b,e
        ld   c,d
        push af
        call m4pag_ring
        ld   a,e
        add  a,c
        ld   e,a
        push de
        ld   a,c
        add  a,M4BG_COL0
        ld   l,a
        ld   h,0
        add  hl,hl
        add  hl,hl
        add  hl,hl
        add  hl,hl
        add  hl,hl
        add  hl,hl
        ld   de,M4BG_NAMES
        add  hl,de
        pop  de
        pop  af
        add  a,a
        add  a,l
        ld   l,a
m4pag_p1:
        push bc
        ld   c,(hl)
        inc  l
        ld   a,(hl)
        and  $0F
        or   M4BG_TABLE/256
        ld   b,a
        ld   a,(bc)
        pop  bc
        ld   (de),a
        inc  e
        ld   a,l
        add  a,63
        ld   l,a
        jr   nc,m4pag_p2
        inc  h
m4pag_p2:
        djnz m4pag_p1
        ret

; Un passage de tuiles animees est fini : decor arrete, une page est a refaire.
m4pag_eaux:
        ld   a,(m4pag_on)
        or   a
        ret  z
        ld   (m4pag_eau),a
        ld   (m4pag_ani),a
        ret

IFDEF M4FIX_RAM
; La tranche m4fix_k de l'objet IX vient d'etre dessinee (A = 0) ou effacee (A = 1) dans l'anneau. Garde IX.
m4pag_fix:
        ld   c,a
        ld   a,(m4pag_on)
        or   a
        ret  z
        ld   a,(ix+3)
        ld   b,a
        rrca
        rrca
        rrca
        and  31
        sub  M4BG_COL0
        jr   nc,m4pag_x1
        xor  a
m4pag_x1:
        cp   M4BG_COLN
        ret  nc
        ld   d,a                        ; D = premiere rangee
        ld   a,b
        add  a,(ix+5)
        dec  a
        rrca
        rrca
        rrca
        and  31
        sub  M4BG_COL0
        ret  c
        cp   M4BG_COLN
        jr   c,m4pag_x2
        ld   a,M4BG_COLN-1
m4pag_x2:
        sub  d
        inc  a
        ld   e,a                        ; E = rangees
        ld   a,(ix+2)
        rrca
        rrca
        rrca
        ld   hl,m4fix_k
        add  a,(hl)
        and  31
        ld   l,a                        ; L = colonne de l'anneau
        push hl
        dec  c
        jr   z,m4pag_x4
        push de
        ld   b,e
        ld   c,d
        call m4pag_ring
        ld   a,e
        add  a,c
        ld   e,a
        ld   a,$FF
m4pag_x3:
        ld   (de),a
        inc  e
        djnz m4pag_x3
        pop  de
        jr   m4pag_x5
m4pag_x4:
        ld   a,l
        push de
        call m4pag_noms
        pop  de
        pop  hl
        push hl
        push de
        ld   a,l
        call m4pag_ff
        pop  de
m4pag_x5:
        pop  hl
        ld   a,l                        ; ses bandes ne valent plus rien, celles du bloc a 32 pixels non plus
        add  a,a
        add  a,a
        add  a,a
        ld   (m4pag_rsx),a
        and  $F0
        ld   c,l
        ld   l,a
        ld   h,m4pag_list/256
        ld   (hl),0
        add  a,32
        ld   l,a
        ld   (hl),0
        ld   a,8                        ; retoucher les pages ou elle se trouve
        ld   (m4pag_rnx),a
        ld   a,$D0
        ld   (m4pag_rc),a
        ld   a,d
        add  a,M4BG_COL0
        add  a,a
        add  a,a
        add  a,a
        ld   (m4pag_ry),a
        ld   a,e
        add  a,a
        add  a,a
        add  a,a
        ld   (m4pag_rh),a
        xor  a
        call m4pag_x8
        ld   a,1
; Page A, si elle est complete ou en travaux. Garde C.
m4pag_x8:
        ld   e,a
        ld   d,0
        ld   hl,m4pag_ok
        add  hl,de
        ld   a,(hl)
        or   a
        jr   nz,m4pag_x9
        ld   a,(m4pag_job)
        or   a
        ret  z
        ld   a,(m4pag_jp)
        cp   e
        ret  nz
m4pag_x9:
        ld   a,(m4pag_qw)               ; file pleine : page a reprendre
        ld   hl,m4pag_qr
        sub  (hl)
        cp   240
        ret  nc
        ld   hl,m4pag_px
        add  hl,de
        ld   a,(m4pag_rsx)
        sub  (hl)
        cp   16
        ret  c
        cp   240
        ret  nc
        ld   (m4pag_rdx),a
        push bc
        ld   a,e
        call m4pag_bloc
        pop  bc
        ret
ENDIF

; Tout le decor vient de changer (m4bg_redraw) : aucune page n'est plus juste.
m4pag_jette:
        xor  a
        ld   (m4pag_ok),a
        ld   (m4pag_ok+1),a
        call m4pag_tout
m4pag_x7:
        ld   hl,m4pag_seq               ; et la page en travaux est a reprendre
        inc  (hl)
        xor  a
        ld   (m4pag_neuf),a
        ld   (m4pag_job),a
        ret
