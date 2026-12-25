; Objets immobiles (bonus, coffres, portes...) dessines dans le decor : ils defilent avec lui et n'occupent aucun sprite.
; ASM Z80 (z88dk-z80asm), sans appel BIOS, sans rien de propre a un jeu. S'utilise avec mode4_bg.inc.
;
; Avant inclusion des fichiers mode4, definir M4FIX_RAM : 256 octets de RAM exclusifs, adresse multiple de 256 ;
; et fournir m4_bank (voir mode4_spr.inc).
; Donnees : tools/mode4/convert.py --fixes.
;
;   m4fix_load   HL      comme m4fix_init, donnees en HL dans la banque deja en place
;   m4fix_init   A       A = banque des objets fixes. Apres m4bg_load, interruptions coupees
; puis, a chaque image, interruptions permises, APRES les m4bg_column du pas et AVANT m4bg_scroll :
;   m4fix_begin  B, C    ceux que recevra m4bg_scroll
;   m4fix_put    A,HL,DE pose A, en x = HL et y = DE (signes), comme m4spr_put
;                        Rend la retenue si l'objet ne peut pas aller dans le decor : le donner alors a m4spr_put
;   m4fix_end
;
; Rien d'autre a faire : un objet qui n'est plus donne (ramasse, detruit) est efface, et le decor retrouve son contenu.
; Un objet qui bouge est efface puis redessine : c'est juste, mais couteux.
; Le dessin se fait par tranches de 8 pixels, dans m4bg_work ; l'image n'est montree qu'une fois tout dessine.
;
; Limites : 32 x 32 pixels, 6 objets a la fois, qui ne se recouvrent pas entre eux. Un personnage passe toujours devant.
; Toutes detruisent AF, BC, DE, HL et IX.
; VRAM, page 1 : lignes 112-143 = decor sauvegarde (x 0-239) et brouillon de mode4_anim (x 240-255), lignes 144-255 = dessins et masques.

defc M4FIX_SLOTS = 6
defc M4FIX_POSES = 15

; Case : 0 etat (0 libre, 1 plus donne, 2 donne), 1 pose, 2 x et 3 y dans l'anneau, 4 largeur, 5 hauteur,
; 6 x et 7 y du dessin, 8 x du masque, 9-13 tranches, 14 nombre de tranches, 15 x de la sauvegarde.
; Tranche : 0 absente, 1 a dessiner, 2 dessinee, 3 a effacer.
defc m4fix_slots = M4FIX_RAM
defc m4fix_tab   = M4FIX_RAM+96         ; nombre, lignes, puis 8 octets par pose : pose, l, h, dx, dy, x, y, x du masque
defc m4fix_busy  = M4FIX_RAM+218        ; 1 = il reste a dessiner ou a effacer
defc m4fix_seq   = M4FIX_RAM+219        ; dessin en cours : 1 = masque a poser, 2 = dessin a poser
defc m4fix_cur   = M4FIX_RAM+220        ; sa case
defc m4fix_k     = M4FIX_RAM+221        ; sa tranche
defc m4fix_bx    = M4FIX_RAM+222
defc m4fix_by    = M4FIX_RAM+223
defc m4fix_px    = M4FIX_RAM+224
defc m4fix_py    = M4FIX_RAM+226
defc m4fix_rx    = M4FIX_RAM+228
defc m4fix_ry    = M4FIX_RAM+229
defc m4fix_cmd   = M4FIX_RAM+232        ; R#32 a R#46

m4fix_init:
        call m4_bank
        ld   hl,$8000
; HL = donnees, banque deja en place
m4fix_load:
        push hl
        ld   hl,M4FIX_RAM
        ld   de,M4FIX_RAM+1
        ld   bc,255
        ld   (hl),0
        ldir
        pop  hl
        push hl
        ld   de,m4fix_tab
        ld   bc,2+M4FIX_POSES*8
        ldir
        pop  hl
        ld   a,(m4fix_tab+1)
        or   a
        ret  z
        ld   d,a                ; DE = 128 x lignes
        ld   e,0
        srl  d
        rr   e
        ld   a,14               ; page 1, ligne 144
        ld   b,3
        call m4bg_wreg
        xor  a
        out  ($99),a
        ld   a,$48
        out  ($99),a
        ld   bc,$80
        add  hl,bc
        ld   c,$98
m4fix_i1:                       ; octets tasses : voir tasser() dans sprites.py
        ld   a,(hl)
        inc  hl
        bit  7,a
        jr   nz,m4fix_i2
        inc  a
        ld   b,a
        call m4fix_i4
        otir
        jr   m4fix_i3
m4fix_i2:
        neg
        inc  a
        ld   b,a
        call m4fix_i4
        ld   a,(hl)
        inc  hl
m4fix_i5:
        out  ($98),a
        djnz m4fix_i5
