; Tuiles animees du decor : feuilles, eau, lave, torches. ASM Z80 (z88dk-z80asm), sans rien de propre a un jeu.
; S'utilise avec mode4_bg.inc.
;
; Avant inclusion des fichiers mode4, definir M4ANI_RAM : M4ANI_SIZE (1 136) octets de RAM exclusifs, adresse multiple
; de 256. m4bg_load prepare tout.
;
;   m4ani_set    A, B    le groupe A (0 a 7) passe a sa phase B. A appeler la ou le jeu SMS renvoie les motifs du groupe.
;                        Interruptions permises. Detruit AF, BC, DE et HL
;   m4ani_ready          retenue si le changement precedent n'est pas encore tout dessine. Detruit AF et HL
; A chaque changement voulu par le jeu : appeler m4ani_ready ; pret, donner la phase SUIVANTE de la suite du jeu ;
; sinon attendre le changement d'apres, sans avancer dans la suite. Une eau dont on saute des dessins semble remonter.
;
; convert.py forme les groupes : des tuiles qui changent toujours ensemble. Seules leurs cases sont redessinees, dans
; m4bg_idle, donc dans l'attente du pas suivant. Apres M4ANI_LATE refus de m4ani_ready, m4bg_pump l'aide pendant les
; calculs du jeu, au prix de quelques images. Jeu charge : l'animation ralentit.
; M4ANI_LATE peut etre defini avant l'inclusion (1 sinon ; 255 = jamais d'aide).
;
; Une grande surface (cascade, lac de lave) coute peu de commandes :
;   - des cases identiques l'une sous l'autre forment une bande : une copie pour la premiere, une seconde qui se recopie
;     elle-meme vers le bas pour toutes les autres ;
;   - une colonne identique a sa voisine de gauche en est la copie ; plusieurs de suite partent en une copie qui se
;     recopie elle-meme vers la droite, M4ANI_WIDE cases au plus pour ne pas retenir le VDP.
; Un passage va toujours au bout, avec la phase qu'il avait au depart ; le suivant prend la phase du moment.
; Un objet fixe devant une bande : l'eau est refaite au-dessus et au-dessous, puis dans la sauvegarde de l'objet, et la
; tranche est recomposee hors ecran (page 1, x 240-255, lignes 112-143) avant d'etre montree : rien ne clignote.
; Limites : 7 bandes par colonne ; les suivantes restent figees. Une bande que deux objets recouvrent aussi, et la part
; de decor derriere un objet qui en deborde, ou qui n'a pas sa propre hauteur d'eau au-dessus ou au-dessous.

defc M4ANI_SIZE   = 1136
IFNDEF M4ANI_LATE
defc M4ANI_LATE   = 1
ENDIF
defc M4ANI_WIDE   = 44                  ; 5 ms environ
; M4ANI_RAM : 32 colonnes de 8 x (hauteur en cases, ligne, cellule en phase 0, groupe) ; hauteur 0 = fin
defc M4ANI_VAR    = M4ANI_RAM+1024
defc m4ani_first  = M4ANI_VAR           ; premiere cellule animee
defc m4ani_busy   = M4ANI_VAR+1
defc m4ani_col    = M4ANI_VAR+2         ; colonne du passage en cours + 1 ; 0 = pas de passage
defc m4ani_epos   = M4ANI_VAR+3         ; sa bande suivante
defc m4ani_ptr    = M4ANI_VAR+5         ; bande suivante de la colonne que le decor remplit
defc m4ani_nr     = M4ANI_VAR+7         ; combien elle en a
defc m4ani_grp    = M4ANI_VAR+8
defc m4ani_mode   = M4ANI_VAR+9         ; 1 = copie de la voisine
defc m4ani_sub    = M4ANI_VAR+10        ; 1 = reste a etirer la bande
defc m4ani_clean  = M4ANI_VAR+11        ; 1 = la voisine de gauche est a jour
defc m4ani_redo   = M4ANI_VAR+12        ; 1 = colonne a reprendre, son contenu a change
defc m4ani_late   = M4ANI_VAR+13        ; refus de m4ani_ready depuis le debut du passage
defc m4ani_part   = M4ANI_VAR+14        ; etape d'une bande recouverte, 0 = pas commencee
defc m4ani_slot   = M4ANI_VAR+96        ; son objet : case, tranche, haut, hauteur
defc m4ani_k      = M4ANI_VAR+97
defc m4ani_haut   = M4ANI_VAR+98
defc m4ani_h      = M4ANI_VAR+99
defc m4ani_t      = M4ANI_VAR+100       ; la bande : premiere ligne, derniere, cellule
defc m4ani_l      = M4ANI_VAR+101
defc m4ani_cel    = M4ANI_VAR+102
defc m4ani_kt     = M4ANI_VAR+103
defc m4ani_cmd    = M4ANI_VAR+16        ; 15 registres
defc m4ani_grps   = M4ANI_VAR+32        ; 8 x : premiere cellule, nombre, decalage de la phase, a redessiner,
                                        ; decalage et activite dans le passage, 2 libres

