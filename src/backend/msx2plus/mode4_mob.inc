; Objets mobiles (boss, gros tirs, flammes) dessines en bitmap : ils n'occupent aucun sprite et ne clignotent jamais.
; ASM Z80 (z88dk-z80asm), sans appel BIOS, sans rien de propre a un jeu. S'utilise avec mode4_bg.inc et mode4_spr.inc.
; Pour une salle dont le decor ne defile pas en largeur. Le reste passe en sprites, comme d'habitude.
;
; Avant inclusion des fichiers mode4, definir :
;   M4MOB_RAM    123 octets de RAM exclusifs, visibles pendant l'interruption
;   M4MOB_BUF    3840 octets de RAM exclusifs, adresse multiple de 256 ; inutiles pendant l'interruption
;   M4MOB_VAR    1024 octets, de meme
; Donnees : tools/mode4/convert.py --mobiles, puis commun.py poses (fichiers .mob).
;
;   m4mob_load   HL      donnees de la salle, banque deja en place. Apres m4bg_load et m4spr_init, interruptions coupees.
;                        Rend HL = la suite des donnees
;                        Nombre de poses + 128 : salle en secours. Tout va aux sprites ; l'objet qui n'y tient pas, meme en version
;                        reduite, est dessine en bitmap dans cette image-la (mode4_objets.inc), et redevient sprite des qu'il tient
;   m4mob_page           decor redessine d'un coup (m4bg_redraw) : refait le fond propre
; puis, a chaque image, interruptions permises :
;   m4mob_begin  B, C    ceux que recevra m4bg_scroll
;   m4mob_put    A,HL,DE numero (128 a 255), x et y signes. Dans l'ordre de priorite, le premier au-dessus.
;                        Rend la retenue si l'objet ne peut pas etre dessine : le donner alors aux sprites
;   m4mob_end            prepare les dessins ; m4bg_work et m4bg_pump les font pendant que le Z80 place les sprites
;   m4bg_flush, puis m4mob_ready, puis m4bg_scroll, dans cet ordre, a la place de m4bg_scroll puis m4bg_flush
; et m4mob_conv dans l'attente : convertit peu a peu les poses, des plans de sprites vers la VRAM. En attendant, retenue.
;
; Principe : le fond propre est en page 2. Tout rectangle qui change est refait a part (fond, puis les objets qui le touchent),
; et recopie dans l'image au VBlank, en meme temps que les sprites changent : rien n'est jamais vu a moitie dessine.
; Entre m4mob_ready et ce VBlank, aucune commande n'est lancee.
; Un objet ainsi dessine passe derriere tous les sprites. Ne pas s'en servir sur des tuiles animees ni des objets fixes.
;
; VRAM : page 2 = fond propre, page 3 = poses, page 1 lignes 144-255 = brouillon.
; Toutes detruisent AF, BC, DE, HL et IX ; m4mob_conv aussi IY.

defc M4MOB_SLOTS = 8

defc m4mob_rdy   = M4MOB_RAM            ; 1 = rectangles prets, a recopier au VBlank
defc m4mob_busy  = M4MOB_RAM+1          ; 1 = commandes a lancer
defc m4mob_nb    = M4MOB_RAM+2          ; rectangles a recopier
defc m4mob_blit  = M4MOB_RAM+3          ; R#32 a R#46 de chacun

; Fiche : x, y, largeur, hauteur, dx, dy, puis l'adresse de la pose, octet haut a 0 une fois convertie
defc m4mob_tab   = M4MOB_BUF
defc m4mob_pix   = M4MOB_BUF+$0400      ; pose en conversion, un octet par pixel, 2816 au plus
defc m4mob_q     = M4MOB_VAR+$0200      ; commandes : sx, sy, dx, dy, nx, ny, pages (source, destination x 16), R#46
; Objet : x et y du premier pixel, x et y du dernier, x et y de la source, numero, deja traite
defc M4MOB_QMAX  = 64

