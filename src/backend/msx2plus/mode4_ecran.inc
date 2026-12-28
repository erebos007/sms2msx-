; Ecrans fixes en mode 4 SMS (titre, scenes, textes) sur V9938 et V9958, en SCREEN 5. ASM Z80 (z88dk-z80asm), sans appel
; BIOS, sans rien de propre a un jeu. Pour les ecrans ou l'image bouge peu : le code du jeu ecrit ses tuiles et ses noms
; dans une copie en RAM, et seules les cases qui ont change sont redessinees. Les stages, eux, passent par mode4_bg.inc.
;
; Avant inclusion, definir :
;   M4EC_RAM     2 816 octets de RAM exclusifs, adresse multiple de 256
;   M4EC_TILES   copie des motifs, adresse VRAM 0 a $37FF
;   M4EC_TAB     1 024 octets de RAM, adresse multiple de 1 024
;   M4EC_NAMES   table de noms, 28 rangees de 64 octets, adresse multiple de 2 048
;   M4EC_SALE    7 octets : <> 0 si une case des rangees 4n a 4n+3 a change. A mettre en ecrivant dans M4EC_NAMES
;   M4EC_SAT     sprites : 64 y, puis 64 fois x et tuile. 8 x 8, tuiles 0 a 255
; et fournir :
;   m4ec_cartes  couleurs de chaque ecran, par tools/mode4/ecrans.py : nombre ; puis cle (16 bits), entree MSX des 32
;                couleurs SMS, couleur SMS a montrer dans chacune des 16 entrees
;   m4ec_coupes  ecrans a deux palettes, par le meme outil : nombre ; puis cle, ligne de VRAM, couleur SMS des 16 entrees
;                sous cette ligne. Les 8 lignes a partir d'elle ne montrent que des couleurs communes aux deux palettes
;   m4ec_couleurs  64 fois 2 octets, multiple de 256 : couleur SMS -> palette MSX
;
;   m4ec_on             registres du VDP, ecran eteint
;   m4ec_allume  HL     le jeu allume l'ecran, HL = les 32 couleurs ou il va : dessine tout, puis montre
;   m4ec_tout           tout est a comparer
;   m4ec_dessine        redessine les cases et les sprites qui ont change
;   m4ec_montre  HL     a appeler juste apres un VBlank : palette (32 couleurs SMS) et defilement
;   m4ec_isr            dans l'interruption, a la place de la lecture de S#0 : rend A = S#0, ou 0 si c'etait la coupure.
;                       Detruit AF, BC, HL
;   m4ec_uni            plus de coupure : avant de quitter ces ecrans ou d'en changer
; Deux palettes : la ligne de coupure doit rester visible pendant un defilement vertical.
; Facultatif : M4EC_MIROIR defini si des noms de ces ecrans portent les bits de miroir (bits 9 et 10). Sans lui, ils sont ignores.
; Facultatif : M4EC_COPIES defini si de gros personnages bougent sur ces ecrans. Leurs cases sont composees en page 3 par le
; VDP (copies avec transparence), depuis une copie des tuiles de sprites en page 2, au lieu du processeur. Demande 128 Ko de
; VRAM, et ecrans.py --copies : l'entree 0 de la palette ne doit servir a aucune couleur de sprite.
; Facultatif : M4EC_IMAGES = premiere banque du fichier de ecrans.py --images, et m4_bank (place la banque A en $8000). Un ecran
; connu est alors envoye deja converti, en 0,2 s au lieu de 1 a 1,6 ; seules les cases qui different de l'image sont
; redessinees. Un ecran inconnu, ou dont les motifs montres ont une autre somme, est converti comme sans cette option. L'ecran du MSX est
; eteint pendant ce temps. M4EC_TILES doit etre multiple de 256.
; m4ec_x, m4ec_y : registres 8 et 9 de la SMS. Limite : si m4ec_y > 32, le haut de l'ecran montre du vide jusqu'a la
; rangee 0 (bon pour une image qui descend d'un fond noir). Interruptions permises ; elles ne doivent toucher ni a R#14, ni a R#17.
; Detruisent tout sauf IY, registres secondaires compris : l'interruption doit les garder.
;
; Premier dessin (m4ec_allume), ecran du MSX eteint : le VDP remplit le fond pendant que le Z80 prepare sa table ; les
; cases voisines de tuiles qui se suivent partent en une copie, une rangee deja vue plus haut aussi.
;
; VRAM : page 0 = l'ecran ; page 1 = une cellule par tuile et palette deja convertie, rangee a son numero.

defc m4ec_vu    = M4EC_RAM              ; noms affiches, 28 x 64
defc m4ec_faits = M4EC_RAM+$700         ; bits : cellules de la page 1 deja converties, 128
defc m4ec_sous  = M4EC_RAM+$780         ; bits : cases sous un sprite, 112
defc m4ec_spr   = M4EC_RAM+$800         ; sprites affiches : y, x, tuile, 0 ; 256
defc m4ec_buf   = M4EC_RAM+$900         ; 8 lignes de 5 plans
defc m4ec_carte = M4EC_RAM+$930         ; entree MSX des 32 couleurs, puis couleur SMS des 16 entrees
defc m4ec_quart = M4EC_RAM+$960         ; comme m4ec_carte, plans dans l'ordre des registres
defc m4ec_pal   = M4EC_RAM+$980         ; couleurs SMS envoyees, 16
defc m4ec_cmd   = M4EC_RAM+$990         ; commande du VDP, 15
defc m4ec_x     = M4EC_RAM+$9A0
defc m4ec_y     = M4EC_RAM+$9A1
defc m4ec_vide  = M4EC_RAM+$9A2         ; cellule vide, inutile a dessiner quand l'ecran vient d'etre rempli
defc m4ec_plein = M4EC_RAM+$9A4         ; 1 = premier dessin
defc m4ec_colx  = M4EC_RAM+$9A5         ; colonnes de decalage, x 2
defc m4ec_xvu   = M4EC_RAM+$9A6
defc m4ec_mode  = M4EC_RAM+$9A7
defc m4ec_nb    = M4EC_RAM+$9A8         ; sprites visibles
defc m4ec_chg   = M4EC_RAM+$9A9
defc m4ec_ban   = M4EC_RAM+$9AA         ; M4EC_IMAGES : banque lue
defc m4ec_coupe = M4EC_RAM+$9AF         ; ligne ou la palette change, 0 = une seule palette ; suivie de m4ec_carte2
defc m4ec_carte2 = M4EC_RAM+$9B0        ; sous la coupure, couleur SMS des 16 entrees
defc m4ec_arme  = M4EC_RAM+$9C0         ; 1 = c'est l'interruption qui envoie les palettes
defc m4ec_haut  = M4EC_RAM+$9D0         ; palettes au format du VDP, 32 octets chacune
defc m4ec_bas   = M4EC_RAM+$9F0
defc m4ec_suite = M4EC_RAM+$A10        ; premier dessin, copie en attente : nombre de cases, cellule, case, puis celles attendues ensuite
defc m4ec_fin   = M4EC_RAM+$A19         ; dernier sprite visible, x 4
defc m4ec_blanc = M4EC_RAM+$A1A         ; premier dessin : nom d'une case vide, puis 1 si la derniere case l'etait
defc m4ec_rang  = M4EC_RAM+$A1D         ; y des cases dont m4ec_liste donne les sprites
IFNDEF M4EC_COPIES
defc m4ec_liste = M4EC_RAM+$A20         ; ces sprites, x 4, du dernier au premier ; 1 = fin ; 65
ENDIF
IFDEF M4EC_COPIES
defc m4ec_fspr  = M4EC_RAM+$A20         ; bits : tuiles de sprites deja en page 2, 32
defc m4ec_dst   = M4EC_RAM+$A40         ; page ou vont les cases : 0, ou 3 pendant la composition
defc m4ec_refait = M4EC_RAM+$A41        ; 1 = une case sous un sprite a change
defc m4ec_avant = M4EC_RAM+$A50         ; m4ec_sous de l'image d'avant, 112
ENDIF

m4ec_reg:                               ; registre A = B
        push af
        ld   a,b
        di
        out  ($99),a
        pop  af
        or   $80
        out  ($99),a
        ei
        ret

m4ec_on:
        ld   hl,m4ec_regs
me_on1: ld   a,(hl)
        inc  a
        ret  z
        dec  a
        inc  hl
        ld   b,(hl)
        inc  hl
        call m4ec_reg
        jr   me_on1
m4ec_regs:                              ; R#0 d'abord : plus d'interruption de ligne
        defb 0,$06, 1,$20, 2,$1F, 7,0, 8,$2A, 9,$02, 15,0, 16,0, 18,0, 23,0, 45,0, 46,0, 255

; ---------------------------------------------------------------- premier dessin
m4ec_allume:
        ld   a,1                        ; ecran eteint : le VDP copie bien plus vite
        ld   b,$20
        call m4ec_reg
IFDEF M4EC_IMAGES
        push hl
ENDIF
        call me_carte
        xor  a
        ld   hl,m4ec_faits
        ld   de,m4ec_faits+1
        ld   bc,$FF
        ld   (hl),a
        ldir
        ld   hl,m4ec_vu
        ld   de,m4ec_vu+1
        ld   bc,$6FF
        ld   (hl),$FF
        ldir
        ld   hl,m4ec_spr
        ld   de,m4ec_spr+1
        ld   bc,$FF
        ld   (hl),$E0
        ldir
IFDEF M4EC_COPIES
        ld   hl,m4ec_fspr
        ld   de,m4ec_fspr+1
        ld   bc,33
        ld   (hl),0
        ldir
ENDIF
        call m4ec_tout
        ld   a,1
        ld   (m4ec_plein),a
        dec  a
        ld   (m4ec_suite),a
        ld   hl,$FFFF
        ld   (m4ec_vide),hl
        ld   (m4ec_pal),hl              ; palette a renvoyer
        ld   hl,m4ec_pal
        ld   de,m4ec_pal+1
        ld   bc,15
        ld   (hl),$FF
        ldir
        ld   a,(m4ec_carte+16)          ; bord : couleur 0 des sprites
        ld   b,a
        ld   a,7
        call m4ec_reg
IFDEF M4EC_IMAGES
        pop  hl
        call me_image
        jr   nz,me_al1
ENDIF
        ld   hl,me_fond                 ; page 0 : la couleur 0 du fond
        ld   de,m4ec_cmd
        ld   bc,15
        ldir
        ld   a,(m4ec_carte)
        ld   c,a
        rlca
        rlca
        rlca
        rlca
        or   c
        ld   (m4ec_cmd+12),a
        call me_lance
IFDEF M4EC_IMAGES
me_al1:
ENDIF
        call me_table                   ; pendant que le VDP remplit la page
        call m4ec_dessine
        xor  a
        ld   (m4ec_plein),a
        call me_libre
        ld   a,1
        ld   b,$62
        jp   m4ec_reg
me_fond:
        defb 0,0,0,0, 0,0,0,0, 0,1,0,1, 0,0,$C0

IFDEF M4EC_IMAGES
; HL = 32 couleurs. L'image deja convertie de cet ecran, si elle existe : NZ, page 0 et m4ec_vu remplis
me_image:
        call me_cle
        ld   b,d
        ld   c,e
        ld   hl,m4ec_images
        ld   a,(hl)
        inc  hl
mg_3:   or   a                          ; A = images restantes, BC = cle
        ret  z
        dec  a
        push af
        push hl
        ld   a,(hl)
        inc  hl
        cp   c
        jr   nz,mg_4
        ld   a,(hl)
        inc  hl
        cp   b
        jr   nz,mg_4
        ld   a,(hl)
        inc  hl
        add  a,M4EC_IMAGES
        ld   (m4ec_ban),a
        call m4_bank
        ld   a,(hl)
        inc  hl
        ld   h,(hl)
        ld   l,a
        call mg_somme
        jr   z,mg_5
mg_4:   pop  hl
        ld   de,5
        add  hl,de
        pop  af
        jr   mg_3
; HL = somme attendue, puis suites de tuiles (nombre, premiere sur 16 bits), 0. Z si les motifs du jeu ont cette somme ; HL avance
mg_somme:
        push bc
        ld   e,(hl)
        inc  hl
        ld   d,(hl)
        inc  hl
        push de
        exx
        ld   de,0
        exx
mg_1:   ld   a,(hl)
        inc  hl
        or   a
        jr   z,mg_2
        ld   b,a
        ld   e,(hl)
        inc  hl
        ld   d,(hl)
        inc  hl
        push hl
        ex   de,hl
        add  hl,hl
        add  hl,hl
        add  hl,hl
        add  hl,hl
        add  hl,hl
        ld   de,M4EC_TILES
        add  hl,de
mg_16:  ld   c,4                        ; quatre octets par tuile : 2, 11, 20 et 29
        inc  l
        inc  l
        jr   mg_18
mg_17:  ld   a,l
        add  a,9
        ld   l,a
mg_18:  ld   a,(hl)
        exx
        add  a,e
        ld   e,a
        jr   nc,mg_19
        inc  d
mg_19:  exx
        dec  c
        jr   nz,mg_17
        inc  l
        inc  l
        inc  hl
        djnz mg_16
        pop  hl
        jr   mg_1
mg_2:   exx
        push de
        exx
        pop  bc
        pop  de
        ld   a,b
        cp   d
        ld   a,c
        pop  bc
        ret  nz
        cp   e
        ret
mg_5:   pop  af
        pop  af
        push hl
        call me_libre
        ld   c,0
        ld   h,c
        ld   l,c
        call me_adr
        pop  hl
; Suites : 0 = fin ; 1 a 127 = autant d'octets tels quels ; 128 + n = n fois l'octet suivant ;
; 128 = la suite est au debut de la banque suivante. Ecran eteint : pas d'attente du VDP
mg_7:   ld   a,(hl)
        inc  hl
        or   a
        jr   z,mg_9
        ld   b,0
        jp   m,mg_8
        ld   c,a
        ex   de,hl
        ld   hl,mg_outi
        sbc  hl,bc                      ; OR A : pas de retenue
        sbc  hl,bc
        ex   de,hl
        push de
        ld   c,$98
        ret
mg_8:   and  $7F
        jr   z,mg_14
        ld   c,a
        ex   de,hl
        ld   hl,mg_out
        sbc  hl,bc
        sbc  hl,bc
        sbc  hl,bc
        ex   de,hl
        ld   a,(hl)
        inc  hl
        push de
        ret
mg_9:   ld   de,m4ec_vu                 ; puis les noms de cette image
mg_10:  ld   a,(hl)
        inc  hl
        or   a
        jr   z,mg_12
        jp   m,mg_11
        ld   c,a
        ld   b,0
        ldir
        jr   mg_10
mg_14:  call mg_ban
        jr   mg_7
mg_15:  call mg_ban
        jr   mg_10
mg_ban: ld   hl,m4ec_ban
        inc  (hl)
        ld   a,(hl)
        call m4_bank
        ld   hl,$8000
        ret
mg_11:  and  $7F
        jr   z,mg_15
        ld   b,a
        ld   a,(hl)
        inc  hl
mg_13:  ld   (de),a
        inc  de
        djnz mg_13
        jr   mg_10
mg_12:  ld   (m4ec_plein),a             ; une case vide est a dessiner comme les autres
        inc  a
        ret
        REPT 127
        outi
        ENDR
mg_outi:
        jp   mg_7
        REPT 127
        out  ($98),a
        nop
        ENDR
mg_out: jp   mg_7
ENDIF

; Couleurs : la carte dont la cle est celle des 32 couleurs en HL ; a defaut, une entree par couleur, dans l'ordre.
me_carte:
        push hl
        call me_cle
        jr   me_ca8
me_cle: ex   de,hl                      ; HL = 32 couleurs -> DE = cle
        ld   hl,0
        ld   b,32
me_ca1: push bc
        ld   b,h
        ld   c,l
        add  hl,hl
        add  hl,bc
        ld   a,(de)
        inc  de
        and  63
        ld   c,a
        ld   b,0
        add  hl,bc
        pop  bc
        djnz me_ca1
        ex   de,hl
        ret
me_ca8: push de
        pop  ix
        ld   hl,m4ec_cartes
        ld   b,(hl)
        inc  hl
me_ca2: ld   a,(hl)
        inc  hl
        cp   e
        jr   nz,me_ca3
        ld   a,(hl)
        cp   d
        jr   z,me_ca4
me_ca3: push bc
        ld   bc,49
        add  hl,bc
        pop  bc
        djnz me_ca2
        pop  hl
        call me_auto
        jr   me_ca5
me_ca4: inc  hl
        pop  de
        ld   de,m4ec_carte
        ld   bc,48
        ldir
me_ca5: call me_coupe
        ld   hl,m4ec_carte              ; m4ec_quart : le rang d'une couleur y a ses quatre bits retournes
        ld   b,0
me_ca6: ld   a,b
        and  15
        ld   c,a
        xor  a
        rr   c
        rla
        rr   c
        rla
        rr   c
        rla
        rr   c
        rla
        bit  4,b
        jr   z,me_ca7
        add  a,16
me_ca7: add  a,m4ec_quart & 255
        ld   e,a
        ld   d,m4ec_quart/256
        ld   a,(hl)
        ld   (de),a
        inc  hl
        inc  b
        bit  5,b
        jr   z,me_ca6
        ret
me_table:
        ld   hl,M4EC_TAB                ; octet haut : palettes des deux pixels ; octet bas : leurs plans
me_ta1: ld   a,h                        ; premier pixel
        and  2
        rlca
        rlca
        rlca
        ld   c,a
        ld   a,l
        rrca
        rrca
        rrca
        rrca
        and  15
        or   c
        add  a,m4ec_quart & 255
        ld   e,a
        ld   d,m4ec_quart/256
        ld   a,(de)
        rlca
        rlca
        rlca
        rlca
        ld   b,a
        ld   a,h                        ; second pixel : 16 couleurs de suite
        and  1
        rlca
        rlca
        rlca
        rlca
        add  a,m4ec_quart & 255
        ld   e,a
        REPT 16
        ld   a,(de)
        inc  e
        or   b
        ld   (hl),a
        inc  l
        ENDR
        ld   a,l
        or   a
        jr   nz,me_ta1
        inc  h
        ld   a,h
        cp   M4EC_TAB/256+4
        jr   nz,me_ta1
IFDEF M4EC_COPIES
        ld   hl,M4EC_TAB+$300           ; table 1 : deux pixels de sprite, couleur 0 = transparent = entree 0
        ld   de,M4EC_TAB+$100
me_ta3: ld   c,0
        ld   a,l
        and  $F0
        jr   z,me_ta4
        ld   c,$F0
me_ta4: ld   a,l
        and  $0F
        jr   z,me_ta5
        ld   a,c
        or   $0F
        ld   c,a
me_ta5: ld   a,(hl)
        and  c
        ld   (de),a
        inc  e
        inc  l
        jr   nz,me_ta3
ENDIF
        ret
; HL = 32 couleurs SMS
me_auto:
        push hl
        ld   hl,m4ec_carte+32
        ld   de,m4ec_carte+33
        ld   bc,15
        ld   (hl),0
        ldir
        pop  hl
        ld   de,m4ec_carte
        ld   bc,$2000                   ; B = reste, C = entrees prises
me_au1: push bc
        push de
        ld   a,(hl)
        and  63
        ld   e,a                        ; deja la ?
        ld   b,c
        inc  b
        ld   d,0
        push hl
me_au2: dec  b
        jr   z,me_au4
        push de
        push hl
        ld   hl,m4ec_carte+32
        ld   e,d
        ld   d,0
        add  hl,de
        ld   a,(hl)                     ; rang de la couleur de cette entree
        pop  hl
        pop  de
        push hl
        push bc
        ld   c,a
        ld   a,l
        and  31
        ld   b,a                        ; HL est aligne sur 32
        ld   a,l
        sub  b
        add  a,c
        ld   l,a
        ld   a,(hl)
        pop  bc
        pop  hl
        and  63
        cp   e
        ld   a,d
        jr   z,me_au5
        inc  d
        jr   me_au2
me_au4: pop  hl                         ; nouvelle ; au-dela de 16, l'entree 15
        push hl
        ld   a,c
        cp   16
        jr   c,me_au6
        ld   a,15
        jr   me_au5
me_au6: ld   e,a
        ld   a,l
        and  31
        ld   d,a
        push hl
        ld   a,m4ec_carte+32 & 255
        add  a,e
        ld   l,a
        ld   h,m4ec_carte/256
        ld   (hl),d
        pop  hl
        ld   a,e
        pop  hl
        pop  de
        pop  bc
        inc  c
        jr   me_au7
me_au5: pop  hl
        pop  de
        pop  bc
me_au7: ld   (de),a
        inc  de
        inc  hl
        djnz me_au1
        ret

; ---------------------------------------------------------------- VDP
me_libre:
        ld   a,2
        di
        out  ($99),a
        ld   a,$8F
        out  ($99),a
        nop
        nop
        in   a,($99)
        rrca
        ld   a,0
        out  ($99),a
        ld   a,$8F
        out  ($99),a
        ei
        jr   c,me_libre
        ret
me_lance:
        call me_libre
        ld   b,32
        ld   a,17
        call m4ec_reg
        ld   hl,m4ec_cmd
        ld   bc,15*256+$9B
        otir
        ret
; Adresse VRAM d'ecriture : C = bits 16-14, HL = les 14 autres
me_adr: di
        ld   a,c
        out  ($99),a
        ld   a,$8E
        out  ($99),a
        ld   a,l
        out  ($99),a
        ld   a,h
        and  $3F
        or   $40
        out  ($99),a
        ei
        ret

; ---------------------------------------------------------------- cases changees
m4ec_dessine:
        call me_sprites
        ld   a,1
        ld   (m4ec_rang),a
        ld   a,(m4ec_x)
        rrca
        rrca
        and  $3E
        ld   hl,m4ec_colx
        cp   (hl)
        ld   (hl),a
        call nz,m4ec_tout
        ld   a,(m4ec_plein)
        or   a
        jp   nz,me_premier
        ld   hl,m4ec_vu
        ld   d,M4EC_NAMES/256
me_d0:  ld   ixl,0                      ; debut de la rangee, octet bas
        ld   a,h                        ; quatre rangees intactes ?
        add  a,(M4EC_SALE&255)-m4ec_vu/256
        ld   c,a
        ld   b,M4EC_SALE/256
        ld   a,(bc)
        or   a
        jr   z,me_d6
        xor  a
        ld   (bc),a
me_d1:  ld   a,(m4ec_colx)
        neg
        and  $3E
        ld   c,a
        ld   b,32
me_d2:  ld   a,c
        or   ixl
        ld   e,a
        ld   a,(de)
        cp   (hl)
        jp   nz,me_d4
        inc  e
        inc  l
        ld   a,(de)
        cp   (hl)
        jp   nz,me_d3
me_d5:  inc  l
        ld   a,c
        add  a,2
        and  $3E
        ld   c,a
        djnz me_d2
        ld   a,ixl
        add  a,64
        ld   ixl,a
        jr   nz,me_d1
        inc  h
me_d7:  inc  d
        ld   a,d
        cp   M4EC_NAMES/256+7
        jr   nz,me_d0
me_d8:
IFDEF M4EC_COPIES
        ld   hl,m4ec_refait
        ld   a,(hl)
        ld   (hl),0
        or   a
        jp   nz,me_compose
ENDIF
        ret
me_d6:  inc  h
        jr   me_d7
; Premier dessin : toutes les cases, sans comparer. Les cases vides sont deja faites
me_premier:
        ld   hl,$FFFF
        ld   (m4ec_blanc),hl
        xor  a
        ld   (m4ec_blanc+2),a
        call me_to0
        ld   a,(m4ec_colx)
        neg
        and  $3E
        ld   e,a
        ld   d,M4EC_NAMES/256
        ld   hl,m4ec_vu
me_pr1: push hl                         ; IXL <> 0 : des sprites couvrent cette rangee
        ld   a,h
        sub  m4ec_vu/256
        ld   h,a
        add  hl,hl
        add  hl,hl
        add  hl,hl
        add  hl,hl
        ld   l,h
        ld   h,0
        ld   bc,m4ec_sous
        add  hl,bc
        ld   a,(hl)
        inc  hl
        or   (hl)
        inc  hl
        or   (hl)
        inc  hl
        or   (hl)
        ld   ixl,a
        pop  hl
        or   a
        call z,me_deja
        jr   z,me_pr6b
        ld   ixh,32
me_pr2: ld   a,(de)
        ld   c,a
        ld   (hl),a
        inc  e
        inc  l
        ld   a,(de)
        ld   b,a
        ld   (hl),a
        inc  l
        inc  e
        ld   a,e
        and  $3F
        jr   nz,me_pr3
        ld   a,e
        sub  64
        ld   e,a
me_pr3: ld   a,ixl
        or   a
        jr   nz,me_pr4
        ld   a,(m4ec_blanc)
        cp   c
        jr   nz,me_pr4
        ld   a,(m4ec_blanc+1)
        cp   b
        jr   z,me_pr6
me_pr4: push hl
        push de
        push ix
        push bc
        dec  l
        dec  l
        ld   a,h
        sub  m4ec_vu/256
        ld   h,a                        ; HL = 2 x case, BC = nom
        ld   a,ixl
        or   a
        push af
        call nz,me_case
        pop  af
        call z,me_c1
        pop  bc
        ld   hl,m4ec_blanc+2
        ld   a,(hl)
        ld   (hl),0
        or   a
        jr   z,me_pr5
        ld   (m4ec_blanc),bc
me_pr5: pop  ix
        pop  de
        pop  hl
me_pr6: dec  ixh
        jr   nz,me_pr2
me_pr6b:
        ld   a,l
        or   a
        jr   nz,me_pr7
        inc  h
me_pr7: ld   a,e
        add  a,64
        ld   e,a
        jr   nc,me_pr8
        inc  d
me_pr8: ld   a,h
        cp   m4ec_vu/256+7
        jp   nz,me_pr1
        call me_suite
        jp   me_d8
; La rangee HL (noms affiches), DE (noms du jeu) est-elle celle d'une, deux ou quatre rangees plus haut, sans sprites ?
; Z : oui, elle est copiee, et HL est a la rangee suivante
me_deja:
        ld   a,(de)                     ; une rangee vide va plus vite case par case
        ld   b,a
        ld   a,(m4ec_blanc)
        sub  b
        jr   nz,me_dj0
        inc  a
        ret
me_dj0: ld   c,1
me_dj1: push hl
        push de
        ld   a,e
        and  $C0
        ld   e,a
        ld   l,a                        ; HL = DE - 64 x C
        ld   h,d
        ld   a,c
me_dj2: ex   af,af'
        ld   a,l
        sub  64
        ld   l,a
        jr   nc,me_dj3
        dec  h
me_dj3: ex   af,af'
        dec  a
        jr   nz,me_dj2
        ld   a,h
        cp   M4EC_NAMES/256
        jr   c,me_dj8
        ld   b,64
me_dj4: ld   a,(de)
        cp   (hl)
        jr   nz,me_dj8
        inc  de
        inc  hl
        djnz me_dj4
        pop  de
        pop  hl
        push hl
        push de
        push bc
        ld   a,h                        ; sa rangee
        sub  m4ec_vu/256
        ld   h,a
        add  hl,hl
        add  hl,hl
        ld   a,h
        ld   b,a
        sub  c
        ld   c,a                        ; B = rangee, C = modele
        add  a,a
        add  a,a
        ld   e,a
        ld   d,0
        ld   hl,m4ec_sous
        add  hl,de
        ld   a,(hl)
        inc  hl
        or   (hl)
        inc  hl
        or   (hl)
        inc  hl
        or   (hl)
        jr   nz,me_dj7
        push bc
        call me_suite
        call me_libre
        ld   b,32
        ld   a,17
        call m4ec_reg
        pop  bc
        ld   h,b
        ld   b,3
        ld   a,c
        ld   c,$9B
        ld   de,me_rangee
        add  a,a
        add  a,a
        add  a,a
        ld   l,a
        ld   a,h
        add  a,a
        add  a,a
        add  a,a
        ld   h,a                        ; L = y du modele, H = y
        xor  a
        out  ($9B),a
        out  (c),a
        out  (c),l
        out  (c),a
        out  (c),a
        out  (c),a
        out  (c),h
        ex   de,hl
        ld   b,8
        otir
        pop  bc
        pop  de
        pop  hl
        push de
        ld   e,l
        ld   d,h
me_dj5: ld   a,l                        ; ses noms affiches
        sub  64
        ld   l,a
        jr   nc,me_dj6
        dec  h
me_dj6: dec  c
        jr   nz,me_dj5
        ld   bc,64
        ldir
        ex   de,hl
        ld   a,l                        ; comme me_pr2 : H ne bouge pas encore
        or   a
        jr   nz,me_dj9
        dec  h
me_dj9: pop  de
        xor  a
        ret
me_dj7: pop  bc
me_dj8: pop  de
        pop  hl
        sla  c
        ld   a,c
        cp   8
        jp   nz,me_dj1
        or   a
        ret
me_rangee:
        defb 0,0,1, 8,0, 0,0,$D0        ; DY haut, puis 256 x 8, de page 0 a page 0
m4ec_tout:
        ld   a,7
me_to0: ld   b,7
        ld   hl,M4EC_SALE
me_to1: ld   (hl),a
        inc  hl
        djnz me_to1
        ret
me_d3:  dec  e
        dec  l
me_d4:  push bc
        push de
        push hl
        push ix
        ld   a,(de)
        ld   c,a
        ld   (hl),a
        inc  e
        inc  l
        ld   a,(de)
        ld   (hl),a
        dec  l
        ld   b,a
        ld   a,h
        sub  m4ec_vu/256
        ld   h,a                        ; HL = 2 x case, BC = nom
        call me_case
        pop  ix
        pop  hl
        pop  de
        pop  bc
        inc  l
        jp   me_d5

; Case HL / 2, nom BC
me_case:
        ld   a,(m4ec_nb)
        or   a
        jr   z,me_c1
        push hl
        call me_bit
        ld   de,m4ec_sous
        add  hl,de
        and  (hl)
        pop  hl
IFDEF M4EC_COPIES
        jr   z,me_c1
        ld   a,1
        ld   (m4ec_refait),a
        ret
ELSE
        jp   nz,me_melange
ENDIF
me_c1:
IFDEF M4EC_MIROIR
        ld   a,b                        ; miroir : la page 1 n'a que des cellules droites
        and  6
        jp   nz,me_melange
ENDIF
        ld   a,b                        ; numero de cellule : tuile + 512 x palette
        and  1
        ld   d,a
        ld   a,b
        rrca
        rrca
        and  2
        or   d
        ld   b,a
        ld   a,(m4ec_plein)
        or   a
        jr   z,me_c2
        ld   a,(m4ec_vide)
        cp   c
        jr   nz,me_c2
        ld   a,(m4ec_vide+1)
        cp   b
        jr   nz,me_c2
        ld   a,1
        ld   (m4ec_blanc+2),a
        ret
me_c2:  push hl
        ld   h,b
        ld   l,c
        add  hl,hl
        call me_bit
        ld   de,m4ec_faits
        add  hl,de
        ld   e,a
        and  (hl)
        ld   a,e
        jr   nz,me_c3
        or   (hl)
        ld   (hl),a
        push bc
        call me_tuile
        pop  bc
me_c3:  pop  hl
        ld   a,(m4ec_plein)
        or   a
        jr   z,me_copie
IFDEF M4EC_COPIES
        ld   a,(m4ec_dst)
        or   a
        jr   nz,me_copie
ENDIF
; Premier dessin : des cellules qui se suivent, dans des cases voisines, font une seule copie
        ld   a,(m4ec_suite)
        or   a
        jr   z,me_n2
        ld   a,c
        and  31
        jr   z,me_n1
        ld   a,l
        and  $3E
        jr   z,me_n1
        ex   de,hl                      ; DE = 2 x case
        ld   hl,(m4ec_suite+5)
        or   a
        sbc  hl,bc
        jr   nz,me_n0
        ld   hl,(m4ec_suite+7)
        sbc  hl,de
        ex   de,hl
        jr   nz,me_n1
        ld   a,(m4ec_suite)
        inc  a
        jr   me_n3
me_n0:  ex   de,hl
me_n1:  push hl
        push bc
        call me_suite
        pop  bc
        pop  hl
me_n2:  ld   (m4ec_suite+1),bc
        ld   (m4ec_suite+3),hl
        ld   a,1
me_n3:  ld   (m4ec_suite),a
        inc  bc
        ld   (m4ec_suite+5),bc
        inc  hl
        inc  hl
        ld   (m4ec_suite+7),hl
        ret
; Envoie la copie en attente
me_suite:
        ld   hl,m4ec_suite
        ld   a,(hl)
        or   a
        ret  z
        ld   (hl),0
        ld   bc,(m4ec_suite+1)
        ld   hl,(m4ec_suite+3)
        jr   me_cop1
; Cellule BC, page 1 -> case HL / 2, page 0
me_copie:
        ld   a,1
me_cop1:
        push af
        push hl
        push bc
        call me_libre
        ld   b,32
        ld   a,17
        call m4ec_reg
        pop  bc
        pop  hl
        ld   a,c
        and  31
        add  a,a
        add  a,a
        add  a,a
        out  ($9B),a
        xor  a
        out  ($9B),a
        ld   a,c
        and  $E0
        rrca
        rrca
        ld   d,a
        ld   a,b
        rrca
        rrca
        or   d
        out  ($9B),a
        ld   a,1
        out  ($9B),a
        ld   a,l
        and  $3E
        add  a,a
        add  a,a
        out  ($9B),a
        xor  a
        out  ($9B),a
        ld   a,l
        and  $C0
        rrca
        rrca
        rrca
        ld   d,a
        ld   a,h
        rrca
        rrca
        rrca
        or   d
        out  ($9B),a
IFDEF M4EC_COPIES
        ld   a,(m4ec_dst)
ELSE
        xor  a
ENDIF
        out  ($9B),a
        pop  af                         ; largeur : 8 x A
        rlca
        rlca
        rlca
        ld   d,a
        and  $F8
        out  ($9B),a
        ld   a,d
        and  7
        out  ($9B),a
        ld   a,8
        out  ($9B),a
        xor  a
        out  ($9B),a
        nop
        out  ($9B),a
        nop
        out  ($9B),a
        ld   a,$D0
        out  ($9B),a
        ret
; HL = 2 x numero -> HL = octet, A = bit
me_bit: ld   a,l
        rrca
        and  7
        add  hl,hl
        add  hl,hl
        add  hl,hl
        add  hl,hl
        ld   l,h
        ld   h,0
        ex   de,hl
        ld   hl,me_bits
        add  a,l
        ld   l,a
        jr   nc,me_b1
        inc  h
me_b1:  ld   a,(hl)
        ex   de,hl
        ret
me_bits:
        defb 1,2,4,8,16,32,64,128

; Convertit la cellule BC (tuile, palette) dans la page 1
me_tuile:
        ld   a,b
        and  1
        ld   h,a
        ld   l,c
        add  hl,hl
        add  hl,hl
        add  hl,hl
        add  hl,hl
        add  hl,hl
        ld   de,M4EC_TILES
        add  hl,de
        push hl
        ld   a,b                        ; vide ?
        or   a
        jr   nz,me_t1
        ld   d,32
me_t0:  or   (hl)
        inc  hl
        dec  d
        jr   nz,me_t0
        or   a
        jr   nz,me_t1
        ld   (m4ec_vide),bc
me_t1:  pop  ix
        ld   a,b
        and  2
        jr   z,me_t2
        ld   a,3
me_t2:  add  a,M4EC_TAB/256
        ld   d,a                        ; table de la palette
        ld   h,b                        ; adresse : $8000 + rangee x 1024 + colonne x 4
        ld   l,c
        ld   a,c
        and  31
        add  a,a
        add  a,a
        ld   e,a
        ld   a,l
        and  $E0
        ld   l,a
        srl  h
        rr   l
        srl  h
        rr   l
        srl  h
        rr   l
        ld   h,l
        ld   l,e
        ld   a,h
        rlca
        rlca
        and  1
        or   2
        ld   c,a
; Motif IX, table D -> adresse C, HL. Les registres secondaires servent aussi : l'interruption doit les garder
me_t3:  push de
        call me_adr
        ld   a,h                        ; ensuite, ces 14 bits suffisent a chaque ligne
        and  $3F
        or   $40
        ld   h,a
        ex   de,hl
        pop  af
        ld   h,a
        ld   b,8
        exx
        push ix
        pop  hl
me_t4:  ld   b,(hl)
        inc  hl
        ld   c,(hl)
        inc  hl
        ld   d,(hl)
        inc  hl
        ld   e,(hl)
        inc  hl
        push hl
        exx
        ld   a,e
        di
        out  ($99),a
        ld   a,d
        out  ($99),a
        ei
        ld   a,e
        add  a,128
        ld   e,a
        jr   nc,me_t5
        inc  d
me_t5:  exx
        ld   h,me_ecart/256
        REPT 4
        ld   l,e
        ld   a,(hl)
        rrca
        ld   l,d
        or   (hl)
        rrca
        ld   l,c
        or   (hl)
        rrca
        ld   l,b
        or   (hl)
        exx
        ld   l,a
        ld   a,(hl)
        out  ($98),a
        exx
        inc  h
        ENDR
        pop  hl
        exx
        dec  b
        exx
        jp   nz,me_t4
        ret

; ---------------------------------------------------------------- case sous des sprites : HL = 2 x case, BC = nom
me_melange:
        push hl
        push bc
        ld   a,b
        and  1
        ld   h,a
        ld   l,c
        add  hl,hl
        add  hl,hl
        add  hl,hl
        add  hl,hl
        add  hl,hl
        ld   de,M4EC_TILES
        add  hl,de
        pop  bc
IFDEF M4EC_MIROIR
        push bc
ENDIF
        ld   a,b
        and  8
        jr   z,me_m0
        ld   a,255
me_m0:  ld   de,m4ec_buf
        ld   b,8
me_m1:  push bc
        ldi
        ldi
        ldi
        ldi
        ld   (de),a
        inc  de
        pop  bc
        djnz me_m1
IFDEF M4EC_MIROIR
        pop  af                         ; octet haut du nom
        rra
        rra
        push af
        call c,me_mx
        pop  af
        rra
        call c,me_my
ENDIF
IFNDEF M4EC_COPIES
        pop  hl
        push hl
        ld   a,l
        and  $3E
        add  a,a
        add  a,a
        ld   c,a                        ; x de la case
        ld   a,l
        and  $C0
        srl  h
        rra
        srl  h
        rra
        srl  h
        rra
        ld   b,a                        ; y
        ld   a,(m4ec_rang)
        cp   b
        call nz,me_liste
        ld   hl,m4ec_liste
me_m2:  ld   a,(hl)
        bit  0,a
        jr   nz,me_m6
        inc  hl
        push hl
        ld   l,a
        ld   h,m4ec_spr/256
        ld   a,(hl)
        inc  a
        sub  b
        push af
        inc  l
        ld   a,(hl)                     ; x
        inc  l
        ld   e,(hl)                     ; tuile
        sub  c
        ld   d,a                        ; a droite du bord de l'ecran : pas de retour a gauche
        add  a,7
        cp   15
        jr   nc,me_m5
        ld   a,c
        or   a
        jr   nz,me_m4
        bit  7,d
        jr   nz,me_m5
me_m4:  pop  af
        push bc
        call me_pose
        pop  bc
        pop  hl
        jr   me_m2
me_m5:  pop  af
        pop  hl
        jr   me_m2
me_m6:
ENDIF
        pop  hl                         ; adresse : rangee x 1024 + colonne x 4
        ld   a,l
        and  $3E
        add  a,a
        ld   e,a
        ld   a,l
        rlca
        rlca
        and  3
        ld   l,a
        ld   a,h
        add  a,a
        add  a,a
        or   l
        add  a,a
        add  a,a
        ld   h,a
        ld   l,e
IFDEF M4EC_COPIES
        ld   a,(m4ec_dst)
        add  a,a
        ld   c,a
ELSE
        ld   c,0
ENDIF
        bit  6,h
        jr   z,me_m7
        inc  c
me_m7:  call me_libre2
        call me_adr
        ld   a,h                        ; ensuite, ces 14 bits suffisent a chaque ligne
        and  $3F
        or   $40
        ld   h,a
        ex   de,hl
        ld   b,8
        exx
        ld   hl,m4ec_buf
me_m8:  ld   b,(hl)
        inc  hl
        ld   c,(hl)
        inc  hl
        ld   d,(hl)
        inc  hl
        ld   e,(hl)
        inc  hl
        ld   a,(hl)                     ; pixels de sprites
        inc  hl
        push hl
        exx
        ld   c,a
        ld   a,e
        di
        out  ($99),a
        ld   a,d
        out  ($99),a
        ei
        ld   a,e
        add  a,128
        ld   e,a
        jr   nc,me_m9
        inc  d
me_m9:  exx
        ld   h,me_ecart/256
        REPT 4
        ld   l,e
        ld   a,(hl)
        rrca
        ld   l,d
        or   (hl)
        rrca
        ld   l,c
        or   (hl)
        rrca
        ld   l,b
        or   (hl)
        exx
        ld   l,a
        xor  a
        sla  c
        rla
        sla  c
        rla
        add  a,M4EC_TAB/256
        ld   h,a
        ld   a,(hl)
        out  ($98),a
        exx
        inc  h
        ENDR
        pop  hl
        exx
        dec  b
        exx
        jp   nz,me_m8
        ret
IFDEF M4EC_MIROIR
me_mx:  ld   hl,m4ec_buf                ; gauche-droite
        ld   c,8
me_mx1: ld   d,4
me_mx2: ld   a,(hl)
        ld   b,8
me_mx3: rla
        rr   e
        djnz me_mx3
        ld   (hl),e
        inc  hl
        dec  d
        jr   nz,me_mx2
        inc  hl
        dec  c
        jr   nz,me_mx1
        ret
me_my:  ld   hl,m4ec_buf                ; haut-bas : 4 echanges de lignes
        ld   de,m4ec_buf+35
        ld   c,4
me_my1: ld   b,5
me_my2: push bc
        ld   a,(de)
        ld   c,(hl)
        ld   (hl),a
        ld   a,c
        ld   (de),a
        inc  hl
        inc  de
        pop  bc
        djnz me_my2
        ex   de,hl
        push bc
        ld   bc,-10
        add  hl,bc
        pop  bc
        ex   de,hl
        dec  c
        jr   nz,me_my1
        ret
ENDIF
me_libre2:                              ; une copie en cours pourrait finir apres nous dans cette case
        push bc
        push hl
        call me_libre
        pop  hl
        pop  bc
        ret

IFDEF M4EC_COPIES
; ---------------------------------------------------------------- cases couvertes : fond, puis sprites, puis montrer
me_compose:
        ld   a,3
        ld   (m4ec_dst),a
        call me_tour
        ld   ix,m4ec_spr+252            ; le premier sprite est au-dessus : le poser en dernier
        ld   b,64
        ld   c,8                        ; C = largeur : des tuiles qui se suivent, cote a cote, font une seule copie
me_co1: push bc
        ld   a,(ix+0)
        cp   $E0
        jr   c,me_co2
        cp   $F8
        jr   c,me_co3
me_co2: push bc
        call me_motif
        pop  bc
        ld   a,b                        ; le precedent est-il juste a gauche ?
        dec  a
        jr   z,me_co4
        ld   a,(ix+0)
        cp   (ix-4)
        jr   nz,me_co4
        ld   a,(ix+1)
        sub  8
        jr   c,me_co4
        cp   (ix-3)
        jr   nz,me_co4
        ld   a,(ix+2)
        and  31
        jr   z,me_co4
        ld   a,(ix+2)
        dec  a
        cp   (ix-2)
        jr   nz,me_co4
        pop  bc
        ld   a,c
        add  a,8
        ld   c,a
        jr   me_co5
me_co4: call me_pose
me_co3: pop  bc
        ld   c,8
me_co5: ld   de,-4
        add  ix,de
        djnz me_co1
        xor  a
        ld   (m4ec_dst),a
        ld   hl,m4ec_sous               ; page 3 -> page 0, par rangees de cases voisines
        ld   d,0                        ; ligne
me_cg1: ld   e,0                        ; colonne x 8
me_cg2: ld   b,8
        ld   c,(hl)
        ld   a,c
        or   a
        jr   nz,me_cg3
        ld   a,e
        add  a,64
        ld   e,a
        jr   me_cg6
me_cg3: srl  c
        jr   nc,me_cg5
        push hl
        push bc
        ld   hl,m4ec_cmd
        ld   (hl),e                     ; SX
        inc  hl
        ld   (hl),0
        inc  hl
        ld   (hl),d
        inc  hl
        ld   (hl),3
        inc  hl
        ld   (hl),e
        inc  hl
        ld   (hl),0
        inc  hl
        ld   (hl),d
        inc  hl
        ld   (hl),0
        pop  bc
        ld   l,0
me_cg4: ld   a,l                        ; voisines de droite, dans le meme octet
        add  a,8
        ld   l,a
        ld   a,e
        add  a,8
        ld   e,a
        dec  b
        jr   z,me_cg7
        srl  c
        jr   c,me_cg4
        ld   a,e
        add  a,8
        ld   e,a
        dec  b
me_cg7: ld   a,l
        ld   (m4ec_cmd+8),a
        ld   a,8
        ld   (m4ec_cmd+10),a
        push bc
        push de
        ld   a,$D0
        call me_uv2
        pop  de
        pop  bc
        pop  hl
        ld   a,b
        or   a
        jr   nz,me_cg3
        jr   me_cg6
me_cg5: ld   a,e
        add  a,8
        ld   e,a
        djnz me_cg3
me_cg6: inc  hl
        ld   a,e
        or   a
        jr   nz,me_cg2
        ld   a,d
        add  a,8
        ld   d,a
        cp   224
        jr   nz,me_cg1
        ret
; Pour chaque case couverte : son fond en page 3
me_tour:
        ld   hl,m4ec_sous
        ld   de,0                       ; 2 x case
me_to2: ld   a,(hl)
        or   a
        jr   z,me_to5
        ld   b,8
me_to3: rrca
        push af
        push bc
        push de
        push hl
        call c,me_une
        pop  hl
        pop  de
        pop  bc
        pop  af
        inc  de
        inc  de
        djnz me_to3
        jr   me_to6
me_to5: ld   a,e
        add  a,16
        ld   e,a
        jr   nc,me_to6
        inc  d
me_to6: inc  l
        ld   a,l
        cp   m4ec_sous+112 & 255
        jr   nz,me_to2
        ret
me_une: ld   hl,m4ec_vu
        add  hl,de
        ld   c,(hl)
        inc  l
        ld   b,(hl)
        ex   de,hl
IFDEF M4EC_MIROIR
        ld   a,b
        and  6
        jp   nz,me_melange
ENDIF
        ld   a,b
        and  1
        ld   d,a
        ld   a,b
        rrca
        rrca
        and  2
        or   d
        ld   b,a
        jp   me_c2
; Commande A, copie vers la droite et vers le bas
me_uv2: ld   (m4ec_cmd+14),a
        xor  a
        ld   (m4ec_cmd+9),a
        ld   (m4ec_cmd+11),a
        ld   (m4ec_cmd+13),a
        jp   me_lance

; Sprite IX : sa tuile en page 2
me_motif:
        ld   a,(ix+2)                   ; sa tuile est-elle en page 2 ?
        ld   l,a
        ld   h,0
        add  hl,hl
        call me_bit
        ld   de,m4ec_fspr
        add  hl,de
        ld   e,a
        and  (hl)
        ret  nz
        ld   a,e
        or   (hl)
        ld   (hl),a
        call me_libre
        push ix
        ld   a,(ix+2)
        ld   l,a
        ld   h,0
        add  hl,hl
        add  hl,hl
        add  hl,hl
        add  hl,hl
        add  hl,hl
        ld   de,M4EC_TILES
        add  hl,de
        push hl
        pop  ix
        ld   l,a                        ; adresse : $10000 + rangee x 1024 + colonne x 4
        rlca
        rlca
        rlca
        and  7
        add  a,a
        add  a,a
        ld   h,a
        ld   a,l
        and  31
        add  a,a
        add  a,a
        ld   l,a
        ld   d,M4EC_TAB/256+1
        ld   c,4
        call me_t3
        pop  ix
        ret
; Sprite IX : y, x, tuile, et ses voisins de droite, C pixels en tout -> page 3
me_pose:
        ld   b,c
        ld   c,0                        ; C = lignes cachees en haut
        ld   a,(ix+0)
        inc  a
        cp   $F9
        jr   c,me_po2
        neg
        ld   c,a
        xor  a
me_po2: ld   hl,m4ec_cmd+6
        ld   (hl),a                     ; DY
        inc  hl
        ld   (hl),3
        ld   a,8
        sub  c
        ld   (m4ec_cmd+10),a            ; NY
        ld   a,(ix+2)
        and  $E0
        rrca
        rrca
        add  a,c
        ld   hl,m4ec_cmd+2              ; SY
        ld   (hl),a
        inc  hl
        ld   (hl),2
        inc  hl
        ld   a,(ix+1)
        ld   (hl),a                     ; DX
        inc  hl
        ld   (hl),0
        neg
        jr   z,me_po3
        cp   b
        jr   c,me_po4
me_po3: ld   a,b
me_po4: ld   (m4ec_cmd+8),a             ; NX : pas de retour a gauche
        ld   a,(ix+2)
        and  31
        add  a,a
        add  a,a
        add  a,a
        ld   (m4ec_cmd),a               ; SX
        xor  a
        ld   (m4ec_cmd+1),a
        ld   a,$98                      ; LMMM, transparent
        jp   me_uv2
ELSE
; Sprite de tuile E pose dans m4ec_buf, decale de A lignes et D colonnes
me_pose:
        ld   c,a
        ld   l,e
        ld   h,0
        add  hl,hl
        add  hl,hl
        add  hl,hl
        add  hl,hl
        add  hl,hl
        push de
        ld   de,M4EC_TILES
        add  hl,de
        ld   ix,m4ec_buf
        bit  7,c
        jr   nz,me_p1
        ld   a,8                        ; plus bas que la case
        sub  c
        ld   b,a
        inc  c
        ld   de,5
me_p0:  dec  c
        jr   z,me_p3
        add  ix,de
        jr   me_p0
me_p1:  ld   a,c                        ; plus haut
        add  a,8
        ld   b,a
        ld   de,4
me_p2:  add  hl,de
        inc  c
        jr   nz,me_p2
me_p3:  pop  de                         ; D = colonnes, B = lignes
me_p4:  push bc
        ld   a,d
        ld   b,(hl)
        inc  hl
        ld   c,(hl)
        inc  hl
        push de
        ld   d,(hl)
        inc  hl
        ld   e,(hl)
        inc  hl
        push hl
        or   a
        jr   z,me_p7
        jp   m,me_p6
me_p5:  srl  b
        srl  c
        srl  d
        srl  e
        dec  a
        jr   nz,me_p5
        jr   me_p7
me_p6:  sla  b
        sla  c
        sla  d
        sla  e
        inc  a
        jr   nz,me_p6
me_p7:  ld   a,b
        or   c
        or   d
        or   e
        ld   h,a                        ; pixels pleins
        cpl
        ld   l,a
        ld   a,(ix+0)
        and  l
        or   b
        ld   (ix+0),a
        ld   a,(ix+1)
        and  l
        or   c
        ld   (ix+1),a
        ld   a,(ix+2)
        and  l
        or   d
        ld   (ix+2),a
        ld   a,(ix+3)
        and  l
        or   e
        ld   (ix+3),a
        ld   a,(ix+4)
        or   h
        ld   (ix+4),a
        ld   de,5
        add  ix,de
        pop  hl
        pop  de
        pop  bc
        djnz me_p4
        ret

ENDIF

; ---------------------------------------------------------------- sprites changes : leurs cases sont a refaire
me_sprites:
        xor  a
        ld   (m4ec_mode),a
        ld   (m4ec_chg),a
        ld   hl,M4EC_SAT
        ld   de,M4EC_SAT+64
        ld   ix,m4ec_spr
        ld   bc,$4000                   ; C = 1 : liste finie
me_s1:  ld   a,(hl)
        cp   $D0
        jr   nz,me_s2
        ld   c,1
me_s2:  bit  0,c
        jr   z,me_s3
        ld   a,$E0
me_s3:  cp   (ix+0)
        jr   nz,me_s4
        cp   $E0                        ; cache avant et apres
        jr   z,me_s5
        ld   a,(de)
        cp   (ix+1)
        jr   nz,me_s4
        inc  de
        ld   a,(de)
        dec  de
        cp   (ix+2)
        jr   z,me_s5
me_s4:
IFNDEF M4EC_COPIES
        push bc
        push hl
        push de
        call me_cases
        pop  de
        pop  hl
        pop  bc
ENDIF
        ld   a,(hl)
        bit  0,c
        jr   z,me_s6
        ld   a,$E0
me_s6:  ld   (ix+0),a
        ld   a,(de)
        ld   (ix+1),a
        inc  de
        ld   a,(de)
        ld   (ix+2),a
        dec  de
IFNDEF M4EC_COPIES
        push bc
        push hl
        push de
        call me_cases
        pop  de
        pop  hl
        pop  bc
ENDIF
        ld   a,1
        ld   (m4ec_chg),a
me_s5:  inc  hl
        inc  de
        inc  de
        push de
        ld   de,4
        add  ix,de
        pop  de
        djnz me_s1
        ld   a,(m4ec_chg)
        or   a
        ret  z
        ld   (m4ec_mode),a              ; 1 : refaire la carte des cases couvertes
IFDEF M4EC_COPIES
        ld   (m4ec_refait),a
        ld   hl,m4ec_sous
        ld   de,m4ec_avant
        ld   bc,112
        ldir
ENDIF
        ld   hl,m4ec_sous
        ld   de,m4ec_sous+1
        ld   bc,111
        xor  a
        ld   (hl),a
        ldir
        ld   (m4ec_nb),a
        ld   ix,m4ec_spr
        ld   b,64
me_s7:  push bc
        call me_cases
        ld   de,4
        add  ix,de
        pop  bc
        djnz me_s7
IFNDEF M4EC_COPIES
        ld   hl,m4ec_spr+252
me_s13: ld   a,(hl)
        add  a,$20
        cp   $18                        ; $E0 a $F7 : cache
        ld   a,l
        jr   nc,me_s14
        sub  4
        ld   l,a
        jr   nc,me_s13
me_s14: ld   (m4ec_fin),a
ENDIF
IFDEF M4EC_COPIES
        ld   hl,m4ec_avant              ; cases que plus rien ne couvre : le decor est a remettre
        ld   de,m4ec_sous
        ld   bc,m4ec_vu
me_s8:  ld   a,(de)
        cpl
        and  (hl)
        jr   z,me_s11
        push hl
        push bc
        ld   l,a
        ld   h,M4EC_SALE/256
me_s9:  srl  l
        jr   nc,me_s10
        ld   a,$FF
        ld   (bc),a
        inc  c
        ld   (bc),a
        dec  c
        push hl
        ld   a,b
        add  a,(M4EC_SALE&255)-m4ec_vu/256
        ld   l,a
        ld   (hl),h
        pop  hl
me_s10: inc  c
        inc  c
        ld   a,l
        or   a
        jr   nz,me_s9
        pop  bc
        pop  hl
me_s11: ld   a,c
        add  a,16
        ld   c,a
        jr   nc,me_s12
        inc  b
me_s12: inc  hl
        inc  de
        ld   a,e
        cp   m4ec_sous+112 & 255
        jr   nz,me_s8
        ret
; Le sprite IX -> ses cases dans m4ec_sous : 4 octets par rangee
me_cases:
        ld   a,(ix+0)
        cp   $E0
        jr   c,me_k1
        cp   $F8
        ret  c
me_k1:  ld   a,1
        ld   (m4ec_nb),a
        ld   a,(ix+0)
        inc  a
        ld   d,a
        and  $F8
        rrca
        ld   l,a                        ; 4 x rangee
        ld   a,(ix+1)
        ld   e,a
        rlca
        rlca
        and  3
        or   l
        add  a,m4ec_sous & 255
        ld   l,a
        ld   h,m4ec_sous/256
        ld   a,e
        rrca
        rrca
        rrca
        and  7
        ld   b,a
        ld   a,1
        jr   z,me_k3
me_k2:  add  a,a
        djnz me_k2
me_k3:  ld   c,a                        ; C = sa case, B = celle de droite si elle est dans l'octet suivant
        ld   a,e
        and  7
        jr   z,me_k4
        ld   a,c
        add  a,a
        jr   nc,me_k5
        ld   a,e                        ; pas de retour a gauche
        cp   $F8
        jr   nc,me_k4
        inc  b
        xor  a
me_k5:  or   c
        ld   c,a
me_k4:  ld   a,d
        cp   224
        ret  z
        jr   c,me_k6
        ld   a,l                        ; $F9 a $FF : rangee -1, seulement la suivante
        add  a,4
        sub  128
        ld   l,a
        jr   me_k7
me_k6:  call me_k7
        ld   a,d
        and  7
        ret  z
        ld   a,d
        cp   216
        ret  nc
        ld   a,l
        add  a,4
        ld   l,a
me_k7:  ld   a,(hl)
        or   c
        ld   (hl),a
        ld   a,b
        or   a
        ret  z
        inc  l
        or   (hl)
        ld   (hl),a
        dec  l
        ret
ELSE
        ret
; Les cases du sprite IX
me_cases:
        ld   a,(ix+0)
        cp   $E0
        jr   c,me_k1
        cp   $F8
        ret  c
me_k1:  inc  a
        ld   d,a
        call me_k2
        ld   a,d
        and  7
        ret  z
        ld   a,d
        add  a,8
        ld   d,a
me_k2:  ld   a,d                        ; une rangee
        cp   224
        ret  nc
        and  $F8
        ld   l,a
        ld   h,0
        add  hl,hl
        add  hl,hl
        add  hl,hl                      ; rangee x 64
        ld   a,(ix+1)
        rrca
        rrca
        and  $3E
        or   l
        ld   l,a
        call me_k3
        ld   a,(ix+1)
        and  7
        ret  z
        ld   a,l
        and  $3E
        cp   $3E
        ret  z
        inc  l
        inc  l
me_k3:  ld   a,(m4ec_mode)
        or   a
        jr   nz,me_k4
        push hl
        ld   bc,m4ec_vu
        add  hl,bc
        ld   (hl),$FF
        inc  l
        ld   (hl),$FF
        ld   a,h
        add  a,(M4EC_SALE&255)-m4ec_vu/256
        ld   l,a
        ld   h,M4EC_SALE/256
        ld   (hl),h
        pop  hl
        ret
me_k4:  ld   (m4ec_nb),a
        push hl
        push de
        call me_bit
        ld   de,m4ec_sous
        add  hl,de
        or   (hl)
        ld   (hl),a
        pop  de
        pop  hl
        ret

ENDIF
; ---------------------------------------------------------------- palette et defilement
m4ec_montre:
        ex   de,hl
        ld   a,(m4ec_x)                 ; 0 a 7 pixels vers la droite ; les colonnes entieres sont redessinees
        and  7
        ld   hl,m4ec_xvu
        cp   (hl)
        jr   z,me_x1
        ld   (hl),a
        neg
        and  15
        ld   b,a
        ld   a,18
        call m4ec_reg
me_x1:  ld   a,(m4ec_y)                 ; la SMS replie a 224 lignes, le MSX a 256
        cp   33
        jr   c,me_x5
        add  a,32
me_x5:  ld   b,a
        ld   a,23
        call m4ec_reg
        ld   a,(m4ec_coupe)
        or   a
        jr   nz,me_deux
        ld   hl,m4ec_pal
        ld   bc,m4ec_carte+32
me_x2:  ld   a,(bc)                     ; couleur SMS de cette entree
        add  a,e
        push de
        ld   e,a
        jr   nc,me_x3
        inc  d
me_x3:  ld   a,(de)
        pop  de
        and  63
        cp   (hl)
        jr   z,me_x4
        ld   (hl),a
        push hl
        push bc
        push de
        push af
        ld   a,l
        sub  m4ec_pal & 255
        ld   b,a
        ld   a,16
        call m4ec_reg
        pop  af
        add  a,a
        ld   l,a
        ld   h,m4ec_couleurs/256
        ld   a,(hl)
        out  ($9A),a
        inc  hl
        ld   a,(hl)
        out  ($9A),a
        pop  de
        pop  bc
        pop  hl
me_x4:  inc  hl
        inc  bc
        ld   a,l
        cp   (m4ec_pal & 255)+16
        jr   nz,me_x2
        ret

; ---------------------------------------------------------------- deux palettes
; L'interruption envoie m4ec_haut au VBlank et m4ec_bas a la ligne de coupure : une image de retard sur le jeu.
me_deux:
        ld   b,a
        ld   a,19                       ; comptee en lignes de VRAM : la coupure suit le defilement
        call m4ec_reg
        ld   hl,m4ec_haut
        ld   bc,m4ec_carte+32
        call me_cv
        ld   hl,m4ec_bas
        ld   bc,m4ec_carte2
        call me_cv
        ld   hl,m4ec_arme
        ld   a,(hl)
        or   a
        ret  nz
        di
        ld   (hl),1
        call mi_s1                      ; oublie une ancienne coupure
        ld   a,$16
        out  ($99),a
        ld   a,$80
        out  ($99),a
        ei
        ret

me_cv:  ld   ixl,16                     ; 16 couleurs de la palette DE, choisies par BC -> HL
me_cv1: ld   a,(bc)
        inc  bc
        push bc
        add  a,e
        ld   c,a
        ld   a,d
        adc  a,0
        ld   b,a
        ld   a,(bc)
        and  63
        add  a,a
        ld   c,a
        ld   b,m4ec_couleurs/256
        ld   a,(bc)
        ld   (hl),a
        inc  hl
        inc  c
        ld   a,(bc)
        ld   (hl),a
        inc  hl
        pop  bc
        dec  ixl
        jr   nz,me_cv1
        ret

mi_s1:  ld   a,1                        ; B = S#1, interruptions coupees
        out  ($99),a
        ld   a,$8F
        out  ($99),a
        nop
        nop
        in   a,($99)
        ld   b,a
        xor  a
        out  ($99),a
        ld   a,$8F
        out  ($99),a
        ret

m4ec_isr:
        ld   a,(m4ec_arme)
        or   a
        jr   nz,mi_1
        in   a,($99)
        ret
mi_1:   call mi_s1
        rrc  b
        jr   nc,mi_2
        ld   hl,m4ec_bas
        call mi_pal
        xor  a
        ret
mi_2:   in   a,($99)
        or   a
        ret  p
        ld   hl,m4ec_haut
mi_pal: ld   c,a
        xor  a
        out  ($99),a
        ld   a,$90
        out  ($99),a
        ld   a,c
        ld   bc,32*256+$9A
        otir
        ret

; IX = cle de l'ecran
me_coupe:
        ld   hl,m4ec_coupes
        ld   b,(hl)
        inc  hl
        inc  b
        jr   me_cp2
me_cp1: ld   a,(hl)
        inc  hl
        cp   ixl
        jr   nz,me_cp3
        ld   a,(hl)
        cp   ixh
        jr   z,me_cp4
me_cp3: ld   de,18
        add  hl,de
me_cp2: djnz me_cp1
m4ec_uni:
        xor  a
        ld   (m4ec_coupe),a
        ld   hl,m4ec_arme
        cp   (hl)
        ret  z
        ld   a,i                ; relu si P/V = 0 : une interruption prise pendant LD A,I le met a 0 a tort (Z80 NMOS)
        jp   pe,ldai_2
        ld   a,i
ldai_2:
        push af
        di
        ld   (hl),0
        ld   a,$06
        out  ($99),a
        ld   a,$80
        out  ($99),a
        pop  af
        jp   po,me_un1
        ei
me_un1: ld   hl,m4ec_pal                ; tout est a renvoyer
        ld   b,16
me_un2: ld   (hl),255
        inc  hl
        djnz me_un2
        ret
me_cp4: inc  hl
        ld   de,m4ec_coupe
        ld   bc,17
        ldir
        ret

IFNDEF M4EC_COPIES
; Les sprites qui touchent les cases d'ordonnee B. Ceux d'ordonnee $E0 a $F7, hors ecran, n'en touchent aucune
me_liste:
        ld   a,b
        ld   (m4ec_rang),a
        ld   de,m4ec_liste
        ld   a,(m4ec_fin)
        ld   l,a
        ld   h,m4ec_spr/256
me_l1:  ld   a,(hl)
        inc  a
        sub  b
        add  a,7
        cp   15
        ld   a,l
        jr   nc,me_l2
        ld   (de),a
        inc  de
me_l2:  sub  4
        ld   l,a
        jr   nc,me_l1
        ld   a,1
        ld   (de),a
        ret
ENDIF

; Un octet de plan -> les bits de deux pixels voisins, en 7 et 3 : une page par paire de pixels
        align 256
me_ecart:
        defb 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
        defb 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
        defb 8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8
        defb 8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8
        defb 128,128,128,128,128,128,128,128,128,128,128,128,128,128,128,128,128,128,128,128,128,128,128,128,128,128,128,128,128,128,128,128
        defb 128,128,128,128,128,128,128,128,128,128,128,128,128,128,128,128,128,128,128,128,128,128,128,128,128,128,128,128,128,128,128,128
        defb 136,136,136,136,136,136,136,136,136,136,136,136,136,136,136,136,136,136,136,136,136,136,136,136,136,136,136,136,136,136,136,136
        defb 136,136,136,136,136,136,136,136,136,136,136,136,136,136,136,136,136,136,136,136,136,136,136,136,136,136,136,136,136,136,136,136
        defb 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8
        defb 128,128,128,128,128,128,128,128,128,128,128,128,128,128,128,128,136,136,136,136,136,136,136,136,136,136,136,136,136,136,136,136
        defb 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8
        defb 128,128,128,128,128,128,128,128,128,128,128,128,128,128,128,128,136,136,136,136,136,136,136,136,136,136,136,136,136,136,136,136
        defb 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8
        defb 128,128,128,128,128,128,128,128,128,128,128,128,128,128,128,128,136,136,136,136,136,136,136,136,136,136,136,136,136,136,136,136
        defb 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8
        defb 128,128,128,128,128,128,128,128,128,128,128,128,128,128,128,128,136,136,136,136,136,136,136,136,136,136,136,136,136,136,136,136
        defb 0,0,0,0,8,8,8,8,128,128,128,128,136,136,136,136,0,0,0,0,8,8,8,8,128,128,128,128,136,136,136,136
        defb 0,0,0,0,8,8,8,8,128,128,128,128,136,136,136,136,0,0,0,0,8,8,8,8,128,128,128,128,136,136,136,136
        defb 0,0,0,0,8,8,8,8,128,128,128,128,136,136,136,136,0,0,0,0,8,8,8,8,128,128,128,128,136,136,136,136
        defb 0,0,0,0,8,8,8,8,128,128,128,128,136,136,136,136,0,0,0,0,8,8,8,8,128,128,128,128,136,136,136,136
        defb 0,0,0,0,8,8,8,8,128,128,128,128,136,136,136,136,0,0,0,0,8,8,8,8,128,128,128,128,136,136,136,136
        defb 0,0,0,0,8,8,8,8,128,128,128,128,136,136,136,136,0,0,0,0,8,8,8,8,128,128,128,128,136,136,136,136
        defb 0,0,0,0,8,8,8,8,128,128,128,128,136,136,136,136,0,0,0,0,8,8,8,8,128,128,128,128,136,136,136,136
        defb 0,0,0,0,8,8,8,8,128,128,128,128,136,136,136,136,0,0,0,0,8,8,8,8,128,128,128,128,136,136,136,136
        defb 0,8,128,136,0,8,128,136,0,8,128,136,0,8,128,136,0,8,128,136,0,8,128,136,0,8,128,136,0,8,128,136
        defb 0,8,128,136,0,8,128,136,0,8,128,136,0,8,128,136,0,8,128,136,0,8,128,136,0,8,128,136,0,8,128,136
        defb 0,8,128,136,0,8,128,136,0,8,128,136,0,8,128,136,0,8,128,136,0,8,128,136,0,8,128,136,0,8,128,136
        defb 0,8,128,136,0,8,128,136,0,8,128,136,0,8,128,136,0,8,128,136,0,8,128,136,0,8,128,136,0,8,128,136
        defb 0,8,128,136,0,8,128,136,0,8,128,136,0,8,128,136,0,8,128,136,0,8,128,136,0,8,128,136,0,8,128,136
        defb 0,8,128,136,0,8,128,136,0,8,128,136,0,8,128,136,0,8,128,136,0,8,128,136,0,8,128,136,0,8,128,136
        defb 0,8,128,136,0,8,128,136,0,8,128,136,0,8,128,136,0,8,128,136,0,8,128,136,0,8,128,136,0,8,128,136
        defb 0,8,128,136,0,8,128,136,0,8,128,136,0,8,128,136,0,8,128,136,0,8,128,136,0,8,128,136,0,8,128,136