defc M4ANI_HEAD   = M4BG_HEAD+$46       ; premiere cellule animee, 0, puis 8 x (premiere cellule, nombre)

m4ani_init:
        ld   hl,M4ANI_RAM
        ld   de,M4ANI_RAM+1
        ld   bc,M4ANI_SIZE-1
        ld   (hl),0
        ldir
        ld   a,8
        ld   (m4ani_cmd+8),a
        ld   a,$D0
        ld   (m4ani_cmd+14),a   ; HMMM
        ld   hl,M4ANI_HEAD
        ld   a,(hl)
        ld   (m4ani_first),a
        inc  hl
        inc  hl
        ld   de,m4ani_grps
        ld   b,8
m4ani_i1:
        ld   a,(hl)
        ld   (de),a
        inc  hl
        inc  e
        ld   a,(hl)
        ld   (de),a
        inc  hl
        ld   a,e
        add  a,7
        ld   e,a
        djnz m4ani_i1
        xor  a                  ; cases deja dessinees par m4bg_draw
m4ani_i2:
        push af
        call m4ani_open
        add  a,a
        ld   l,a
        ld   h,0
        ld   de,M4BG_NAMES+M4BG_COL0*64
        add  hl,de
        ld   b,M4BG_COLN
m4ani_i3:
        ld   e,(hl)
        inc  hl
        ld   a,(hl)
        and  $0F
        or   M4BG_TABLE/256
        ld   d,a
        push hl
        ld   a,(de)
        ld   hl,m4ani_first
        cp   (hl)
        call nc,m4ani_add
        pop  hl
        ld   de,63
        add  hl,de
        djnz m4ani_i3
        pop  af
        inc  a
        cp   32
        jr   nz,m4ani_i2
        ret

; Colonne A : oublie ses bandes. Garde A, BC et HL.
m4ani_open:
        push hl
        ld   e,a
        ld   a,(m4ani_col)      ; le passage la dessine, ou la recopie : il devra reprendre
        sub  e
        dec  a
        cp   2
        jr   nc,m4ani_o1
        ld   a,1
        ld   (m4ani_redo),a
m4ani_o1:
        ld   a,e
        call m4ani_block
        ld   (m4ani_ptr),hl
        ld   (hl),0
        xor  a
        ld   (m4ani_nr),a
        ld   a,e
        pop  hl
        ret

; HL = bandes de la colonne A. Detruit A, garde BC et DE.
m4ani_block:
        ld   l,a
        ld   h,0
        add  hl,hl
        add  hl,hl
        add  hl,hl
        add  hl,hl
        add  hl,hl
        ld   a,h
        add  a,M4ANI_RAM/256
        ld   h,a
        ret