m4fix_i3:
        ld   a,d
        or   e
        jr   nz,m4fix_i1
        ret
m4fix_i4:                       ; DE = DE - A
        push hl
        ex   de,hl
        ld   e,a
        ld   d,0
        or   a
        sbc  hl,de
        ex   de,hl
        pop  hl
        ret

m4fix_begin:
        ld   a,b
        ld   (m4fix_bx),a
        ld   a,c
        ld   (m4fix_by),a
        ld   hl,m4fix_slots
        ld   de,16
        ld   b,M4FIX_SLOTS
m4fix_b1:
        ld   a,(hl)
        or   a
        jr   z,m4fix_b2
        ld   (hl),1
m4fix_b2:
        add  hl,de
        djnz m4fix_b1
        ret

m4fix_put:
        ld   (m4fix_px),hl
        ld   (m4fix_py),de
        ld   c,a
        ld   a,(m4fix_tab)
        or   a
        jr   z,m4fix_no
        ld   b,a
        ld   hl,m4fix_tab+2
        ld   de,8
m4fix_p1:
        ld   a,(hl)
        cp   c
        jr   z,m4fix_p2
        add  hl,de
        djnz m4fix_p1
m4fix_no:
        scf
        ret
m4fix_p2:
        push hl
        pop  ix
        ld   a,(ix+4)
        ld   hl,(m4fix_py)
        call m4fix_add
        ld   a,h                ; entier dans l'image, sous le HUD
        or   a
        jr   nz,m4fix_no
        ld   a,(m4bg_lock)
        add  a,a
        add  a,a
        add  a,a
        add  a,a
        ld   b,a
        ld   a,l
        cp   b
        jr   c,m4fix_no
        add  a,(ix+2)
        jr   c,m4fix_no
        cp   193
        jr   nc,m4fix_no
        ld   a,(m4fix_by)
        add  a,l
        ld   (m4fix_ry),a
        add  a,(ix+2)           ; ni a cheval sur la fin de l'anneau
        jr   nc,m4fix_p3
        jr   nz,m4fix_no
m4fix_p3:
        ld   a,(ix+3)
        ld   hl,(m4fix_px)
        call m4fix_add
        ld   (m4fix_px),hl
        ld   a,(m4fix_bx)
        add  a,l
        ld   (m4fix_rx),a
        ld   a,h
        or   a
        jr   z,m4fix_p4
        inc  a
        ret  nz                 ; hors ecran : rien a faire, et pas de retenue
        ld   a,l
        add  a,(ix+1)
        ccf
        ret  nc                 ; idem
        jr   z,m4fix_out
m4fix_p4:
        ld   hl,m4fix_slots     ; deja la ?
        ld   de,16
        ld   b,M4FIX_SLOTS
m4fix_p5:
        ld   a,(hl)
        or   a
        jr   z,m4fix_p6
        inc  l
        ld   a,(hl)
        inc  l
        cp   (ix+0)
        jr   nz,m4fix_p7
        ld   a,(m4fix_rx)
        cp   (hl)
        jr   nz,m4fix_p7
        inc  l
        ld   a,(m4fix_ry)
        sub  (hl)
        dec  l                  ; modifie Z
        or   a
        jr   z,m4fix_p9
m4fix_p7:
        dec  l
        dec  l
m4fix_p6:
        add  hl,de
        djnz m4fix_p5
        ld   hl,m4fix_slots     ; non : prend une case libre
        ld   b,M4FIX_SLOTS
m4fix_p8:
        ld   a,(hl)
        or   a
        jr   z,m4fix_new
        add  hl,de
        djnz m4fix_p8
        scf
        ret
m4fix_out:
        or   a
        ret
m4fix_new:
        push hl
        inc  l
        ld   a,(ix+0)
        ld   (hl),a
        inc  l
        ld   a,(m4fix_rx)
        ld   (hl),a
        inc  l
        and  7
        add  a,(ix+1)
        add  a,7
        rrca
        rrca
        rrca
        and  31
        ld   b,a                ; nombre de tranches
        ld   a,(m4fix_ry)
        ld   (hl),a
        inc  l
        ld   a,(ix+1)
        ld   (hl),a
        inc  l
        ld   a,(ix+2)
        ld   (hl),a
        inc  l
        ld   a,(ix+5)
        ld   (hl),a
        inc  l
        ld   a,(ix+6)
        ld   (hl),a
        inc  l
        ld   a,(ix+7)
        ld   (hl),a
        inc  l
        xor  a
        ld   (hl),a
        inc  l
        ld   (hl),a
        inc  l
        ld   (hl),a
        inc  l
        ld   (hl),a
        inc  l
        ld   (hl),a
        inc  l
        ld   (hl),b
        inc  l
        ld   a,l                ; 16 x case + 15 -> 40 x case
        and  $F0
        rrca
        ld   b,a
        add  a,a
        add  a,a
        add  a,b
        ld   (hl),a
        pop  hl
        inc  l
        inc  l
