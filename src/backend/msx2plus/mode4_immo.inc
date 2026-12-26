; Objets immobiles dessines dans le decor, sans liste preparee : tout objet reste a la meme place deux images de suite quitte
; les sprites, et y revient des qu'il bouge. Textes, chiffres, objets poses, personnages a l'arret : plus de limite de 8 plans
; par ligne pour eux, et rien a refaire tant qu'ils ne changent pas. ASM Z80 (z88dk-z80asm), sans rien de propre a un jeu.
; S'utilise avec mode4_vert.inc et mode4_spr.inc ; mode4_objets.inc s'en sert seul si M4IMM_RAM est defini.
; Pour un decor qui defile en largeur : mode4_fix.inc.
;
; Avant inclusion des fichiers mode4, definir :
;   M4IMM_RAM    256 octets de RAM exclusifs, adresse multiple de 256
;   M4VER_FAIT   128 octets, adresse multiple de 256 : ce que m4ver_maj a dessine, voir mode4_vert.inc
;   B_IMMO       premiere banque des dessins (immo.bin, commun.py poses --immobiles) ; m4_bank : voir mode4_spr.inc
;
;   m4imm_load            copie les dessins en VRAM. Apres m4bg_load et m4spr_init, interruptions coupees
; puis, a chaque image construite, interruptions permises :
;   m4imm_begin  C        C = ligne de VRAM en haut de l'ecran (m4ver_cam), apres m4ver_maj
;   m4imm_put    A,HL,DE  numero du dessin, x et y signes. Rend la retenue s'il faut le montrer en sprites
;   m4imm_end             ceux qui ne sont plus donnes sont a effacer
;   m4imm_refait          si M4VER_FAIT : redessine les objets par-dessus les cases changees
; et a chaque pas du jeu, avant de decider de construire une image :
;   m4imm_efface          rend NZ si des cases sont a remettre : appeler alors m4ver_maj, puis m4imm_refait
;
; Un objet efface l'est seulement quand ses sprites sont deja montres : il ne disparait jamais. Un objet dans le decor passe
; derriere les sprites. 12 a la fois, entierement visibles. VRAM : pages 2 et 3 = dessins. Demande 128 Ko de VRAM.

defc M4IMM_N    = 12
defc m4imm_l    = M4IMM_RAM             ; numero, x, y + haut de l'ecran, etat : 0 libre, 1 a confirmer, 2 donne, 3 a effacer
defc m4imm_cmd  = M4IMM_RAM+48          ; commande du VDP, 15
defc m4imm_y0   = M4IMM_RAM+64
defc m4imm_att  = M4IMM_RAM+65          ; 1 = il y a a effacer
defc m4imm_na   = M4IMM_RAM+66          ; objets de l'image d'avant : nombre x 3
defc m4imm_nc   = M4IMM_RAM+67          ; de celle-ci
defc m4imm_bouge = M4IMM_RAM+72         ; <> 0 : l'ecran a defile
defc m4imm_av   = M4IMM_RAM+73          ; numero, x, ligne ; 30 au plus
defc m4imm_co   = M4IMM_RAM+164
defc m4imm_w    = M4IMM_RAM+68          ; dx, dy, largeur, hauteur du dessin en cours

m4imm_load:
        ld   hl,M4IMM_RAM
        ld   de,M4IMM_RAM+1
        ld   bc,255
        ld   (hl),0
        ldir
        call imm_rien
        ld   a,B_IMMO
        call m4_bank
        ld   a,($8800)                  ; nombre de banques de 128 lignes
        ld   b,a
        ld   c,4                        ; bits 16 a 14 : page 2
        ld   d,B_IMMO+1
imm_l1:  push bc
        ld   a,d
        call m4_bank
        ld   a,c
        out  ($99),a
        ld   a,$8E
        out  ($99),a
        xor  a
        out  ($99),a
        ld   a,$40
        out  ($99),a
        ld   hl,$8000
        ld   bc,$0098
        ld   e,64
imm_l2:  otir
        dec  e
        jr   nz,imm_l2
        pop  bc
        inc  c
        inc  d
        djnz imm_l1
        ret

m4imm_begin:
        ld   hl,m4imm_y0
        ld   a,c
        sub  (hl)
        ld   (hl),c
        ld   (m4imm_bouge),a
        xor  a
        ld   (m4imm_nc),a
        ld   hl,m4imm_l+3
        ld   b,M4IMM_N