; Cellule A >= m4ani_first ; B = rangees restantes. Note la case, rend la cellule de la phase en cours. Garde B et DE.
m4ani_add:
        push de
        ld   c,a
        push bc
        ld   hl,m4ani_grps
        ld   b,8
m4ani_a1:
        ld   a,c
        sub  (hl)
        inc  l
        cp   (hl)
        jr   c,m4ani_a2
        ld   a,l
        add  a,7
        ld   l,a
        djnz m4ani_a1
        ld   a,c
        pop  bc
        pop  de
        ret
m4ani_a2:
        dec  l
        ld   a,l
        ld   (m4ani_grp),a
        inc  l
        inc  l
        ld   a,(hl)
        add  a,c
        pop  bc
        push af
        ld   a,M4BG_COL0+M4BG_COLN
        sub  b
        call m4bg_rowy
        ld   d,a                ; D = ligne
        ld   hl,(m4ani_ptr)
        ld   a,(m4ani_nr)
        or   a
        jr   z,m4ani_a3
        dec  l
        dec  l
        ld   a,(hl)             ; meme cellule que la bande precedente ?
        cp   c
        jr   nz,m4ani_a3
        dec  l
        dec  l
        ld   a,(hl)
        add  a,a
        add  a,a
        add  a,a
        inc  l
        add  a,(hl)             ; ligne juste dessous ; 0 = autre page
        jr   z,m4ani_a3
        cp   d
        jr   nz,m4ani_a3
        dec  l
        inc  (hl)
        jr   m4ani_a4
m4ani_a3:
        ld   a,(m4ani_nr)
        cp   7
        jr   nc,m4ani_a4
        inc  a
        ld   (m4ani_nr),a
        ld   hl,(m4ani_ptr)
        ld   (hl),1
        inc  l
        ld   (hl),d
        inc  l
        ld   (hl),c
        inc  l
        ld   a,(m4ani_grp)
        ld   (hl),a
        inc  l
        ld   (m4ani_ptr),hl
        ld   (hl),0
m4ani_a4:
        pop  af
        pop  de
        ret

m4ani_set:
        add  a,a
        add  a,a
        add  a,a
        add  a,m4ani_grps % 256
        ld   l,a
        ld   h,m4ani_grps/256
        inc  l
        ld   c,(hl)
        inc  b
        xor  a
        sub  c
m4ani_e1:
        add  a,c
        djnz m4ani_e1
        inc  l
        cp   (hl)
        ret  z                  ; deja cette phase
        ld   (hl),a
        inc  l
        ld   a,1
        ld   (hl),a
        ld   (m4ani_busy),a
        ret

m4ani_ready:
        ld   a,(m4ani_busy)
        or   a
        ret  z
        ld   hl,m4ani_late
        inc  (hl)
        jr   nz,m4ani_e2
        dec  (hl)
m4ani_e2:
        scf
        ret

; Appele par m4bg_idle et m4bg_pump, VDP libre et file de colonnes vide : une copie de plus. Rend Z quand tout est dessine.
m4ani_step:
        ld   a,(m4ani_col)
        or   a
        jr   nz,m4ani_s2
        ld   hl,m4ani_grps+2    ; nouveau passage : retient les groupes a redessiner et leur phase
        ld   bc,$0800
m4ani_s1:
        ld   a,(hl)
        inc  l
        ld   d,(hl)
        ld   (hl),0
        inc  l
        ld   (hl),a
        inc  l
        ld   (hl),d
        ld   a,d
        or   c
        ld   c,a
        ld   a,l
        add  a,5
        ld   l,a
        djnz m4ani_s1
        ld   a,c
        or   a
        jr   nz,m4ani_s1b
        ld   (m4ani_busy),a
        ret
m4ani_s1b:
        xor  a
        ld   (m4ani_late),a
        ld   (m4ani_clean),a
        inc  a
        jr   m4ani_c1