defc m4mob_new   = M4MOB_VAR            ; objets de l'image en preparation
defc m4mob_old   = M4MOB_VAR+64         ; et de la precedente
defc m4mob_ord   = M4MOB_VAR+128        ; numeros a convertir, 120 au plus
defc m4mob_n     = M4MOB_VAR+248
defc m4mob_on    = M4MOB_VAR+249
defc m4mob_bx    = M4MOB_VAR+250
defc m4mob_by    = M4MOB_VAR+251
defc m4mob_tot   = M4MOB_VAR+252        ; poses de la salle, 0 = module au repos
defc m4mob_ci    = M4MOB_VAR+253        ; poses converties
defc m4mob_cs    = M4MOB_VAR+254        ; etape de la conversion
defc m4mob_cl    = M4MOB_VAR+255        ; ligne envoyee
defc m4mob_cb    = M4MOB_VAR+256        ; blocs restants
defc m4mob_ck    = M4MOB_VAR+257        ; plan du bloc
defc m4mob_cp    = M4MOB_VAR+258        ; adresse du bloc
defc m4mob_qw    = M4MOB_VAR+260        ; commandes ecrites, lancees
defc m4mob_qr    = M4MOB_VAR+261
defc m4mob_x     = M4MOB_VAR+262        ; rectangle a refaire : premier et dernier pixel
defc m4mob_y     = M4MOB_VAR+263
defc m4mob_ex    = M4MOB_VAR+264
defc m4mob_ey    = M4MOB_VAR+265
defc m4mob_wx    = M4MOB_VAR+266        ; sa place au brouillon
defc m4mob_wy    = M4MOB_VAR+267
defc m4mob_wp    = M4MOB_VAR+268        ; page de destination x 16
defc m4mob_sx    = M4MOB_VAR+269        ; place libre au brouillon, hauteur de la rangee
defc m4mob_sy    = M4MOB_VAR+270
defc m4mob_sh    = M4MOB_VAR+271
defc m4mob_full  = M4MOB_VAR+272        ; 1 = une commande n'a pas trouve de place
defc m4mob_cmd   = M4MOB_VAR+273        ; 15 octets
defc m4mob_px    = M4MOB_VAR+288
defc m4mob_py    = M4MOB_VAR+290
defc m4mob_col   = M4MOB_VAR+292        ; 16 octets
defc m4mob_big   = M4MOB_VAR+308        ; le plus grand objet a refaire, son rectangle
defc m4mob_brec  = M4MOB_VAR+310
defc m4mob_nbig  = M4MOB_VAR+314
defc m4mob_sec   = M4MOB_VAR+315        ; 0 = salle ordinaire, 1 = secours, 2 = secours permis pour l'objet en cours
defc m4mob_ref   = M4MOB_VAR+316        ; 1 = l'objet en cours n'a pas tenu en sprites, rien n'en est pose

; ---------------------------------------------------------------- salle
m4mob_load:
        push hl
        ld   hl,m4mob_tab
        ld   de,m4mob_tab+1
        ld   bc,1023
        ld   (hl),0
        ldir
        ld   hl,m4mob_n
        ld   de,m4mob_n+1
        ld   bc,14
        ld   (hl),0
        ldir
        call m4mob_off
        pop  hl
        ld   a,(hl)
        inc  hl
        ld   c,a
        rlca
        and  1
        ld   (m4mob_sec),a
        ld   a,c
        and  127
        ld   (m4mob_tot),a
        ret  z
        ld   b,a
        ld   de,m4mob_ord
m4mob_l1:
        push bc
        ld   a,(hl)
        inc  hl
        ld   (de),a
        inc  de
        push de
        call m4mob_fiche
        ld   a,(hl)
        inc  hl
        ld   (ix+6),a
        ld   a,(hl)
        inc  hl
        ld   (ix+7),a
        push ix
        pop  de
        ld   bc,6
        ldir
        pop  de
        pop  bc
        djnz m4mob_l1
        push hl
        call m4mob_copy
        pop  hl
        ret

; Rien a montrer, rien a faire
m4mob_off:
        xor  a
        ld   (m4mob_rdy),a
        ld   (m4mob_busy),a
        ld   (m4mob_nb),a
        ret

; IX = fiche du numero A. Detruit AF et DE.
m4mob_fiche:
        push hl
        add  a,a
        ld   l,a
        ld   h,0
        add  hl,hl
        add  hl,hl
        ld   de,m4mob_tab
        add  hl,de
        ex   (sp),hl
        pop  ix
        ret

m4mob_page:
        ld   a,(m4mob_tot)
        or   a
        ret  z
        di                      ; une fois par ecran neuf
        call m4mob_copy
        ei
        ret
; Page 0 -> page 2, interruptions coupees
m4mob_copy:
        xor  a
        ld   (m4mob_on),a
        call m4mob_sel
        call m4mob_ce
        ld   hl,m4mob_all
        call m4mob_out
        call m4mob_ce
        jr   m4mob_uns
m4mob_all:
        defb 0,0,0,0, 0,0,0,2, 0,1,0,1, 0,0,$D0

