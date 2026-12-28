; Ajouts qui ne viennent pas du jeu SMS, repris de la version native du 18/12/2026 : codes du titre, ecran de credits.
; Inclus dans la banque B_SCENES, appele par sc_pas, une fois par pas du jeu : la manette vient d'etre lue.
;
; Codes, a l'ecran titre : haut haut bas bas gauche droite gauche droite, puis
;   bouton 2, bouton 1 : l'oeuf ne se perd plus (msx_perdu, penguin.asm)
;   bouton 1, bouton 2 : les 50 manches au choix
; Avant GAME START ou sur ROUND SELECT, au choix. Code accepte : ecran blanc un instant, et un son par code :
; $8E deux fois (bonus ramasse) pour l'oeuf, $91 pour les manches. Gardes jusqu'a Echap ou l'extinction.

triche: ld   a,(T_BLANC)
        or   a
        jr   z,tc_1
        dec  a
        ld   (T_BLANC),a
        jr   z,tc_son                   ; l'oeuf : son repete
        cp   16
        jr   nz,tc_1
        ld   hl,m4ec_pal                ; fin de l'eclair : m4ec_montre renverra la palette
        ld   b,16
tc_0:   ld   (hl),$FF
        inc  hl
        djnz tc_0
        jr   tc_1
tc_son: ld   a,(T_BOUTON)
        cp   $20
        jr   nz,tc_1
        ld   a,$8E
        ld   (SON_VOULU),a
tc_1:   ld   a,(ETAT)
        cp   $10
        jp   nz,tc_zero
        ld   a,(C145)                   ; 0 : titre pas encore dessine
        or   a
        jp   z,tc_zero
        ld   a,(T_MANCHES)
        or   a
        jr   z,tc_2
        ld   a,50
        ld   (MANCHES),a
tc_2:   ld   a,(APPUIS)
        ld   c,a
        and  $0F
        jr   z,tc_5
        ld   b,a                        ; une direction
        ld   a,(T_RANG)
        cp   8
        jr   nc,tc_3
        ld   e,a
        ld   d,0
        ld   hl,tc_suite
        add  hl,de
        ld   a,(hl)
        cp   b
        ld   a,e
        jr   z,tc_4
tc_3:   xor  a                          ; faux : ce peut etre le premier « haut »
        dec  b
        jr   nz,tc_4b
tc_4:   inc  a
tc_4b:  ld   (T_RANG),a
tc_5:   ld   a,c
        and  $30
        ret  z
        ld   c,a                        ; un bouton
        ld   a,(T_RANG)
        cp   8
        jr   z,tc_premier
        cp   9
        jp   nz,tc_zero
        ld   a,(T_BOUTON)
        xor  $30
        cp   c
        jp   nz,tc_zero
        ld   hl,T_OEUF
        bit  4,c
        jr   nz,tc_6
        ld   hl,T_MANCHES
tc_6:   ld   (hl),1
        ld   e,$8E
        bit  4,c
        jr   nz,tc_8
        ld   e,$91
tc_8:   ld   a,e
        ld   (SON_VOULU),a
        ld   a,(C145)                   ; 1 : menu, curseur remis sur GAME START ; 2 : ROUND SELECT, rien a changer
        dec  a
        jr   nz,tc_9
        ld   a,$8C
        ld   (CURSEUR_Y),a
tc_9:   ld   a,22                       ; blanc 6 images, second son a la fin
        ld   (T_BLANC),a
        ld   b,0
        ld   a,16
        call m4ec_reg
        ld   b,16
tc_7:   ld   a,$77
        out  ($9A),a
        ld   a,$07
        out  ($9A),a
        djnz tc_7
        call tc_mange
        xor  a
        ld   (C2B2),a                   ; code du jeu SMS (essai des sons) : a refaire du debut
tc_zero:
        xor  a
        ld   (T_RANG),a
        ret
tc_premier:
        ld   a,c
        cp   $30
        jp   z,tc_zero
        ld   (T_BOUTON),a
        ld   a,9
        ld   (T_RANG),a
tc_mange:                               ; le jeu ne doit pas voir ces boutons
        ld   hl,APPUIS
        ld   a,(hl)
        and  $CF
        ld   (hl),a
        ret
tc_suite:
        defb 1,1,2,2,4,8,4,8

; Fin du jeu, premiere image : le texte de la release par-dessus, jusqu'a un bouton. msx_credit (penguin.asm) le demande.
credit: xor  a
        ld   (CREDIT),a
        call me_libre
        call cr_image
        ld   hl,m4ec_credit             ; ecrans.py --calques : y, x / 2, octets par ligne, lignes, dessin
        ld   d,(hl)
        inc  hl
        ld   e,(hl)
        inc  hl
        ld   b,(hl)
        inc  hl
        ld   c,(hl)
        inc  hl
cr_1:   push bc
        push hl
        ld   a,d                        ; adresse = y x 128 + x / 2
        srl  a
        ld   h,a
        ld   a,e
        jr   nc,cr_2
        add  a,128
cr_2:   ld   l,a
        ld   a,h
        rlca
        rlca
        and  3
        ld   c,a
        call me_adr
        pop  hl
        pop  bc
        push bc
        ld   c,$98
cr_3:   outi
        jr   nz,cr_3
        pop  bc
        inc  d
        dec  c
        jr   nz,cr_1
cr_4:   call cr_image                   ; relacher, puis appuyer
        jr   nz,cr_4
cr_5:   call cr_image
        jr   z,cr_5
        xor  a
        ld   (DUS),a
        ret
; Attend une image ; NZ si un bouton est tenu
cr_image:
        ld   hl,DUS
        ld   (hl),0
cr_6:   ld   a,(hl)
        or   a
        jr   z,cr_6
        call manette
        cpl
        and  $30
        ret