m4ani_s2:
        ld   hl,m4ani_redo
        ld   a,(hl)
        or   a
        jr   z,m4ani_s3
m4ani_s2b:
        xor  a
        ld   (m4ani_clean),a
        ld   a,(m4ani_col)
        jr   m4ani_c1
m4ani_s3:
IFDEF M4FIX_RAM
        call m4ani_touch        ; un objet fixe vient d'y etre pose : reprendre, bande par bande
        jr   nc,m4ani_s4
        ld   a,(m4ani_clean)
        or   a
        jr   nz,m4ani_s2b
ENDIF
m4ani_s4:
        ld   a,(m4ani_mode)
        or   a
        jp   nz,m4ani_same
        jp   m4ani_run

; Colonne suivante
m4ani_next:
        ld   a,(m4ani_col)
        inc  a
        cp   33
        jr   nc,m4ani_n1
m4ani_c1:                       ; A = colonne + 1
        ld   c,a
        dec  a
        call m4ani_block
        ld   de,32
m4ani_n0:                       ; saute les colonnes sans tuile animee
        ld   a,(hl)
        or   a
        jr   nz,m4ani_n2
        ld   (m4ani_clean),a
        add  hl,de
        inc  c
        ld   a,c
        cp   33
        jr   c,m4ani_n0
m4ani_n1:
IFDEF M4PAG_RAM
        call m4pag_eaux
ENDIF
        xor  a
        ld   (m4ani_clean),a
        ld   (m4ani_col),a
        jr   m4ani_step
m4ani_n2:
        ld   a,c
        ld   (m4ani_col),a
        ld   (m4ani_epos),hl
        xor  a
        ld   (m4ani_redo),a
        ld   (m4ani_sub),a
        ld   (m4ani_part),a
        ld   (m4ani_mode),a
        ld   a,8
        ld   (m4ani_cmd+8),a
        ld   d,m4ani_grps/256   ; une bande a redessiner ?
        ld   c,l
m4ani_c2:
        inc  l
        inc  l
        inc  l
        ld   a,(hl)
        add  a,5
        ld   e,a
        ld   a,(de)
        or   a
        jr   nz,m4ani_c3
        inc  l
        ld   a,(hl)
        or   a
        jr   nz,m4ani_c2
        ld   a,1                ; non : elle est a jour
        ld   (m4ani_clean),a
        jr   m4ani_next
m4ani_c3:
        ld   l,c
IFDEF M4FIX_RAM
        push hl
        call m4ani_touch
        pop  hl
        ld   a,0
        jr   c,m4ani_c6
ENDIF
        ld   a,(m4ani_clean)
        or   a
        jr   z,m4ani_c5
        call m4ani_equal
        jr   nz,m4ani_c5
        ld   a,1
        ld   (m4ani_mode),a
        jr   m4ani_same
m4ani_c5:
        ld   a,1
m4ani_c6:
        ld   (m4ani_clean),a
        jp   m4ani_run

; Copie de la voisine : des bandes qui se touchent partent ensemble
m4ani_same:
        ld   hl,(m4ani_epos)
        ld   a,(hl)
        or   a
        jp   z,m4ani_next
        ld   c,l
        inc  l
        ld   d,(hl)             ; D = ligne, E = hauteur en lignes
        ld   e,0
        dec  l
m4ani_m1:
        ld   a,(hl)
        add  a,a
        add  a,a
        add  a,a
        add  a,e
        ld   e,a
        inc  l
        inc  l
        inc  l
        inc  l
        ld   a,(hl)
        or   a
        jr   z,m4ani_m2
        ld   a,d
        add  a,e
        jr   z,m4ani_m2
        inc  l
        ld   b,(hl)
        dec  l
        cp   b
        jr   z,m4ani_m1
m4ani_m2:
        ld   (m4ani_epos),hl
        or   c                  ; toute la colonne en un bloc : ses voisines de droite aussi ?
        and  $1F
        jr   nz,m4ani_w9
        ld   a,e
        rrca
        rrca
        rrca
        ld   c,a