m4mob_sel:                      ; S#2 en vue, interruptions coupees
        ld   a,2
        jr   m4mob_u1
m4mob_uns:
        xor  a
m4mob_u1:
        out  ($99),a
        ld   a,$8F
        out  ($99),a
        ret
m4mob_ce:                       ; attend la fin de la commande
        in   a,($99)
        rrca
        jr   c,m4mob_ce
        ret
m4mob_out:                      ; 15 registres en HL, interruptions coupees
        ld   a,32
        out  ($99),a
        ld   a,$91
        out  ($99),a
        ld   bc,$0F9B
        otir
        ret

; Z : le VDP a fini ses commandes. Interruptions coupees
m4mob_free:
        call m4mob_sel
        in   a,($99)
        ld   b,a
        call m4mob_uns
        bit  0,b
        ret

; Appele par m4bg_vblank avec l'image : recopie les rectangles, le dernier sans attendre
m4mob_show:
        ld   a,(m4mob_rdy)
        or   a
        ret  z
        xor  a
        ld   (m4mob_rdy),a
        call m4mob_sel
        ld   a,(m4mob_nb)
        ld   hl,m4mob_blit
m4mob_s1:
        push af
        call m4mob_ce
        call m4mob_out
        pop  af
        dec  a
        jr   nz,m4mob_s1
        jr   m4mob_uns

; ---------------------------------------------------------------- image
m4mob_begin:
        ld   a,b
        ld   (m4mob_bx),a
        ld   a,c
        ld   (m4mob_by),a
        xor  a
        ld   (m4mob_n),a
        ret

m4mob_put:
        ld   (m4mob_px),hl
        ld   (m4mob_py),de
        ld   c,a
        ld   a,(m4mob_tot)
        or   a
        jp   z,m4mob_no
        ld   a,(m4mob_n)
        cp   M4MOB_SLOTS
        jp   nc,m4mob_no
        ld   a,c
        ld   (m4mob_wp),a
        call m4mob_fiche
        ld   a,(ix+2)
        or   a
        jp   z,m4mob_no
        ld   a,(ix+7)
        or   a
        jr   nz,m4mob_no        ; pas encore convertie
        ld   a,(ix+5)
        ld   hl,(m4mob_py)
        call m4mob_add
        ld   b,(ix+3)
        ld   d,192
        call m4mob_clip
        jr   c,m4mob_hid
        ld   e,a
        ld   a,(m4bg_lock)
        or   a
        jr   z,m4mob_p1
        ld   a,e                ; sous le HUD
        cp   16
        jr   c,m4mob_no
m4mob_p1:
        ld   a,(m4mob_by)
        add  a,e
        ld   (m4mob_y),a
        ld   e,a
        ld   a,b
        dec  a
        add  a,e
        jr   c,m4mob_no         ; a cheval sur la fin de l'anneau
        ld   (m4mob_ey),a
        ld   a,(ix+1)
        add  a,c
        ld   (m4mob_wy),a
        ld   a,(ix+4)
        ld   hl,(m4mob_px)
        call m4mob_add
        ld   b,(ix+2)
        ld   d,0
        call m4mob_clip
        jr   c,m4mob_hid
        ld   e,a
        ld   a,(m4mob_bx)
        add  a,e
        ld   e,a
        ld   a,b
        dec  a
        add  a,e
        jr   c,m4mob_no
        ld   d,a
        ld   hl,m4mob_n
        ld   a,(hl)
        inc  (hl)
        add  a,a
        add  a,a
        add  a,a
        ld   l,a
        ld   h,m4mob_new/256
        ld   (hl),e
        inc  l
        ld   a,(m4mob_y)
        ld   (hl),a
        inc  l
        ld   (hl),d
        inc  l
        ld   a,(m4mob_ey)
        ld   (hl),a
        inc  l
        ld   a,(ix+0)
        add  a,c
        ld   (hl),a
        inc  l
        ld   a,(m4mob_wy)
        ld   (hl),a
        inc  l
        ld   a,(m4mob_wp)
        ld   (hl),a
m4mob_hid:                      ; hors de l'image : rien a dessiner, mais rien a refuser
        or   a
        ret
m4mob_no:
        scf
        ret

; HL = HL + A signe
m4mob_add:
        ld   e,a
        rla
        sbc  a,a
        ld   d,a
        add  hl,de
        ret

; HL = position signee, B = longueur, D = limite (0 = 256) -> A = position, B = longueur, C = ce qui manque au debut ; retenue : invisible
m4mob_clip:
        bit  7,h
        jr   z,m4mob_c1
        inc  h
        jr   nz,m4mob_no
        ld   a,l
        neg
        jr   z,m4mob_no
        ld   c,a
        cp   b
        jr   nc,m4mob_no
        ld   a,b
        sub  c
        ld   b,a
        xor  a
        ret