m4fix_p9:                       ; HL = case + 2
        dec  l
        dec  l
        ld   (hl),2
        ld   a,l
        add  a,9
        ld   l,a
        ex   de,hl
        ld   a,e
        add  a,5
        ld   l,a
        ld   h,d
        ld   b,(hl)
        ld   a,(m4fix_rx)
        and  7
        cpl
        inc  a                  ; - (x & 7)
        ld   hl,(m4fix_px)
        call m4fix_add
m4fix_s1:                       ; HL = x a l'ecran de la tranche, DE = son etat
        ld   a,(de)
        cp   3
        jr   nz,m4fix_s2
        ld   a,2                ; elle allait etre effacee
        ld   (de),a
m4fix_s2:
        cp   2
        jr   z,m4fix_s4
        xor  a
        cp   h                  ; colonne pas encore entree : attendre
        jr   nz,m4fix_s3
        inc  a
m4fix_s3:
        ld   (de),a
m4fix_s4:
        ld   a,l
        add  a,8
        ld   l,a
        jr   nc,m4fix_s5
        inc  h
m4fix_s5:
        inc  e
        djnz m4fix_s1
        or   a
        ret

; HL = HL + A signe. Detruit A et F.
m4fix_add:
        push de
        ld   e,a
        rla
        sbc  a,a
        ld   d,a
        add  hl,de
        pop  de
        ret

m4fix_end:
        ld   hl,m4fix_slots
        ld   b,M4FIX_SLOTS
        ld   d,0                ; reste a faire
m4fix_e1:
        push hl
        ld   a,(hl)
        or   a
        jr   z,m4fix_e6
        ld   c,a
        ld   a,l
        add  a,9
        ld   l,a
        dec  c
        jr   z,m4fix_e9
        ld   a,d                ; toujours donne : seulement voir s'il lui reste a dessiner
        or   (hl)
        inc  l
        or   (hl)
        inc  l
        or   (hl)
        inc  l
        or   (hl)
        inc  l
        or   (hl)
        and  1
        ld   d,a
        jr   m4fix_e6
m4fix_e9:
        inc  c
        ld   e,0                ; tranches presentes
        push bc
        ld   b,5
m4fix_e2:
        ld   a,(hl)
        dec  c
        jr   nz,m4fix_e3
        cp   2                  ; plus donne : 1 -> 0, 2 -> 3
        jr   c,m4fix_e7
        ld   a,3
        jr   m4fix_e8
m4fix_e7:
        xor  a
m4fix_e8:
        ld   (hl),a
m4fix_e3:
        inc  c
        or   e
        ld   e,a
        ld   a,(hl)
        and  1                  ; 1 ou 3
        or   d
        ld   d,a
        inc  l
        djnz m4fix_e2
        pop  bc
        dec  c
        jr   nz,m4fix_e6
        ld   a,e
        or   a
        jr   nz,m4fix_e6
        pop  hl
        ld   (hl),a             ; efface en entier : case libre
        push hl
m4fix_e6:
        pop  hl
        ld   a,l
        add  a,16
        ld   l,a
        djnz m4fix_e1
        ld   a,d
        or   a
        ret  z
        ld   (m4fix_busy),a
        ret

; ---------------------------------------------------------------- appels du moteur de decor
; Le jeu redessine la colonne A : ce qui s'y trouvait n'existe plus. Preserve A et HL.
m4fix_col:
        push hl
        ld   c,a
        ld   hl,m4fix_slots
        ld   b,M4FIX_SLOTS
m4fix_c1:
        ld   d,l
        ld   a,(hl)
        or   a
        jr   z,m4fix_c2
        inc  l
        inc  l
        ld   a,(hl)
        rrca
        rrca
        rrca
        and  31
        ld   e,a
        ld   a,c
        sub  e
        and  31                 ; numero de tranche
        cp   5
        jr   nc,m4fix_c2
        add  a,7
        add  a,l
        ld   l,a
        ld   (hl),0
m4fix_c2:
        ld   a,d
        add  a,16
        ld   l,a
        djnz m4fix_c1
        ld   a,c
        pop  hl
        ret

; VDP libre, pas de colonne en attente : une commande de plus. Rend Z quand tout est fait.
m4fix_scan:
IFDEF M4ANI_RAM
        ld   a,1                ; une bande animee en cours sera reprise
        ld   (m4ani_redo),a
ENDIF
        push ix
        ld   d,3                ; effacer d'abord
        call m4fix_find
        jr   nz,m4fix_w1
        ld   (hl),0
IFDEF M4PAG_RAM
        push bc
        ld   a,1
        call m4pag_fix
        pop  bc