IFDEF M4PAG_RAM
        ld   a,(m4pag_on)
        or   a
        ld   a,M4ANI_WIDE
        jr   z,m4ani_w4
        ld   a,22               ; l'interruption attend la fin des copies
m4ani_w4:
ELSE
        ld   a,M4ANI_WIDE
ENDIF
        sub  c
        ld   b,a
m4ani_w1:
        ld   a,b
        sub  c
        jr   c,m4ani_w9
        ld   b,a
        ld   hl,m4ani_col
        ld   a,(hl)
        cp   32
        jr   z,m4ani_w9
        inc  (hl)
        push bc
        push de
IFDEF M4FIX_RAM
        call m4ani_touch
        jr   c,m4ani_w2
ENDIF
        ld   a,(m4ani_col)
        dec  a
        call m4ani_block
        call m4ani_equal
        jr   z,m4ani_w3
m4ani_w2:
        ld   hl,m4ani_col
        dec  (hl)
        pop  de
        pop  bc
        jr   m4ani_w9
m4ani_w3:
        pop  de
        pop  bc
        ld   hl,m4ani_cmd+8
        ld   a,(hl)
        add  a,8
        ld   (hl),a
        jr   m4ani_w1
m4ani_w9:
        ld   a,(m4ani_epos)     ; la suite se lit dans la derniere colonne du lot : c'est elle que m4ani_open surveille
        and  $1F
        ld   c,a
        ld   a,(m4ani_col)
        dec  a
        call m4ani_block
        ld   a,l
        or   c
        ld   l,a
        ld   (m4ani_epos),hl
        call m4ani_x            ; derniere colonne du lot -> premiere
        ld   hl,m4ani_cmd+8
        sub  (hl)
        ld   b,a
        add  a,8
        ld   (m4ani_cmd+4),a
        ld   c,d
        xor  a
        jp   m4ani_send

; Z si la colonne dont les bandes sont en HL a les memes que sa voisine de gauche. Detruit tout.
m4ani_equal:
        ld   d,h
        ld   e,l
        ld   bc,-32
        ex   de,hl
        add  hl,bc
        ex   de,hl
m4ani_q1:
        ld   a,(de)
        cp   (hl)
        ret  nz
        or   a
        ret  z
        inc  e
        inc  l
        ld   a,(de)
        cp   (hl)
        ret  nz
        inc  e
        inc  l
        ld   a,(de)
        cp   (hl)
        ret  nz
        inc  e
        inc  l
        inc  e
        inc  l
        jr   m4ani_q1

m4ani_run:
        ld   hl,(m4ani_epos)
        ld   a,(hl)
        or   a
        jp   z,m4ani_next
        ld   a,(m4ani_sub)
        or   a
        jr   nz,m4ani_r3
        push hl
        inc  l
        inc  l
        ld   c,(hl)
        inc  l
        ld   l,(hl)
        ld   h,m4ani_grps/256
        inc  l
        inc  l
        inc  l
        inc  l
        ld   a,(hl)             ; decalage de la phase
        add  a,c
        ld   c,a
        inc  l
        ld   a,(hl)
        pop  hl
        or   a
        jr   z,m4ani_r2         ; groupe deja a jour
IFDEF M4FIX_RAM
        ld   a,(m4ani_clean)
        or   a
        jr   nz,m4ani_r1
        call m4ani_cover
        jr   z,m4ani_r1
        dec  a
        jp   z,m4ani_split
        jr   m4ani_r2           ; deux objets : bande figee
ENDIF
m4ani_r1:
        ld   a,(hl)
        inc  l
        ld   d,(hl)
        dec  l
        dec  a
        jr   nz,m4ani_r1b
        call m4ani_r4
        jr   m4ani_r1c
m4ani_r1b:
        ld   a,1
        ld   (m4ani_sub),a
