; Decor SMS qui defile de haut en bas, sur V9938 et V9958. ASM Z80 (z88dk-z80asm), sans rien de propre a un jeu.
; S'utilise avec mode4_bg.inc, dont il remplace les colonnes : la table de noms du jeu est comparee a l'ecran, rangee par
; rangee, et seules les cases qui ont change sont redessinees. R#23 fait le reste, pour toute la hauteur d'un niveau.
; Pour un decor qui defile de gauche a droite : mode4_bg.inc seul, ou mode4_pag.inc sur MSX2.
;
; Avant inclusion des deux fichiers, definir :
;   M4VER_RAM    100 octets de RAM exclusifs, sans passer un multiple de 256
;   M4VER_VU     1 024 octets de RAM, adresse multiple de 256 : cellules affichees, 32 rangees de 32
;   M4VER_SALE   7 octets : <> 0 si une case des rangees 4n a 4n+3 a change (M4EC_SALE de sms_ports.inc)
;   M4VER_FAIT   facultatif, pour mode4_immo.inc : 128 octets, adresse multiple de 256. Mis a 1 des qu'une case est
;                dessinee ; a $40 et $60 + rangee de VRAM, premiere (255 = aucune) et derniere colonne dessinees
;   M4BG_NAMES   table de noms du jeu ; M4BG_FIXE : pas de defilement horizontal, R#25 a R#27 jamais ecrits
;
;   m4ver_init   A = registre 9 SMS (0 a 223). Apres m4bg_load. Tout est a dessiner
;   m4ver_cam    A = registre 9 SMS -> C = ligne de VRAM en haut de l'ecran : la donner a m4spr_begin et a m4bg_scroll
;   m4ver_maj    dessine ce qui a change dans les 25 rangees visibles. Banque du decor en place, interruptions permises
;   m4ver_anime  A = groupe de tuiles animees, B = phase : prise en compte au m4ver_maj suivant
;
; L'anneau SMS fait 224 lignes, celui du V9938 256 : une meme rangee SMS change donc de place en VRAM au fil du niveau,
; m4ver_rang dit laquelle s'y trouve. Le decor est dessine droit dans la page affichee : bon pour une rangee qui entre par
; le bord ou un bloc qui change, pas pour un ecran entier qui bouge.
; m4ver_maj rend la main de suite si rien n'a change ; sans case changee, il ne regarde que les numeros de rangee.
; Un autre module qui ecrit dans m4ver_rang doit mettre m4ver_fini a 255.
; 255 cellules au plus. Sans HUD verrouille. Detruisent AF, BC, DE, HL et IX.
;
; Mesure, C-BIOS MSX2 a 3,58 MHz : voir games/PenguinLand/moteur/LISEZMOI.md.

defc m4ver_r9   = M4VER_RAM             ; registre 9 de la derniere image
defc m4ver_y    = M4VER_RAM+1           ; la ligne de VRAM correspondante
defc m4ver_rang = M4VER_RAM+2           ; rangee SMS de chaque rangee de VRAM, 255 = a comparer
defc m4ver_ani  = M4VER_RAM+34          ; 1 = cette rangee contient une tuile animee
defc m4ver_grp  = M4VER_RAM+66          ; par groupe anime : premiere cellule, nombre, decalage de la phase ; 8 au plus
defc m4ver_cmd  = M4VER_RAM+90          ; DY de la rangee en cours
defc m4ver_fini = M4VER_RAM+91          ; rangee du haut, en VRAM et sur SMS, au dernier m4ver_maj ; 255 : a poser par qui touche a m4ver_rang

m4ver_init:
        ld   (m4ver_r9),a
        ld   (m4ver_y),a
        ld   a,255
        ld   (m4ver_fini),a
        ld   hl,m4ver_rang
        ld   de,m4ver_rang+1
        ld   bc,63
        ld   (hl),255
        ldir
        ld   hl,M4VER_VU
        ld   de,M4VER_VU+1
        ld   bc,1023
        ld   (hl),255
        ldir
        ld   hl,M4BG_HEAD+$48           ; groupes animes
        ld   de,m4ver_grp
        ld   b,8
mv_i1:  ld   a,(hl)
        inc  hl
        ld   (de),a
        inc  de
        ld   a,(hl)
        inc  hl
        ld   (de),a
        inc  de
        xor  a
        ld   (de),a
        inc  de
        djnz mv_i1
        ret

m4ver_cam:
        ld   hl,m4ver_r9
        ld   c,(hl)
        ld   (hl),a
        sub  c                          ; le plus court chemin sur l'anneau de 224 lignes
        jr   c,mv_c1
        cp   112
        jr   c,mv_c2
        add  a,32                       ; - 224
        jr   mv_c2
mv_c1:  cp   256-112
        jr   nc,mv_c2
        sub  32                         ; + 224