ENDIF
        call m4fix_save
        ld   hl,(m4fix_cmd)     ; de la sauvegarde vers le decor
        ld   de,(m4fix_cmd+4)
        ld   (m4fix_cmd),de
        ld   (m4fix_cmd+4),hl
        ld   hl,(m4fix_cmd+2)
        ld   de,(m4fix_cmd+6)
        ld   (m4fix_cmd+2),de
        ld   (m4fix_cmd+6),hl
        jp   m4fix_send
m4fix_w1:
        ld   d,1
        call m4fix_find
        jr   nz,m4fix_w2
        ld   (hl),2
        ld   a,1
        ld   (m4fix_seq),a
        call m4fix_save
        jp   m4fix_send
m4fix_w2:
        pop  ix
        xor  a
        ld   (m4fix_busy),a
        jp   m4bg_rest

; Tranche dans l'etat D -> Z, HL = son etat, IX = sa case, C = son numero ; NZ si aucune
m4fix_find:
        ld   hl,m4fix_slots
        ld   e,M4FIX_SLOTS
m4fix_f1:
        ld   a,(hl)
        or   a
        jr   z,m4fix_f3
        ld   a,l
        add  a,9
        ld   l,a
        ld   bc,$0500
m4fix_f2:
        ld   a,(hl)
        cp   d
        jr   z,m4fix_f4
        inc  l
        inc  c
        djnz m4fix_f2
        ld   a,l
        sub  14
        ld   l,a
m4fix_f3:
        ld   a,l
        add  a,16
        ld   l,a
        dec  e
        jr   nz,m4fix_f1
        inc  e
        ret
m4fix_f4:
        ld   a,l
        and  $F0
        ld   (m4fix_cur),a
        ld   a,c
        ld   (m4fix_k),a
        push hl
        call m4fix_ix
        pop  hl
        xor  a
        ret

m4fix_ix:
        ld   a,(m4fix_cur)
        ld   l,a
        ld   h,m4fix_slots/256
        push hl
        pop  ix
        ret

; HMMM : colonne du decor -> sauvegarde
m4fix_save:
        ld   a,c
        add  a,a
        add  a,a
        add  a,a
        ld   e,a
        ld   a,(ix+2)
        and  $F8
        add  a,e
        ld   (m4fix_cmd),a
        ld   a,(ix+15)
        add  a,e
        ld   (m4fix_cmd+4),a
        ld   a,(ix+3)
        ld   l,a
        ld   h,0
        ld   (m4fix_cmd+2),hl
        ld   hl,$0100+112
        ld   (m4fix_cmd+6),hl
        ld   a,8
        ld   (m4fix_cmd+8),a
        ld   a,$D0
m4fix_h:
        ld   (m4fix_cmd+14),a
        ld   a,(ix+5)
        ld   (m4fix_cmd+10),a
        ret

; Suite du dessin d'une tranche : ET avec le masque, puis OU avec le dessin. Toute couleur reste utilisable, 0 comprise.
m4fix_step:
        push ix
        call m4fix_ix
        ld   a,(m4fix_seq)
        ld   b,(ix+8)
        ld   c,$91
        dec  a
        ld   a,2
        jr   z,m4fix_t1
        ld   b,(ix+6)
        inc  c
        xor  a
m4fix_t1:
        ld   (m4fix_seq),a
IFDEF M4PAG_RAM
        or   a
        jr   nz,m4fix_t4
        push bc
        call m4pag_fix
        pop  bc
m4fix_t4:
ENDIF
        ld   a,c
        call m4fix_h
        call m4fix_geom
m4fix_send:
        pop  ix
        ld   hl,m4fix_cmd
        jp   m4bg_send

; Source (x en B) et destination de la tranche m4fix_k de l'objet IX, dans le decor
m4fix_geom:
        ld   a,(ix+2)
        and  7
        ld   e,a
        ld   a,(m4fix_k)
        add  a,a
        add  a,a
        add  a,a
        sub  e                  ; debut de la tranche dans le dessin
        ld   c,8
        jr   nc,m4fix_t2
        add  a,c                ; premiere tranche, entamee
        ld   c,a
        xor  a
m4fix_t2:
        ld   e,a
        ld   a,(ix+4)
        sub  e
        cp   c
        jr   nc,m4fix_t3
        ld   c,a
m4fix_t3:
        ld   a,c
        ld   (m4fix_cmd+8),a
        ld   a,b
        add  a,e
        ld   (m4fix_cmd),a
        ld   a,(ix+2)
        add  a,e
        ld   (m4fix_cmd+4),a
        ld   l,(ix+7)
        ld   h,1
        ld   (m4fix_cmd+2),hl
        ld   l,(ix+3)
        ld   h,0
        ld   (m4fix_cmd+6),hl
        ret