m4ani_r1c:
        ld   e,8
        call m4ani_x
        ld   a,c
        rrca
        rrca
        and  $38
        ld   l,a
        ld   a,c
        add  a,a
        add  a,a
        add  a,a
        ld   b,a
        ld   c,l
        ld   a,1
        jr   m4ani_send
m4ani_r2:
        call m4ani_r4
        jr   m4ani_run
m4ani_r3:                       ; etire la premiere case vers le bas
        xor  a
        ld   (m4ani_sub),a
        ld   a,(hl)
        dec  a
        add  a,a
        add  a,a
        add  a,a
        ld   e,a
        inc  l
        ld   c,(hl)
        dec  l
        ld   a,c
        add  a,8
        ld   d,a
        call m4ani_r4
        call m4ani_x
        ld   b,a
        xor  a
; Copie : source B, C en page A ; destination m4ani_cmd+4, D ; hauteur E
m4ani_send:
        ld   hl,m4ani_cmd
        ld   (hl),b
        inc  l
        inc  l
        ld   (hl),c
        inc  l
        ld   (hl),a
        ld   a,d
        ld   (m4ani_cmd+6),a
        ld   a,e
        ld   (m4ani_cmd+10),a
        ld   hl,m4ani_cmd
        jp   m4bg_send
m4ani_r4:                       ; bande suivante
        inc  l
        inc  l
        inc  l
        inc  l
        ld   (m4ani_epos),hl
        ret
; A = abscisse de la colonne, mise dans la commande. Garde le reste.
m4ani_x:
        ld   a,(m4ani_col)
        dec  a
        add  a,a
        add  a,a
        add  a,a
        ld   (m4ani_cmd+4),a
        ret

IFDEF M4FIX_RAM
; Retenue si un objet fixe touche la colonne ou sa voisine de gauche. Garde C.
m4ani_touch:
        call m4ani_x
        add  a,7
        ld   e,a
        ld   hl,m4fix_slots
        ld   b,M4FIX_SLOTS
m4ani_t1:
        ld   a,(hl)
        or   a
        jr   z,m4ani_t2
        inc  l
        inc  l
        ld   a,e
        sub  (hl)
        ld   d,a
        inc  l
        inc  l
        ld   a,(hl)             ; largeur
        add  a,14
        cp   d
        ccf
        ret  c
        dec  l
        dec  l
        dec  l
        dec  l
m4ani_t2:
        ld   a,l
        add  a,16
        ld   l,a
        djnz m4ani_t1
        or   a
        ret

; A = nombre d'objets fixes dessines devant la bande HL, avec Z ; m4ani_slot et la suite : le dernier. Garde BC et HL.
m4ani_cover:
        push bc
        push hl
        ld   a,(hl)
        add  a,a
        add  a,a
        add  a,a
        inc  l
        ld   d,(hl)             ; D = premiere ligne
        add  a,d
        dec  a
        ld   e,a                ; E = derniere
        ld   hl,m4fix_slots
        ld   bc,M4FIX_SLOTS*256 ; C = compte
m4ani_v1:
        push hl
        ld   a,(hl)
        or   a
        jr   z,m4ani_v2
        inc  l
        inc  l
        ld   a,(hl)
        rrca
        rrca
        rrca
        and  31
        cpl
        push hl
        ld   hl,m4ani_col
        add  a,(hl)             ; colonne - premiere colonne de l'objet
        pop  hl
        and  31
        cp   5
        jr   nc,m4ani_v2
        ld   (m4ani_kt),a
        inc  l
        ld   a,(hl)
        cp   e
        jr   z,m4ani_v3
        jr   nc,m4ani_v2        ; tout en dessous