imm_b1:  ld   a,(hl)
        cp   2
        jr   nz,imm_b2
        dec  (hl)
imm_b2:  ld   a,l
        add  a,4
        ld   l,a
        djnz imm_b1
        ret

m4imm_put:
        inc  h
        dec  h
        scf
        ret  nz
        ld   c,l                        ; x
        ld   b,a
        push de
        ld   a,(m4imm_y0)
        add  a,e
        ld   e,a                        ; B = numero, C = x, E = y dans la VRAM
        ld   hl,m4imm_l
        ld   d,M4IMM_N/4
        ld   a,b
imm_p0: cp   (hl)                       ; deja dans le decor ? Quatre par tour jusqu'au premier du meme numero
        jr   z,imm_pa
        inc  l
        inc  l
        inc  l
        inc  l
        cp   (hl)
        jr   z,imm_pa
        inc  l
        inc  l
        inc  l
        inc  l
        cp   (hl)
        jr   z,imm_pa
        inc  l
        inc  l
        inc  l
        inc  l
        cp   (hl)
        jr   z,imm_pa
        inc  l
        inc  l
        inc  l
        inc  l
        dec  d
        jr   nz,imm_p0
        jr   imm_pb
imm_pa: ld   a,l                        ; puis un par un
        sub  m4imm_l & 255
        rrca
        rrca
        ld   d,a
        ld   a,M4IMM_N
        sub  d
        ld   d,a
imm_p1: ld   a,(hl)
        cp   b
        jr   nz,imm_p4
        inc  l
        ld   a,(hl)
        inc  l
        cp   c
        jr   nz,imm_p4
        ld   a,(hl)
        cp   e
        jr   nz,imm_p4
        inc  l
        ld   a,(hl)
        dec  a
        jr   nz,imm_p4
        ld   a,(m4imm_bouge)            ; l'ecran a defile : est-il encore entierement visible ?
        or   a
        jr   z,imm_p2
        ex   (sp),hl
        push hl
        push bc
        ex   de,hl
        call imm_visible
        pop  bc
        pop  de
        pop  hl
        ret  c
        push de
imm_p2: ld   (hl),2
        pop  de
        or   a
        ret
imm_p4: ld   a,l
        and  $FC
        add  a,4
        ld   l,a
        dec  d
        jr   nz,imm_p1
imm_pb: ld   a,(m4imm_nc)               ; le noter pour l'image suivante
        cp   90
        jr   nc,imm_p5
        ld   l,a
        add  a,3
        ld   (m4imm_nc),a
        ld   a,l
        add  a,m4imm_co & 255
        ld   l,a
        ld   (hl),b
        inc  l
        ld   (hl),c
        inc  l
        ld   (hl),e
imm_p5: ld   a,(m4imm_na)               ; y etait-il deja a l'image d'avant ?
        ld   d,a
        ld   l,m4imm_av & 255
imm_p6: ld   a,d
        or   a
        jr   z,imm_non
        sub  3
        ld   d,a
        ld   a,(hl)
        inc  l
        cp   b
        jr   nz,imm_p7
        ld   a,(hl)
        cp   c
        jr   nz,imm_p7
        inc  l
        ld   a,(hl)
        dec  l
        cp   e
        jr   z,imm_p8
imm_p7: inc  l
        inc  l
        jr   imm_p6
imm_p8: ld   l,m4imm_l+3 & 255          ; une place libre ?
        ld   d,M4IMM_N
imm_p9: ld   a,(hl)
        or   a
        jr   z,imm_p10
        ld   a,l
        add  a,4
        ld   l,a
        dec  d
        jr   nz,imm_p9
imm_non:
        pop  de
        scf
        ret
imm_p10:
        ld   a,e
        ex   (sp),hl
        ex   de,hl
        push af
        push bc
        call imm_visible
        pop  bc
        pop  de
        ld   e,d
        pop  hl
        ret  c
        ld   (hl),2
        dec  l
        ld   (hl),e
        dec  l
        ld   (hl),c
        dec  l
        ld   (hl),b
        call imm_pose
        or   a
        ret