mv_c2:  inc  hl
        add  a,(hl)
        ld   (hl),a
        ld   c,a
        ret

m4ver_anime:
        ld   hl,m4ver_grp+2
        ld   e,a
        add  a,a
        add  a,e
        add  a,l
        ld   l,a
        dec  hl
        ld   e,(hl)                     ; cellules par phase
        inc  hl
        xor  a
        inc  b
        jr   mv_a2
mv_a1:  add  a,e
mv_a2:  djnz mv_a1
        cp   (hl)
        ret  z
        ld   (hl),a
        ld   a,255
        ld   (m4ver_fini),a
        ld   hl,m4ver_ani
        ld   de,m4ver_rang
        ld   b,32
mv_a3:  bit  0,(hl)
        jr   z,mv_a4
        ld   a,255
        ld   (de),a
mv_a4:  inc  hl
        inc  de
        djnz mv_a3
        ret

m4ver_maj:
        ld   hl,(M4VER_SALE)            ; rien de change et memes rangees : le cas courant
        ld   a,h
        or   l
        ld   hl,(M4VER_SALE+2)
        or   h
        or   l
        ld   hl,(M4VER_SALE+4)
        or   h
        or   l
        ld   hl,M4VER_SALE+6
        or   (hl)
        ld   b,a                        ; B <> 0 : des cases ont change
        ld   c,a
        ld   hl,m4ver_fini
        ld   a,(m4ver_y)
        and  $F8
        cp   (hl)
        ld   (hl),a
        jr   z,mv_m8
        ld   c,1
mv_m8:  inc  hl
        ld   a,(m4ver_r9)
        and  $F8
        cp   (hl)
        ld   (hl),a
        jr   nz,mv_m9
        ld   a,c
        or   a
        ret  z
mv_m9:  ld   a,b
        or   a
        jr   nz,mv_m0
        call mv_haut                    ; seulement des rangees entrees ou a refaire
mv_v1:  ld   a,m4ver_rang & 255
        add  a,e
        ld   l,a
        ld   a,(hl)
        cp   d
        call nz,mv_v2
        inc  e
        res  5,e
        inc  d
        ld   a,d
        cp   28
        jr   nz,mv_v3
        ld   d,0
mv_v3:  djnz mv_v1
        ret
mv_v2:  ld   (hl),d
        push bc
        push de
        call mv_ligne
        pop  de
        pop  bc
        ld   h,m4ver_rang/256
        ret
; E = rangee de VRAM du haut, D = rangee SMS, B = 25, H = page de m4ver_rang
mv_haut:
        ld   a,(m4ver_y)
        rrca
        rrca
        rrca
        and  31
        ld   e,a                        ; E = rangee de VRAM, D = rangee SMS
        ld   a,(m4ver_r9)
        rrca
        rrca
        rrca
        and  31
        ld   d,a
        ld   b,25
        ld   h,m4ver_rang/256
        ret
mv_m0:  call mv_haut
mv_m1:  ld   a,m4ver_rang & 255
        add  a,e
        ld   l,a
        ld   h,m4ver_rang/256
        ld   a,(hl)
        cp   d
        jr   nz,mv_m2
        call mv_sale
        jr   z,mv_m3
mv_m2:  ld   (hl),d
        push bc
        push de
        call mv_ligne
        pop  de
        pop  bc
mv_m3:  inc  e
        res  5,e
        inc  d
        ld   a,d
        cp   28
        jr   nz,mv_m4
        ld   d,0
mv_m4:  djnz mv_m1
        ld   b,7                        ; rangees cachees : a comparer quand elles reviendront
mv_m5:  ld   a,m4ver_rang & 255
        add  a,e
        ld   l,a
        ld   h,m4ver_rang/256
        ld   a,(hl)
        cp   28
        jr   nc,mv_m6
        ld   d,a
        call mv_sale
        jr   z,mv_m6
        ld   (hl),255
mv_m6:  inc  e
        res  5,e
        djnz mv_m5
        ld   hl,M4VER_SALE
        ld   b,7
        xor  a
mv_m7:  ld   (hl),a
        inc  hl
        djnz mv_m7
        ret
mv_sale:                                ; rangee SMS D changee ? Garde HL
        push hl
        ld   a,d
        rrca
        rrca
        and  7
        add  a,M4VER_SALE & 255
        ld   l,a
        ld   h,M4VER_SALE/256
        ld   a,(hl)
        pop  hl
        or   a
        ret