m4ani_v3:
        inc  l
        inc  l
        add  a,(hl)
        dec  a
        cp   d
        jr   c,m4ani_v2         ; tout au-dessus
        ld   a,(m4ani_kt)
        add  a,l
        add  a,4
        ld   l,a
        ld   a,(hl)
        cp   2                  ; tranche dessinee ?
        jr   nz,m4ani_v2
        inc  c
        ld   a,l
        and  $F0
        ld   (m4ani_slot),a
        ld   a,(m4ani_kt)
        ld   (m4ani_k),a
m4ani_v2:
        pop  hl
        ld   a,l
        add  a,16
        ld   l,a
        djnz m4ani_v1
        ld   a,c
        pop  hl
        pop  bc
        or   a
        ret

; Bande HL, cellule C, un seul objet devant : une copie par etape.
m4ani_split:
        ld   a,c
        ld   (m4ani_cel),a
        ld   a,(hl)
        add  a,a
        add  a,a
        add  a,a
        inc  l
        ld   d,(hl)
        add  a,d
        dec  a
        ld   (m4ani_l),a
        ld   a,d
        ld   (m4ani_t),a
        ld   a,(m4ani_slot)
        add  a,3
        ld   l,a
        ld   h,m4fix_slots/256
        ld   a,(hl)
        ld   (m4ani_haut),a
        inc  l
        inc  l
        ld   a,(hl)
        ld   (m4ani_h),a
m4ani_p0:
        ld   hl,m4ani_part
        inc  (hl)
        ld   a,(hl)
        dec  a
        jr   z,m4ani_p1
        dec  a
        jr   z,m4ani_p2
        dec  a
        jr   z,m4ani_p3
        dec  a
        jr   z,m4ani_p4
        dec  a
        jr   z,m4ani_p5
        dec  a
        jp   z,m4ani_p6
        cp   5
        jp   c,m4ani_p7
m4ani_pz:
        xor  a                  ; fini
        ld   (m4ani_part),a
        ld   hl,(m4ani_epos)
        jp   m4ani_r2

m4ani_up:                       ; A = lignes au-dessus de l'objet ; retenue ou Z si aucune
        ld   a,(m4ani_t)
        ld   c,a
        ld   a,(m4ani_haut)
        sub  c
        ret
m4ani_p1:                       ; au-dessus : la premiere case...
        call m4ani_up
        jp   c,m4ani_p0
        jp   z,m4ani_p0
        ld   d,c
        ld   e,a
        cp   9
        jr   c,m4ani_p1b
        ld   e,8
m4ani_p1b:
        xor  a
; Copie : lignes A et suivantes de la cellule, vers la ligne D ; hauteur E
m4ani_from:
        ld   l,a
        call m4ani_x
        ld   a,(m4ani_cel)
        ld   c,a
        add  a,a
        add  a,a
        add  a,a
        ld   b,a
        ld   a,c
        rrca
        rrca
        and  $38
        add  a,l
        ld   c,a
        ld   a,1
        jp   m4ani_send
m4ani_p2:                       ; ... etiree
        call m4ani_up
        jp   c,m4ani_p0
        sub  8
        jp   c,m4ani_p0
        jp   z,m4ani_p0
        ld   e,a
m4ani_down:                     ; etire la case de la ligne C sur E lignes de plus
        ld   a,c
        add  a,8
        ld   d,a
        call m4ani_x
        ld   b,a
        xor  a
        jp   m4ani_send
m4ani_p3:                       ; au-dessous : la fin d'une case entamee...
        call m4ani_low
        jp   c,m4ani_p0
        jp   z,m4ani_p0
        ld   b,a
        ld   a,8
        sub  b
        ld   e,a
        ld   a,b
        jr   m4ani_from
m4ani_p4:                       ; ... une case entiere...
        call m4ani_low2
        jp   c,m4ani_p0
        ld   e,8
        xor  a
        jr   m4ani_from
m4ani_p5:                       ; ... etiree
        call m4ani_low2
        jp   c,m4ani_p0
        ld   c,d
        ld   a,(m4ani_l)
        sub  d
        sub  7
        jp   c,m4ani_p0
        jp   z,m4ani_p0
        ld   e,a
        jr   m4ani_down