m4mob_c1:
        ld   a,h
        or   a
        jr   nz,m4mob_no
        ld   c,a
        or   d
        jr   z,m4mob_c2
        ld   a,l
        cp   d
        jr   nc,m4mob_no
m4mob_c2:
        ld   a,d
        sub  l
        jr   z,m4mob_c3
        cp   b
        jr   nc,m4mob_c3
        ld   b,a
m4mob_c3:
        ld   a,l
        or   a
        ret

m4mob_end:
        ld   a,(m4mob_tot)
        or   a
        ret  z
        xor  a
        ld   (m4mob_nb),a
        ld   (m4mob_qw),a
        ld   (m4mob_qr),a
        ld   (m4mob_sx),a
        ld   (m4mob_sh),a
        ld   (m4mob_nbig),a
        ld   a,144
        ld   (m4mob_sy),a
        ld   a,(m4mob_full)
        or   a
        call nz,m4mob_tout
        ld   hl,m4mob_new+7
        ld   de,8
        ld   b,2*M4MOB_SLOTS
        xor  a
m4mob_e1:
        ld   (hl),a
        add  hl,de
        djnz m4mob_e1
        ; ceux qui n'ont pas change
        ld   a,(m4mob_n)
        or   a
        jp   z,m4mob_e9
        ld   b,a
        ld   ix,m4mob_new
m4mob_e2:
        ld   a,(m4mob_on)
        or   a
        jr   z,m4mob_e71
        ld   c,a
        ld   de,m4mob_old
m4mob_e3:
        ld   a,(de)
        cp   (ix+0)
        jr   nz,m4mob_e51
        push de
        push ix
        pop  hl
        push bc
        ld   b,7
m4mob_e4:
        ld   a,(de)
        cp   (hl)
        jr   nz,m4mob_e5
        inc  e
        inc  l
        djnz m4mob_e4
        ld   a,1
        ld   (hl),a
        ld   (de),a
        cp   a                  ; Z : trouve
m4mob_e5:
        pop  bc
        pop  de
        jr   z,m4mob_e6
m4mob_e51:
        ld   a,e
        add  a,8
        ld   e,a
        dec  c
        jr   nz,m4mob_e3
m4mob_e6:
        ld   de,8
        add  ix,de
        djnz m4mob_e2
m4mob_e71:
        ; les autres : nouveau rectangle, reuni a un ancien qu'il touche
        ; le plus grand passe en dernier : sa copie, la plus longue, se fait sans que personne l'attende
        ld   a,(m4mob_n)
        ld   b,a
        ld   ix,m4mob_new
        ld   c,0
m4mob_g1:
        ld   a,(ix+7)
        or   a
        jr   nz,m4mob_g2
        ld   a,(ix+3)
        sub  (ix+1)
        rra                     ; pas de retenue
        ld   d,a
        ld   a,(ix+2)
        sub  (ix+0)
        rra
        add  a,d                ; demi-perimetre
        cp   c
        jr   c,m4mob_g2
        ld   c,a
        ld   (m4mob_big),ix
        ld   a,1
        ld   (m4mob_nbig),a
m4mob_g2:
        ld   de,8
        add  ix,de
        djnz m4mob_g1
        ld   a,(m4mob_nbig)
        or   a
        jr   z,m4mob_e9
        ld   ix,(m4mob_big)
        ld   (ix+7),1
        call m4mob_rect
        call m4mob_unir
        ld   hl,m4mob_x
        ld   de,m4mob_brec
        ld   bc,4
        ldir
        ld   a,(m4mob_n)
        ld   b,a
        ld   ix,m4mob_new
m4mob_e7:
        ld   a,(ix+7)
        or   a
        jr   nz,m4mob_e8
        push bc
        call m4mob_rect
        call m4mob_unir
        push ix
        call m4mob_emit
        pop  ix
        pop  bc
m4mob_e8:
        ld   de,8
        add  ix,de
        djnz m4mob_e7
m4mob_e9:
        ; les anciens disparus
        ld   a,(m4mob_on)
        or   a
        jr   z,m4mob_e12
        ld   b,a
        ld   ix,m4mob_old
m4mob_e10:
        ld   a,(ix+7)
        or   a
        jr   nz,m4mob_e11
        push bc
        call m4mob_rect
        push ix
        call m4mob_emit
        pop  ix
        pop  bc