; Numero B, x = C, y = DE signe : retenue si une partie sort de l'ecran, ou passe la fin de la page
imm_visible:
        ld   a,b
        push bc
        push de
        call imm_fiche
        pop  de
        pop  bc
        ld   a,(m4imm_w)
        ld   l,a
        add  a,a
        sbc  a,a
        ld   h,a
        ld   a,l
        add  a,c
        ld   l,a
        ld   a,h
        adc  a,0
        scf
        ret  nz
        ld   a,(m4imm_w+2)
        dec  a
        add  a,l
        ret  c
        ld   a,(m4imm_w+1)
        ld   l,a
        add  a,a
        sbc  a,a
        ld   h,a
        add  hl,de                      ; ligne d'ecran du haut
        ld   a,h
        or   a
        scf
        ret  nz
        ld   a,(m4imm_w+3)
        add  a,l
        ret  c
        cp   193
        ccf
        ret  c
        ld   a,(m4imm_y0)
        add  a,l
        ld   l,a
        ld   a,(m4imm_w+3)              ; pas a cheval sur la fin de la page
        dec  a
        add  a,l
        ret  c
        ret

m4imm_end:
        ld   hl,m4imm_l+3
        ld   b,M4IMM_N
imm_e1:  ld   a,(hl)
        dec  a
        jr   nz,imm_e2
        ld   (hl),3
        inc  a
        ld   (m4imm_att),a
imm_e2:  ld   a,l
        add  a,4
        ld   l,a
        djnz imm_e1
        ld   a,(m4imm_nc)
        ld   (m4imm_na),a
        or   a
        ret  z
        ld   c,a
        ld   b,0
        ld   hl,m4imm_co
        ld   de,m4imm_av
        ldir
        ret

m4imm_efface:
        ld   a,(m4imm_att)
        or   a
        ret  z
        ld   a,(m4bg_dirty)             ; les sprites de remplacement ne sont pas encore montres
        dec  a
        ret  z
        xor  a
        ld   (m4imm_att),a
        ld   hl,m4imm_l+3
        ld   b,M4IMM_N
imm_f1:  ld   a,(hl)
        cp   3
        jr   nz,imm_f2
        ld   (hl),0
        push hl
        push bc
        dec  l
        ld   e,(hl)
        dec  l
        ld   c,(hl)
        dec  l
        ld   b,(hl)
        ld   (hl),0
        push de
        push bc
        ld   a,b
        call imm_fiche
        pop  bc
        pop  de
        call imm_cases
        pop  bc
        pop  hl
imm_f2:  ld   a,l
        add  a,4
        ld   l,a
        djnz imm_f1
        or   1
        ret

; Les cases d'un objet, C = x, E = y : premiere rangee E, derniere D, premiere colonne C, B colonnes
imm_bornes:
        ld   a,(m4imm_w)
        add  a,c
        ld   c,a                        ; C = premier pixel
        ld   a,(m4imm_w+1)
        add  a,e
        ld   e,a
        ld   a,(m4imm_w+3)
        dec  a
        add  a,e
        rrca
        rrca
        rrca
        and  31
        ld   d,a                        ; D = derniere rangee
        ld   a,e
        rrca
        rrca
        rrca
        and  31
        ld   e,a                        ; E = premiere
        ld   a,(m4imm_w+2)
        dec  a
        add  a,c
        rrca
        rrca
        rrca
        and  31
        ld   b,a
        ld   a,c
        rrca
        rrca
        rrca
        and  31
        ld   c,a
        ld   a,b
        sub  c
        inc  a
        ld   b,a
        ret
; Redessine le decor sous l'objet : ses seules cases, ou la rangee au prochain m4ver_maj si elle n'est pas a jour
imm_cases:
        ld   a,B_DECOR
        call m4_bank
        ld   a,(M4BG_HEAD+$46)          ; premiere cellule animee, comme mv_ligne
        ld   ixl,a
        call imm_bornes
imm_c1:  push bc
        ld   a,m4ver_rang & 255
        add  a,e
        ld   l,a
        ld   h,m4ver_rang/256
        ld   a,(hl)
        cp   28
        jr   c,imm_c4
        ld   a,255
        ld   (m4ver_fini),a
        ld   a,e
        rrca
        rrca
        rrca
        ld   l,a
        and  3
        add  a,M4VER_VU/256
        ld   h,a
        ld   a,l
        and  $E0
        or   c
        ld   l,a
imm_c2:  ld   (hl),255
        inc  l
        djnz imm_c2