; D = premiere ligne sous l'objet, A = son rang dans sa case ; retenue s'il n'y en a pas dans la bande
m4ani_low:
        ld   hl,m4ani_h
        ld   a,(m4ani_haut)
        add  a,(hl)
        ret  c
        ld   d,a
        ld   a,(m4ani_l)
        cp   d
        ret  c
        ld   a,(m4ani_t)
        cpl
        inc  a
        add  a,d
        and  7
        ret
; D = premiere case entiere sous l'objet ; meme retenue
m4ani_low2:
        call m4ani_low
        ret  c
        neg
        and  7
        add  a,d
        ret  c
        ld   d,a
        ld   a,(m4ani_l)
        cp   d
        ret

; L'eau derriere l'objet, prise dans celle qui vient d'etre refaite, passe dans sa sauvegarde
m4ani_p6:
        ld   a,(m4ani_h)
        ld   e,a
        add  a,7
        and  $F8
        ld   d,a                ; D = hauteur en cases entieres
        ld   a,(m4ani_haut)
        add  a,e
        dec  a
        ld   e,a                ; E = derniere ligne de l'objet
        ld   a,(m4ani_l)
        sub  e
        jp   c,m4ani_pz         ; il deborde de la bande
        ld   b,a                ; B = lignes au-dessous
        call m4ani_up
        jp   c,m4ani_pz
        cp   d
        ld   a,(m4ani_haut)
        jr   c,m4ani_p6b
        sub  d
        jr   m4ani_p6c
m4ani_p6b:
        ld   e,a
        ld   a,b
        cp   d
        jp   c,m4ani_pz
        ld   a,e
        add  a,d
m4ani_p6c:
        push ix
        push af
        call m4ani_fix
        pop  af
        ld   (m4fix_cmd+2),a
m4ani_fs:
        pop  ix
        ld   hl,m4fix_cmd
        jp   m4bg_send
m4ani_fix:                      ; commande de sauvegarde de la tranche
        ld   a,(m4ani_slot)
        ld   (m4fix_cur),a
        call m4fix_ix
        ld   a,(m4ani_k)
        ld   (m4fix_k),a
        ld   c,a
        jp   m4fix_save
; A = 0 : sauvegarde -> brouillon ; 1 : masque ; 2 : dessin ; 3 : brouillon -> decor
m4ani_p7:
        dec  a
        push ix
        push af
        dec  a
        cp   2
        jr   c,m4ani_p8
        call m4ani_fix
        pop  af
        or   a
        jr   nz,m4ani_p9
        ld   hl,(m4fix_cmd+4)
        ld   (m4fix_cmd),hl
        ld   hl,(m4fix_cmd+6)
        ld   (m4fix_cmd+2),hl
        ld   a,240
        ld   (m4fix_cmd+4),a
        jr   m4ani_fs
m4ani_p9:
        ld   hl,(m4fix_cmd)
        ld   (m4fix_cmd+4),hl
        ld   hl,(m4fix_cmd+2)
        ld   (m4fix_cmd+6),hl
        ld   a,240
        ld   (m4fix_cmd),a
        ld   hl,$0100+112
        ld   (m4fix_cmd+2),hl
        jr   m4ani_fs
m4ani_p8:
        call m4ani_fix
        pop  af
        ld   b,(ix+8)
        ld   c,$91
        dec  a
        jr   z,m4ani_p8b
        ld   b,(ix+6)
        inc  c
m4ani_p8b:
        ld   a,c
        call m4fix_h
        call m4fix_geom
        ld   hl,m4fix_cmd+4
        ld   a,(hl)
        and  7
        add  a,240
        ld   (hl),a
        ld   hl,$0100+112
        ld   (m4fix_cmd+6),hl
        jr   m4ani_fs
ENDIF