m4mob_e11:
        ld   de,8
        add  ix,de
        djnz m4mob_e10
m4mob_e12:
        ld   a,(m4mob_nbig)
        or   a
        jr   z,m4mob_e15
        ld   hl,m4mob_brec
        ld   de,m4mob_x
        ld   bc,4
        ldir
        call m4mob_emit
m4mob_e15:
        ld   hl,m4mob_new
        ld   de,m4mob_old
        ld   bc,8*M4MOB_SLOTS
        ldir
        ld   a,(m4mob_n)
        ld   (m4mob_on),a
        ld   a,(m4mob_qw)
        or   a
        ret  z
        ld   a,1
        ld   (m4mob_busy),a
        ret

m4mob_ready:
        ld   a,(m4mob_nb)
        or   a
        ret  z
        ld   a,1
        ld   (m4mob_rdy),a
        ret

; La file a deborde a l'image precedente (rare) : remet tout le fond propre, dans l'image, avant les objets
m4mob_tout:
        xor  a
        ld   (m4mob_full),a
        ld   (m4mob_on),a
        ld   a,(m4mob_by)
        add  a,16
        ld   (m4mob_y),a
        ld   b,a
        ld   a,175
        add  a,b
        jr   nc,m4mob_o1
        ld   a,255
m4mob_o1:
        ld   (m4mob_ey),a
        xor  a
        call m4mob_o2
        ld   a,128
m4mob_o2:
        ld   (m4mob_x),a
        add  a,127
        ld   (m4mob_ex),a
        ld   a,(m4mob_n)        ; le fond seul
        push af
        xor  a
        ld   (m4mob_n),a
        call m4mob_emit
        pop  af
        ld   (m4mob_n),a
        ret

; Rectangle a refaire = objet IX
m4mob_rect:
        push ix
        pop  hl
        ld   de,m4mob_x
        ld   bc,4
        ldir
        ret

; Le reunit au premier ancien objet, pas encore traite, qu'il touche
m4mob_unir:
        ld   a,(m4mob_on)
        or   a
        ret  z
        ld   b,a
        ld   iy,m4mob_old
m4mob_n1:
        ld   a,(iy+7)
        or   a
        jr   nz,m4mob_n2
        ld   a,(m4mob_ex)
        cp   (iy+0)
        jr   c,m4mob_n2
        ld   a,(m4mob_ey)
        cp   (iy+1)
        jr   c,m4mob_n2
        ld   hl,m4mob_x
        ld   a,(iy+2)
        cp   (hl)
        jr   c,m4mob_n2
        inc  hl
        ld   a,(iy+3)
        cp   (hl)
        jr   c,m4mob_n2
        ld   (iy+7),1
        ld   a,(iy+1)           ; HL = m4mob_y
        cp   (hl)
        jr   nc,m4mob_n3
        ld   (hl),a
m4mob_n3:
        dec  hl
        ld   a,(iy+0)
        cp   (hl)
        jr   nc,m4mob_n4
        ld   (hl),a
m4mob_n4:
        ld   hl,m4mob_ex
        ld   a,(iy+2)
        cp   (hl)
        jr   c,m4mob_n5
        ld   (hl),a
m4mob_n5:
        inc  hl
        ld   a,(iy+3)
        cp   (hl)
        ret  c
        ld   (hl),a
        ret
m4mob_n2:
        ld   de,8
        add  iy,de
        djnz m4mob_n1
        ret

; Commandes qui refont le rectangle : fond propre, puis les objets qui le touchent, du dernier au premier
m4mob_emit:
        ld   hl,m4mob_x
        res  0,(hl)
        ld   hl,m4mob_ex
        set  0,(hl)
        ld   a,(m4mob_ey)
        ld   hl,m4mob_y
        sub  (hl)
        inc  a
        ld   b,a                ; B = hauteur
        ld   a,(m4mob_ex)
        ld   hl,m4mob_x
        sub  (hl)
        inc  a
        ld   c,a                ; C = largeur
        ld   a,(m4mob_nb)
        cp   M4MOB_SLOTS
        jr   nc,m4mob_i3
        ld   a,(m4mob_sx)
        add  a,c
        jr   nc,m4mob_i2
        jr   z,m4mob_i2
        call m4mob_row
m4mob_i2:
        ld   a,(m4mob_sy)
        dec  a
        add  a,b
        jr   c,m4mob_i3
        ld   a,(m4mob_sx)
        ld   (m4mob_wx),a
        add  a,c
        ld   (m4mob_sx),a
        push af
        ld   a,(m4mob_sy)
        ld   (m4mob_wy),a
        ld   hl,m4mob_sh
        ld   a,b
        cp   (hl)
        jr   c,m4mob_i1
        ld   (hl),a