imm_c3:  pop  bc
        ld   a,e
        cp   d
        ret  z
        inc  e
        jr   imm_c1
imm_c4:  push de                         ; A = rangee SMS montree en E
        rrca
        rrca
        ld   d,a
        and  $C0
        ld   l,a
        ld   a,c
        add  a,a
        or   l
        ld   l,a                        ; L = nom de la premiere case
        ld   a,d
        and  7
        add  a,M4BG_NAMES/256
        ld   d,a
        ld   a,e
        add  a,a
        add  a,a
        add  a,a
        ld   (m4ver_cmd),a
        ld   a,e
        rrca
        rrca
        rrca
        ld   h,a
        and  $E0
        or   c
        ld   e,l
        ld   l,a
        ld   a,h
        and  3
        add  a,M4VER_VU/256
        ld   h,a                        ; HL = cellules affichees, DE = noms
imm_c5:  push bc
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
        call mv_neuve
        inc  l
        pop  bc
        djnz imm_c5
        pop  de
        jr   imm_c3

m4imm_refait:
        ld   hl,m4imm_l
        ld   b,M4IMM_N
imm_r1:  push hl
        push bc
        ld   b,(hl)
        inc  l
        ld   c,(hl)
        inc  l
        ld   e,(hl)
        inc  l
        ld   a,(hl)
        dec  a                          ; 1 ou 2
        cp   2
        jr   nc,imm_r2
        push bc
        push de
        ld   a,b
        call imm_fiche
        pop  de
        pop  bc
        push bc
        push de
        call imm_bornes
        ld   a,c
        add  a,b
        ld   b,a                        ; colonnes C a B - 1
        ld   h,M4VER_FAIT/256
imm_r3: ld   a,e
        or   $40
        ld   l,a
        ld   a,(hl)                     ; premiere colonne dessinee dans cette rangee
        cp   b
        jr   nc,imm_r4
        set  5,l
        ld   a,(hl)
        cp   c
        jr   nc,imm_r5
imm_r4: ld   a,e
        inc  e
        cp   d
        jr   nz,imm_r3
        pop  de
        pop  bc
        jr   imm_r2
imm_r5: pop  de
        pop  bc
        call imm_pose
imm_r2:  pop  bc
        pop  hl
        ld   a,l
        add  a,4
        ld   l,a
        djnz imm_r1
imm_rien:                               ; plus rien de dessine
        ld   hl,M4VER_FAIT
        ld   (hl),0
        ld   l,$40
        ld   b,32
imm_n1: ld   (hl),255
        inc  l
        djnz imm_n1
        ld   b,32
imm_n2: ld   (hl),0
        inc  l
        djnz imm_n2
        ret

; Numero A -> m4imm_w, et la source dans m4imm_cmd
imm_fiche:
        push af
        ld   a,B_IMMO
        call m4_bank
        pop  af
        ld   l,a
        ld   h,$10
        add  hl,hl
        add  hl,hl
        add  hl,hl                      ; $8000 + 8 x numero
        ld   de,m4imm_cmd
        ldi                             ; SX
        xor  a
        ld   (de),a
        inc  de
        ldi                             ; SY
        ldi                             ; sa page
        ld   de,m4imm_w
        ldi
        ldi
        ldi
        ldi
        ret
; Dessine : C = x, E = y, m4imm_w et m4imm_cmd prets
imm_pose:
        ld   a,(m4imm_w+1)
        add  a,e
        ld   e,a
        ld   a,(m4imm_w)
        add  a,c
        ld   hl,m4imm_cmd+4
        ld   (hl),a
        inc  l
        xor  a
        ld   (hl),a
        inc  l
        ld   (hl),e
        inc  l
        ld   (hl),a
        inc  l
        ld   de,(m4imm_w+2)
        ld   (hl),e
        inc  l
        ld   (hl),a
        inc  l
        ld   (hl),d
        inc  l
        ld   (hl),a
        inc  l
        inc  l
        ld   (hl),a
        inc  l
        ld   (hl),$98                   ; LMMM, l'entree 0 est transparente
imm_s1:  ld   a,2                        ; S#2 : copie en cours ?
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
        jr   c,imm_s1
        ld   a,32
        di
        out  ($99),a
        ld   a,$91
        out  ($99),a
        ei
        ld   hl,m4imm_cmd
        ld   bc,$0F9B
        otir
        ret