; Rangee SMS D -> rangee de VRAM E
mv_ligne:
        ld   a,e
        add  a,a
        add  a,a
        add  a,a
        ld   (m4ver_cmd),a
        push de
        ld   a,e
        rrca
        rrca
        rrca
        ld   e,a
        and  $E0
        ld   l,a
        ld   a,e
        and  3
        add  a,M4VER_VU/256
        ld   h,a                        ; HL = cellules affichees
        ld   a,d
        rrca
        rrca
        ld   d,a
        and  $C0
        ld   e,a
        ld   a,d
        and  7
        add  a,M4BG_NAMES/256
        ld   d,a                        ; DE = noms
        ld   a,(M4BG_HEAD+$46)          ; premiere cellule animee, 255 = aucune
        ld   ixl,a
        ld   ixh,0
mv_l1:                                  ; quatre cases par tour
        ld   a,(de)
        ld   c,a
        inc  e
        ld   a,(de)
        inc  e
        and  $0F
        or   M4BG_TABLE/256
        ld   b,a
        ld   a,(bc)
        cp   ixl
        call nc,mv_groupe
        cp   (hl)
        call nz,mv_neuve
        inc  l
        ld   a,(de)
        ld   c,a
        inc  e
        ld   a,(de)
        inc  e
        and  $0F
        or   M4BG_TABLE/256
        ld   b,a
        ld   a,(bc)
        cp   ixl
        call nc,mv_groupe
        cp   (hl)
        call nz,mv_neuve
        inc  l
        ld   a,(de)
        ld   c,a
        inc  e
        ld   a,(de)
        inc  e
        and  $0F
        or   M4BG_TABLE/256
        ld   b,a
        ld   a,(bc)
        cp   ixl
        call nc,mv_groupe
        cp   (hl)
        call nz,mv_neuve
        inc  l
        ld   a,(de)
        ld   c,a
        inc  e
        ld   a,(de)
        inc  e
        and  $0F
        or   M4BG_TABLE/256
        ld   b,a
        ld   a,(bc)
        cp   ixl
        call nc,mv_groupe
        cp   (hl)
        call nz,mv_neuve
        inc  l
        ld   a,e
        and  63
        jp   nz,mv_l1
        pop  de
        ld   a,m4ver_ani & 255
        add  a,e
        ld   l,a
        ld   h,m4ver_ani/256
        ld   a,ixh
        ld   (hl),a
        ret

; Cellule animee A, phase 0 -> la meme dans la phase en cours. Garde BC, DE, HL
mv_groupe:
        ld   ixh,1
        push hl
        push bc
        ld   c,a
        ld   hl,m4ver_grp
        ld   b,8
mv_g1:  ld   a,c
        sub  (hl)
        inc  hl
        jr   c,mv_g2
        cp   (hl)
        jr   nc,mv_g2
        inc  hl
        ld   a,c
        add  a,(hl)
        jr   mv_g3
mv_g2:  inc  hl
        inc  hl
        djnz mv_g1
        ld   a,c
mv_g3:  pop  bc
        pop  hl
        ret

; Nouvelle cellule A dans la colonne L & 31 de la rangee en cours. Garde BC, DE et HL
mv_neuve:
        ld   (hl),a
mv_case:
        push bc
        ld   b,a
IFDEF M4VER_FAIT
        push hl
        ld   a,l
        and  31
        ld   c,a
        ld   hl,M4VER_FAIT
        ld   (hl),1
        ld   a,(m4ver_cmd)
        rrca
        rrca
        rrca
        or   $40
        ld   l,a
        ld   a,c
        cp   (hl)                       ; premiere colonne
        jr   nc,mv_f1
        ld   (hl),a
mv_f1:  set  5,l
        cp   (hl)                       ; derniere : la rangee est dessinee de gauche a droite
        jr   c,mv_f2
        ld   (hl),a
mv_f2:  pop  hl
ENDIF
mv_s1:  ld   a,2                        ; S#2 : copie en cours ?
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
        jr   c,mv_s1
        ld   a,32
        di
        out  ($99),a
        ld   a,$91
        out  ($99),a
        ei
        ld   a,b
        add  a,a
        add  a,a
        add  a,a
        out  ($9B),a                    ; SX
        xor  a
        out  ($9B),a
        ld   a,b
        rrca
        rrca
        and  $38
        out  ($9B),a                    ; SY, page 1
        ld   a,1
        out  ($9B),a
        ld   a,l
        add  a,a
        add  a,a
        add  a,a
        out  ($9B),a                    ; DX
        xor  a
        out  ($9B),a
        ld   a,(m4ver_cmd)
        out  ($9B),a                    ; DY
        ld   bc,$0800
        ld   a,c
        out  ($9B),a
        ld   a,b
        out  ($9B),a                    ; NX, NY
        ld   a,c
        out  ($9B),a
        ld   a,b
        out  ($9B),a
        ld   a,c
        out  ($9B),a
        nop
        out  ($9B),a
        nop
        out  ($9B),a
        ld   a,$D0                      ; HMMM
        out  ($9B),a
        pop  bc
        ret