m4mob_i1:
        pop  af
        call z,m4mob_row        ; rangee pleine au pixel pres
        ld   a,$10
        jr   m4mob_i4
m4mob_row:
        ld   hl,m4mob_sh
        ld   a,(m4mob_sy)
        add  a,(hl)
        jr   nc,m4mob_w1
        ld   a,255              ; brouillon plein
m4mob_w1:
        ld   (m4mob_sy),a
        xor  a
        ld   (hl),a
        ld   (m4mob_sx),a
        ret
m4mob_i3:                       ; plus de place : directement dans l'image
        ld   hl,(m4mob_x)
        ld   (m4mob_wx),hl
        xor  a
m4mob_i4:
        ld   (m4mob_wp),a
        push bc
        call m4mob_slot
        jr   nc,m4mob_i5
        ex   de,hl
        ld   hl,m4mob_x
        ldi
        ldi
        ld   hl,m4mob_wx
        ldi
        ldi
        ex   de,hl
        pop  bc
        push bc
        ld   (hl),c
        inc  l
        ld   (hl),b
        inc  l
        ld   a,(m4mob_wp)
        or   2
        ld   (hl),a
        inc  l
        ld   (hl),$D0
m4mob_i5:
        ld   a,(m4mob_n)
        or   a
        jp   z,m4mob_i9
        ld   b,a
        add  a,a
        add  a,a
        add  a,a
        sub  8
        ld   e,a
        ld   d,0
        ld   ix,m4mob_new
        add  ix,de
m4mob_i6:
        ld   a,(m4mob_ex)
        cp   (ix+0)
        jp   c,m4mob_i7
        ld   a,(m4mob_ey)
        cp   (ix+1)
        jp   c,m4mob_i7
        ld   hl,m4mob_x
        ld   a,(ix+2)
        cp   (hl)
        jr   c,m4mob_i7
        inc  hl
        ld   a,(ix+3)
        cp   (hl)
        jr   c,m4mob_i7
        push bc
        ; D, E = premier et dernier pixel communs
        ld   a,(m4mob_x)
        cp   (ix+0)
        jr   nc,m4mob_i61
        ld   a,(ix+0)
m4mob_i61:
        ld   d,a
        ld   a,(m4mob_ex)
        cp   (ix+2)
        jr   c,m4mob_i62
        ld   a,(ix+2)
m4mob_i62:
        sub  d
        jr   c,m4mob_i8
        inc  a
        ld   e,a                ; largeur
        ld   a,(m4mob_y)
        cp   (ix+1)
        jr   nc,m4mob_i63
        ld   a,(ix+1)
m4mob_i63:
        ld   b,a
        ld   a,(m4mob_ey)
        cp   (ix+3)
        jr   c,m4mob_i64
        ld   a,(ix+3)
m4mob_i64:
        sub  b
        jr   c,m4mob_i8
        inc  a
        ld   c,a                ; hauteur
        call m4mob_slot
        jr   nc,m4mob_i8
        ld   a,d
        sub  (ix+0)
        add  a,(ix+4)
        ld   (hl),a
        inc  l
        ld   a,b
        sub  (ix+1)
        add  a,(ix+5)
        ld   (hl),a
        inc  l
        push de
        ld   a,(m4mob_x)
        ld   e,a
        ld   a,(m4mob_wx)
        add  a,d
        sub  e
        ld   (hl),a
        inc  l
        ld   a,(m4mob_y)
        ld   e,a
        ld   a,(m4mob_wy)
        add  a,b
        sub  e
        ld   (hl),a
        pop  de
        inc  l
        ld   (hl),e
        inc  l
        ld   (hl),c
        inc  l
        ld   a,(m4mob_wp)
        or   3
        ld   (hl),a
        inc  l
        ld   (hl),$98           ; LMMM, couleur 0 transparente
m4mob_i8:
        pop  bc
m4mob_i7:
        ld   de,-8
        add  ix,de
        dec  b
        jp   nz,m4mob_i6
