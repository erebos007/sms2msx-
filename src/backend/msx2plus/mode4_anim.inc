; Tuiles animees du decor : feuilles, eau, torches. ASM Z80 (z88dk-z80asm), sans rien de propre a un jeu.
; S'utilise avec mode4_bg.inc.
;
; Avant inclusion des fichiers mode4, definir M4ANI_RAM : M4ANI_SIZE (293) octets de RAM exclusifs, adresse multiple
; de 256. m4bg_load prepare tout.
;
;   m4ani_set    A, B    le groupe A (0 a 7) passe a sa phase B. A appeler la ou le jeu SMS renvoie les motifs du groupe.
;                        Interruptions permises. Detruit AF, BC, DE et HL
;
; convert.py forme les groupes : des tuiles qui changent toujours ensemble. Seules leurs cases sont redessinees, dans
; m4bg_idle, donc dans l'attente du pas suivant : l'animation ne coute pas d'image. Jeu charge : elle prend du retard, sans plus.
; Limite : 4 cases animees par colonne ; les suivantes restent figees. Une case recouverte par un objet fixe aussi.

defc M4ANI_SIZE   = 293
defc m4ani_first  = M4ANI_RAM+256       ; premiere cellule animee
defc m4ani_busy   = M4ANI_RAM+257
defc m4ani_pos    = M4ANI_RAM+258       ; reprise du parcours des cases
defc m4ani_ptr    = M4ANI_RAM+259       ; 16 bits : case suivante de la colonne en cours ; bit 7 = colonne pleine
defc m4ani_grps   = M4ANI_RAM+261       ; 8 x : premiere cellule, nombre, decalage de la phase, a redessiner
; M4ANI_RAM : 32 colonnes de 4 cases, rangee + 1 (0 = fin) ; M4ANI_RAM+128 : leurs cellules en phase 0

defc M4ANI_HEAD   = M4BG_HEAD+$46               ; premiere cellule animee, 0, puis 8 x (premiere cellule, nombre)

m4ani_init:
        ld   hl,M4ANI_RAM
        ld   de,M4ANI_RAM+1
        ld   bc,M4ANI_SIZE-1
        ld   (hl),0
        ldir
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
        inc  e
        inc  e
        inc  e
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

; Colonne A : oublie ses cases. Garde A, BC et HL.
m4ani_open:
        push hl
        ld   l,a
        add  hl,hl
        add  hl,hl
        ld   h,M4ANI_RAM/256
        ld   (m4ani_ptr),hl
        ld   d,a
        xor  a
        ld   (hl),a
        inc  l
        ld   (hl),a
        inc  l
        ld   (hl),a
        inc  l
        ld   (hl),a
        ld   a,d
        pop  hl
        ret

; Cellule A >= m4ani_first ; B = rangees restantes. Note la case, rend la cellule de la phase en cours. Garde B et DE.
m4ani_add:
        ld   c,a
        ld   hl,(m4ani_ptr)
        bit  7,l
        jr   nz,m4ani_a2
        ld   a,M4BG_COL0+M4BG_COLN+1
        sub  b
        ld   (hl),a
        set  7,l
        ld   (hl),c
        res  7,l
        inc  l
        ld   a,l
        and  3
        jr   nz,m4ani_a1
        set  7,l
m4ani_a1:
        ld   (m4ani_ptr),hl
m4ani_a2:
        push bc
        ld   hl,m4ani_grps
        ld   b,8
m4ani_a3:
        ld   a,c
        sub  (hl)
        inc  l
        cp   (hl)
        inc  l
        jr   c,m4ani_a4
        inc  l
        inc  l
        djnz m4ani_a3
        ld   a,c
        pop  bc
        ret
m4ani_a4:
        ld   a,c
        add  a,(hl)
        pop  bc
        ret

m4ani_set:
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
        xor  a
        ld   (m4ani_pos),a
        ret

; Appele par m4bg_idle, VDP libre : une case de plus. Rend Z quand tout est dessine.
m4ani_step:
        ld   hl,m4ani_grps+3
        ld   de,4
        ld   b,8
m4ani_s1:
        ld   a,(hl)
        or   a
        jr   nz,m4ani_s2
        add  hl,de
        djnz m4ani_s1
        xor  a
        ld   (m4ani_busy),a
        ret
m4ani_s2:
        push hl
        dec  l
        dec  l
        ld   d,(hl)             ; nombre
        dec  l
        ld   e,(hl)             ; premiere
        ld   a,(m4ani_pos)
        ld   l,a
        ld   h,M4ANI_RAM/256
m4ani_s3:
        bit  7,l
        jr   nz,m4ani_s6
        ld   a,(hl)
        or   a
        jr   z,m4ani_s5
        ld   b,a
        set  7,l
        ld   a,(hl)
        res  7,l
        ld   c,a
        sub  e
        cp   d
        jr   c,m4ani_s7
m4ani_s4:
        inc  l
        jr   m4ani_s3
m4ani_s5:                       ; fin de la colonne
        ld   a,l
        or   3
        ld   l,a
        jr   m4ani_s4
m4ani_s6:                       ; groupe fini
        xor  a
        ld   (m4ani_pos),a
        pop  hl
        ld   (hl),a
        jr   m4ani_step
m4ani_s7:
        ld   a,l
        inc  a
        ld   (m4ani_pos),a
        pop  hl
        dec  l
        ld   a,c
        add  a,(hl)
        ld   c,a                ; cellule de la phase
        ld   a,(m4ani_pos)
        dec  a
        and  $7C
        add  a,a
        ld   (m4bg_cmd+4),a
        ld   a,b
        dec  a
        call m4bg_rowy
        ld   (m4bg_cmd+6),a
IFDEF M4FIX_RAM
        ld   hl,m4fix_slots     ; un objet fixe la recouvre : la laisser
        ld   b,M4FIX_SLOTS
m4ani_f1:
        push hl
        ld   a,(hl)
        or   a
        jr   z,m4ani_f2
        inc  l
        inc  l
        ld   a,(m4bg_cmd+4)
        add  a,7
        sub  (hl)
        inc  l
        ld   e,a
        ld   a,(m4bg_cmd+6)
        add  a,7
        sub  (hl)
        inc  l
        ld   d,a
        ld   a,(hl)             ; largeur
        inc  l
        add  a,6
        cp   e
        jr   c,m4ani_f2
        ld   a,(hl)             ; hauteur
        add  a,6
        cp   d
        jr   c,m4ani_f2
        pop  hl
        jp   m4ani_step
m4ani_f2:
        pop  hl
        ld   de,16
        add  hl,de
        djnz m4ani_f1
ENDIF
        ld   a,c
        add  a,a
        add  a,a
        add  a,a
        ld   (m4bg_cmd),a
        ld   a,c
        rrca
        rrca
        and  $38
        ld   (m4bg_cmd+2),a
        ld   hl,m4bg_cmd        ; le reste est celui de m4bg_draw
        jp   m4bg_send