m4mob_i9:
        pop  bc
        ld   a,(m4mob_wp)
        or   a
        ret  z
        ld   hl,m4mob_nb        ; et la recopie au VBlank
        ld   a,(hl)
        inc  (hl)
        ld   e,a
        add  a,a
        add  a,a
        add  a,a
        add  a,a
        sub  e
        ld   e,a
        ld   d,0
        ld   hl,m4mob_blit
        add  hl,de
        ld   de,(m4mob_wx)
        call m4mob_i10
        ld   (hl),1
        inc  hl
        ld   de,(m4mob_x)
        call m4mob_i10
        ld   (hl),0
        inc  hl
        ld   e,c
        ld   d,b
        call m4mob_i10
        ld   (hl),0
        inc  hl
        ld   (hl),0
        inc  hl
        ld   (hl),0
        inc  hl
        ld   (hl),$D0
        ret
m4mob_i10:
        ld   (hl),e
        inc  hl
        ld   (hl),0
        inc  hl
        ld   (hl),d
        inc  hl
        ret

; Place d'une commande : HL, et la retenue ; sans retenue, file pleine. Preserve BC et DE.
m4mob_slot:
        ld   hl,m4mob_qw
        ld   a,(hl)
        cp   M4MOB_QMAX
        jr   nc,m4mob_z1
        inc  (hl)
        add  a,a
        add  a,a
        add  a,a
        ld   l,a
        ld   a,m4mob_q/256
        adc  a,0
        ld   h,a
        scf
        ret
m4mob_z1:
        ld   a,1
        ld   (m4mob_full),a
        or   a
        ret

; VDP libre : commande suivante. Rend NZ. Preserve IX, IY et l'autre jeu.
m4mob_step:
        ld   a,(m4mob_qw)
        ld   hl,m4mob_qr
        cp   (hl)
        jr   nz,m4mob_t1
        xor  a
        ld   (m4mob_busy),a
        inc  a
        ret
m4mob_t1:
        ld   b,(hl)
        inc  (hl)
        cp   (hl)
        jr   nz,m4mob_t3
        xor  a                  ; la derniere : m4mob_show attendra sa fin
        ld   (m4mob_busy),a
m4mob_t3:
        ld   a,b
        add  a,a
        add  a,a
        add  a,a
        ld   l,a
        ld   a,m4mob_q/256
        adc  a,0
        ld   h,a
        push hl
        ld   a,l
        add  a,6
        ld   l,a
        ld   b,(hl)             ; pages
        pop  hl
        ld   de,m4mob_cmd
        ld   a,b
        and  3
        call m4mob_t2
        ld   a,b
        rrca
        rrca
        rrca
        rrca
        and  3
        call m4mob_t2
        xor  a
        call m4mob_t2
        inc  l
        ld   a,(hl)
        ld   (m4mob_cmd+14),a
        xor  a
        ld   (m4mob_cmd+12),a
        ld   (m4mob_cmd+13),a
        ld   hl,m4mob_cmd
        jp   m4bg_send
m4mob_t2:                       ; x, 0, y, page
        ld   c,a
        ld   a,(hl)
        ld   (de),a
        inc  hl
        inc  de
        xor  a
        ld   (de),a
        inc  de
        ld   a,(hl)
        ld   (de),a
        inc  hl
        inc  de
        ld   a,c
        ld   (de),a
        inc  de
        ret

; ---------------------------------------------------------------- conversion, un plan ou huit lignes par appel. NZ : a rappeler
m4mob_conv:
        ld   a,(m4mob_tot)
        ld   hl,m4mob_ci
        cp   (hl)
        ret  z
        ld   e,(hl)
        ld   d,0
        ld   hl,m4mob_ord
        add  hl,de
        ld   a,(hl)
        call m4mob_fiche
        ld   a,(ix+2)           ; C = largeur paire
        inc  a
        and  $FE
        ld   c,a
        ld   a,(m4mob_cs)
        dec  a
        jr   z,m4mob_v3
        dec  a
        jp   z,m4mob_v8
        ; debut : efface la place
        ld   b,(ix+3)
        ld   e,c
        ld   d,0
        ld   hl,-1
m4mob_v1:
        add  hl,de
        djnz m4mob_v1
        ld   c,l
        ld   b,h
        ld   hl,m4mob_pix
        ld   de,m4mob_pix+1
        ld   (hl),0
        ldir
        ld   a,(m4spr_bank)
        call m4_bank
        ld   l,(ix+6)
        ld   h,(ix+7)
        ld   a,(hl)
        ld   (m4mob_cb),a
        inc  hl
        ld   (m4mob_cp),hl
        xor  a
        ld   (m4mob_ck),a
        ld   (m4mob_cl),a
        inc  a
m4mob_v2:
        ld   (m4mob_cs),a
        or   1
        ret
m4mob_v3:                       ; un plan
        ld   a,(m4mob_cb)
        or   a
        jr   nz,m4mob_v4
        ld   hl,m4mob_pix
        ld   (m4mob_cp),hl
        ld   a,2
        jr   m4mob_v2
m4mob_v4:
        ld   a,(m4spr_bank)
        call m4_bank
        ld   hl,(m4mob_cp)
        ld   a,(hl)
        inc  hl
        push hl
        sub  (ix+5)
        ld   b,a
        ld   e,c
        ld   d,0
        ld   hl,m4mob_pix
        or   a
        jr   z,m4mob_v6
        jp   p,m4mob_v5
        ex   de,hl              ; au-dessus du dessin : ces lignes sont vides
        ld   a,l
        neg
        ld   l,a
        ld   h,$FF
        ex   de,hl
        ld   a,b
        neg
        ld   b,a
m4mob_v5:
        add  hl,de
        djnz m4mob_v5
m4mob_v6:
        ex   de,hl
        pop  hl
        ld   a,(hl)             ; dx
        inc  hl
        sub  (ix+4)
        push hl
        ex   de,hl
        call m4mob_add
        ex   (sp),hl            ; pile : destination
        ld   b,(hl)             ; plans du bloc
        inc  hl
        ld   e,(hl)
        inc  hl
        ld   d,(hl)
        inc  hl
        ld   a,(m4mob_ck)
        ld   c,a
        add  a,e
        ld   e,a
        jr   nc,m4mob_v7
        inc  d
m4mob_v7:
        ld   a,c
        inc  a
        cp   b
        jr   c,m4mob_v71
        ld   (m4mob_cp),hl      ; bloc fini
        ld   hl,m4mob_cb
        dec  (hl)
        xor  a
m4mob_v71:
        ld   (m4mob_ck),a
        push de
        call m4spr_datc
        ld   de,m4mob_col
        ld   bc,16
        ldir
        pop  de
        call m4spr_data
        pop  de
        ld   iy,m4mob_col
        ld   b,16
m4mob_v72:
        push bc
        push de
        ld   a,(iy+0)
        inc  iy
        and  15
        ld   c,a
        ld   a,(hl)
        call m4mob_huit
        push hl
        ld   a,l
        add  a,16
        ld   l,a
        jr   nc,m4mob_v73
        inc  h
m4mob_v73:
        ld   a,(hl)
        call m4mob_huit
        pop  hl
        inc  hl
        ex   (sp),hl
        ld   a,(ix+2)
        inc  a
        and  $FE
        ld   e,a
        ld   d,0
        add  hl,de
        ex   de,hl
        pop  hl
        pop  bc
        djnz m4mob_v72
        or   1
        ret

; Huit pixels A de couleur C, par OU, en DE
m4mob_huit:
        or   a
        jr   nz,m4mob_h1
        ld   a,e
        add  a,8
        ld   e,a
        ret  nc
        inc  d
        ret
m4mob_h1:
        ld   b,8
m4mob_h2:
        add  a,a
        jr   nc,m4mob_h3
        ex   af,af'
        ld   a,(de)
        or   c
        ld   (de),a
        ex   af,af'
m4mob_h3:
        inc  de
        djnz m4mob_h2
        ret

m4mob_v8:                       ; huit lignes vers la page 3
        ld   b,8
m4mob_v81:
        push bc
        ld   a,(m4mob_cl)
        add  a,(ix+1)
        ld   d,a                ; D = ligne
        ld   e,(ix+0)
        srl  d
        rr   e                  ; DE = 128 x ligne + x / 2
        ld   a,d
        rlca
        rlca
        and  1
        or   6                  ; $18000
        di
        out  ($99),a
        ld   a,$8E
        out  ($99),a
        ld   a,e
        out  ($99),a
        ld   a,d
        and  $3F
        or   $40
        out  ($99),a
        ei
        ld   hl,(m4mob_cp)
        srl  c
        ld   b,c
m4mob_v82:
        ld   a,(hl)
        add  a,a
        add  a,a
        add  a,a
        add  a,a
        inc  hl
        or   (hl)
        inc  hl
        out  ($98),a
        djnz m4mob_v82
        ld   (m4mob_cp),hl
        pop  bc
        ld   hl,m4mob_cl
        inc  (hl)
        ld   a,(hl)
        cp   (ix+3)
        jr   z,m4mob_v83
        djnz m4mob_v81
        or   1
        ret
m4mob_v83:
        ld   (ix+7),0           ; prete
        ld   hl,m4mob_ci
        inc  (hl)
        xor  a
        jp   m4mob_v2
