; Decor SMS mode 4 sur V9958, en SCREEN 5. ASM Z80 (z88dk-z80asm), sans appel BIOS, sans rien de propre a un jeu.
;
; Avant inclusion, definir M4BG_RAM : M4BG_SIZE (206) octets de RAM exclusifs.
; Donnees : une banque de 16 Ko par ecran, vue en $8000, produite par tools/mode4/convert.py.
; Mode d'emploi : docs/FRAMEWORK_MODE4_BG.md.
;
; Interruptions coupees :
;   m4bg_init            registres du VDP, ecran eteint
;   m4bg_load            charge la banque deja placee en $8000 : palette, cellules, decor, defilement
;   m4bg_show            allume l'ecran et l'interruption de VBlank
; Interruptions indifferentes :
;   m4bg_scroll  B, C    B = position de la camera (registre 8 SMS change de signe), C = registre 9 SMS
;                        horizontal : libre ; vertical : -16 a +16 autour de la valeur chargee
; Interruptions coupees :
;   m4bg_vblank          a appeler a chaque VBlank
;   m4bg_line            a appeler en tete de chaque interruption (H.KEYI), pour le HUD verrouille
; Interruptions permises (elles les reautorisent) :
;   m4bg_column  A, HL   colonne A (0-31) a redessiner ; HL = ses M4BG_COLN noms SMS, a partir de la rangee
;                        M4BG_COL0. Banque de l'ecran en $8000. A appeler AVANT le m4bg_scroll qui la montre
;   m4bg_redraw          redessine les 32 colonnes d'apres M4BG_NAMES : le jeu vient de changer tout l'ecran sans l'eteindre
;                        (porte, passage, salle suivante). Meme banque que m4bg_column. Environ 4 images
;   m4bg_work            lance une cellule si le VDP est libre. A appeler en boucle dans l'attente d'image du jeu.
;   m4bg_idle            avec mode4_anim.inc, a la place de m4bg_work dans cette attente, et la seulement : anime les tuiles
;                        Rend Z quand tout est dessine
;   m4bg_pump            idem, colonnes seules et sans attendre : a semer dans les longs calculs. Preserve IX et IY
;   m4bg_flush           dessine d'un trait tout ce que la prochaine image attend. Plus rapide que m4bg_work en boucle
;   m4bg_wants           rend Z si la prochaine image a deja tout son decor (detruit AF et HL)
;   m4bg_palette HL      64 octets : palette du terrain, puis du HUD. Prise en compte au VBlank suivant
;
; Le defilement n'est montre qu'une fois ses colonnes dessinees : un retard repete une image, sans jamais montrer
; un decor faux. m4bg_late (16 bits) compte ces images repetees.
;
; M4BG_FIXE, a definir avant si le jeu ne defile jamais de gauche a droite : R#25 a R#27, absents du V9938, ne sont pas
; ecrits. Decor plus haut que l'ecran : mode4_vert.inc (M4VER_RAM defini), qui dessine alors a la place de m4bg_load.
;
; Toutes detruisent AF, BC, DE et HL. R#15 vaut 0 a l'entree et a la sortie, comme le veut le BIOS.
;
; VRAM : page 0 = decor, anneau de 256 x 256 ; page 1 = cellules de 8 x 8.
; HUD verrouille (bit 6 du registre 0 SMS) : 16 lignes, sans defilement horizontal ; le vertical les emporte, comme sur la SMS. R#19 = M4BG_IRQ, 4 couleurs changees pendant la ligne 15,
; puis R#26 et R#27 a la fin de la ligne 15.

defc M4BG_SIZE  = 206
IFNDEF M4BG_IRQ
defc M4BG_IRQ   = 10            ; ligne d'interruption : m4bg_l0 doit etre atteint pendant la ligne 13
ENDIF
IFNDEF M4BG_COL0
defc M4BG_COL0  = 2             ; premiere rangee des colonnes entrantes
defc M4BG_COLN  = 22            ; nombre de rangees, 28 au plus
ENDIF
IFNDEF M4BG_MODE
defc M4BG_MODE  = $60           ; R#1 ecran allume ; $62 avec mode4_spr.inc
ENDIF
defc M4BG_NSWAP = 4             ; couleurs propres au HUD
defc M4BG_SLOT  = M4BG_COLN+1   ; numero de colonne, puis ses cellules

defc m4bg_cmd   = M4BG_RAM      ; 15 octets pour R#32..R#46
defc m4bg_next  = M4BG_RAM+15   ; R#26, R#27, R#23 demandes
defc m4bg_now   = M4BG_RAM+18   ; R#26, R#27 affiches
defc m4bg_nowy  = M4BG_RAM+20   ; R#23 affiche
defc m4bg_dirty = M4BG_RAM+21   ; defilement demande, pas encore affiche
defc m4bg_late  = M4BG_RAM+22   ; 16 bits : images repetees faute de colonne prete
defc m4bg_lock  = M4BG_RAM+24   ; 1 = HUD verrouille
defc m4bg_org   = M4BG_RAM+25   ; registre 9 au chargement
defc m4bg_qn    = M4BG_RAM+26   ; colonnes en attente, 2 au plus
defc m4bg_qr    = M4BG_RAM+27   ; case en cours de dessin, 0 ou 1
defc m4bg_row   = M4BG_RAM+28   ; 0 = colonne pas commencee, sinon 1 + cellules lancees
defc m4bg_palq  = M4BG_RAM+29   ; palette demandee
defc m4bg_paln  = M4BG_RAM+30   ; palette demandee : 32 octets a envoyer, puis 8 pour la coupure
defc m4bg_pal   = M4BG_RAM+70   ; palette affichee, meme forme
defc m4bg_palt  = m4bg_pal+32
defc m4bg_pre   = M4BG_RAM+110  ; prochaine copie : SX, SY, DY, NY, commande
defc m4bg_slots = M4BG_RAM+115  ; 2 cases
defc m4bg_swap  = M4BG_RAM+173  ; premiere entree propre au HUD
defc m4bg_celp  = M4BG_RAM+174  ; prochaine cellule de la colonne en cours, et la ligne ou elle va
defc m4bg_rowp  = M4BG_RAM+176
defc m4bg_rows  = M4BG_RAM+178  ; ligne de chacune des 28 rangees

IFNDEF M4BG_HEAD                 ; autre emplacement des donnees, en RAM par exemple : definir les deux
defc M4BG_HEAD   = $9700        ; $9700 a $9777 de la banque
defc M4BG_TABLE  = $8000        ; nom SMS sur 12 bits -> numero de cellule
ENDIF
IFNDEF M4BG_NAMES
defc M4BG_NAMES = $9000         ; table de noms de depart. Jeu reel : la definir avant, a l'adresse de sa copie en RAM
ENDIF
defc M4BG_PAL   = M4BG_HEAD+$00
defc M4BG_PALH  = M4BG_HEAD+$20
defc M4BG_COUNT = M4BG_HEAD+$40
defc M4BG_X     = M4BG_HEAD+$41
defc M4BG_Y     = M4BG_HEAD+$42
defc M4BG_EDGE  = M4BG_HEAD+$43
defc M4BG_FLAGS = M4BG_HEAD+$44         ; bit 0 = HUD verrouille, bit 1 = 8 pixels de gauche masques
defc M4BG_SWAP  = M4BG_HEAD+$45         ; premiere des entrees propres au HUD
defc M4BG_CIDX  = M4BG_HEAD+$58         ; indice CRAM SMS de chaque couleur : 16 du terrain, 16 du HUD, 255 = aucun
defc M4BG_CELLS = $9800

; ---------------------------------------------------------------- mise en route
m4bg_init:
IFDEF M4PAG_RAM
        call m4pag_puce
ENDIF
IFDEF M4ANI_RAM
        xor  a                  ; m4bg_idle peut servir avant le premier ecran
        ld   (m4ani_busy),a
ENDIF
        ld   hl,m4bg_regs
m4bg_i1:
        ld   a,(hl)
        inc  hl
        cp   $FF
        ret  z
        ld   b,(hl)
        inc  hl
IFDEF M4PAG_RAM
        cp   25                 ; absent du V9938
        jr   nz,m4bg_i3
        ld   a,(m4pag_38)
        or   a
        jr   nz,m4bg_i1
        ld   a,25
m4bg_i3:
ENDIF
        call m4bg_wreg
        jr   m4bg_i1

m4bg_regs:
        defb 0,$06              ; SCREEN 5
        defb 1,$20              ; ecran eteint
        defb 2,$1F              ; page 0
        defb 8,$2A              ; couleur 0 pleine, sprites coupes
        defb 9,$02              ; 192 lignes, 50 Hz
        defb 15,0
        defb 18,0
IFNDEF M4BG_FIXE
        defb 25,$02
ENDIF
        defb 45,0
        defb $FF

m4bg_show:
        ld   a,1
        ld   b,M4BG_MODE
        jp   m4bg_wreg

; ---------------------------------------------------------------- chargement
m4bg_load:
IFDEF M4MOB_RAM
        call m4mob_off
ENDIF
        ld   a,1
        ld   b,$20
        call m4bg_wreg
        ld   a,(M4BG_FLAGS)
        ld   c,a
        and  1
        ld   (m4bg_lock),a
        add  a,a
        add  a,a
        add  a,a
        add  a,a
        or   $06                ; interruption de ligne si HUD verrouille
        ld   b,a
        xor  a
        call m4bg_wreg
IFNDEF M4BG_FIXE
        ld   a,c
        and  2
        ld   b,a                ; masque des 8 pixels de gauche
IFDEF M4PAG_RAM
        ld   a,(m4pag_38)
        or   a
        jr   nz,m4bg_i4
ENDIF
        ld   a,25
        call m4bg_wreg
ENDIF
m4bg_i4:
        ld   a,(M4BG_EDGE)
        ld   b,a
        ld   a,7
        call m4bg_wreg

        xor  a
        ld   (m4bg_qn),a
        ld   (m4bg_qr),a
        ld   (m4bg_row),a
        ld   (m4bg_late),a
        ld   (m4bg_late+1),a
        ld   a,(M4BG_SWAP)
        ld   (m4bg_swap),a
        ld   hl,M4BG_PAL
        call m4bg_palette

        ld   a,(M4BG_Y)
        ld   (m4bg_org),a
        ld   hl,m4bg_rows
        ld   b,28
        ld   c,0
m4bg_i2:
        ld   a,c
        call m4bg_rowy
        ld   (hl),a
        inc  hl
        inc  c
        djnz m4bg_i2
IFDEF M4BG_KEPT                 ; octet non nul : les cellules de cet ecran sont deja en VRAM
        ld   a,(M4BG_KEPT)
        or   a
        call z,m4bg_cells
ELSE
        call m4bg_cells
ENDIF
IFNDEF M4VER_RAM
        call m4bg_draw
ENDIF
IFDEF M4HUD_RAM
        call m4hud_init
ENDIF
IFDEF M4ANI_RAM
        call m4ani_init
ENDIF
IFDEF M4PAG_RAM
        call m4pag_load
ENDIF
        ld   a,(M4BG_X)
        ld   b,a
        ld   a,(M4BG_Y)
        ld   c,a
        call m4bg_scroll
        jp   m4bg_vblank

; Cellule i : x = (i & 31) * 8, y = (i >> 5) * 8 en page 1, soit $8000 + (i >> 5) * 1024 + (i & 31) * 4
m4bg_cells:
        ld   a,14
        ld   b,2
        call m4bg_wreg
        ld   hl,M4BG_CELLS
        ld   c,0
m4bg_c1:
IFDEF M4TIL_RAM
        call m4til_cell         ; HL = la cellule, refaite depuis la tuile SMS
ENDIF
        ld   a,c
        and  31
        add  a,a
        add  a,a
        ld   e,a
        ld   a,c
        rrca
        rrca
        rrca
        and  $1C
        or   $40
        ld   d,a
        ld   b,8
m4bg_c2:
        ld   a,e
        out  ($99),a
        ld   a,d
        out  ($99),a
        push bc
        ld   bc,$0498
        otir
        pop  bc
        ld   a,e
        add  a,128
        ld   e,a
        jr   nc,m4bg_c3
        inc  d
m4bg_c3:
        djnz m4bg_c2
        inc  c
        ld   a,(M4BG_COUNT)     ; 0 = 256
        cp   c
        jr   nz,m4bg_c1
        ret

; Table de noms -> page 0, une copie HMMM par cellule.
m4bg_draw:
        ld   hl,m4bg_cmd
        ld   de,m4bg_cmd+1
        ld   bc,14
        ld   (hl),0
        ldir
        ld   a,1
        ld   (m4bg_cmd+3),a     ; source en page 1
        ld   a,8
        ld   (m4bg_cmd+8),a
        ld   (m4bg_cmd+10),a
        ld   a,$D0
        ld   (m4bg_cmd+14),a    ; HMMM
        ld   hl,M4BG_NAMES
        ld   c,0                ; rangee
m4bg_d1:
        ld   a,c
        call m4bg_rowy
        ld   (m4bg_cmd+6),a
        xor  a
m4bg_d4:
        ld   (m4bg_cmd+4),a
        ld   e,(hl)
        inc  hl
        ld   a,(hl)
        inc  hl
        and  $0F
        or   M4BG_TABLE/256
        ld   d,a
        push hl
        ld   a,(de)
        ld   e,a
        add  a,a
        add  a,a
        add  a,a
        ld   (m4bg_cmd),a       ; SX = (i & 31) * 8
        ld   a,e
        rrca
        rrca
        and  $38
        ld   (m4bg_cmd+2),a     ; SY = (i >> 5) * 8
        push bc
        call m4bg_copy
        pop  bc
        pop  hl
        ld   a,(m4bg_cmd+4)
        add  a,8
        jr   nz,m4bg_d4
        inc  c
        ld   a,c
        cp   28
        jr   nz,m4bg_d1
        ; attend la derniere copie

m4bg_wait:
        ld   a,15
        ld   b,2
        call m4bg_wreg
m4bg_w1:
        in   a,($99)
        rra
        jr   c,m4bg_w1
        ld   a,15
        ld   b,0
        jr   m4bg_wreg

m4bg_copy:
        call m4bg_wait
        ld   a,17
        ld   b,32
        call m4bg_wreg
        ld   hl,m4bg_cmd
        ld   bc,$0F9B
        otir
        ret

; R#A = B. Preserve tout sauf F.
m4bg_wreg:
        push af
        ld   a,b
        out  ($99),a
        pop  af
        or   $80
        out  ($99),a
        ret

; ---------------------------------------------------------------- defilement : pris en compte au VBlank suivant
; R#26 = ((B + 7) >> 3) & 31 ; R#27 = -B & 7 ; R#23 = C
m4bg_scroll:
IFDEF M4PAG_RAM
        push bc
        call m4pag_cam
        pop  bc
        ret  nz                 ; aucune page a montrer encore
m4bg_scrol2:                    ; meme chose, m4pag_cam deja fait pour cette image
ENDIF
        xor  a                  ; le VBlank ignore une demande incomplete : inutile de couper les interruptions
        ld   (m4bg_dirty),a
        ld   hl,m4bg_next
        ld   a,b
        add  a,7
        rra                     ; la retenue compte : B + 7 peut depasser 255
        rrca
        rrca
        and  31
        ld   (hl),a
        inc  hl
        xor  a
        sub  b
        and  7
        ld   (hl),a
        inc  hl
        ld   (hl),c
        ld   a,1
        ld   (m4bg_dirty),a
        ret

; Rend A = 0 et Z si l'image demandee a tout ce qu'il lui faut. HUD et tuiles animees ne la retiennent pas.
m4bg_wants:
IFDEF M4PAG_RAM
        ld   a,(m4pag_on)       ; l'anneau n'est pas a l'ecran : seules comptent les pages
        or   a
        jr   z,m4bg_wa
        xor  a
IFDEF M4MOB_RAM
        ld   hl,m4mob_busy
        or   (hl)
ENDIF
IFDEF M4FIX_RAM
        ld   hl,m4fix_busy
        or   (hl)
ENDIF
        ret
m4bg_wa:
ENDIF
        ld   a,(m4bg_qn)
IFDEF M4MOB_RAM
        ld   hl,m4mob_busy
        or   (hl)
ENDIF
IFDEF M4FIX_RAM
        ld   hl,m4fix_busy
        or   (hl)
ENDIF
        or   a
        ret

m4bg_vblank:
        ld   a,(m4bg_dirty)
        or   a
        jr   z,m4bg_v2
IFDEF M4PAG_RAM
        ld   a,(m4pag_on)
        or   a
        call nz,m4pag_pret
        jr   nz,m4bg_v1
ENDIF
IFDEF M4MOB_RAM
        ld   a,(m4mob_rdy)      ; image entiere : ce qui est venu apres ne la retient pas
        or   a
        jr   z,m4bg_v7
        call m4mob_free         ; sauf la derniere commande
        ld   a,0
        jr   z,m4bg_v0
        jr   m4bg_v1
m4bg_v7:
ENDIF
        call m4bg_wants
        jr   nz,m4bg_v1
m4bg_v0:
        ld   (m4bg_dirty),a
        ld   hl,(m4bg_next)
        ld   (m4bg_now),hl
        ld   a,(m4bg_next+2)
        ld   (m4bg_nowy),a
IFDEF M4PAG_RAM
        ld   a,(m4pag_on)
        or   a
        jr   z,m4bg_v8
        call m4pag_pret
        call m4pag_show
m4bg_v8:
ENDIF
IFDEF M4SPR_RAM
        call m4spr_flip
ENDIF
IFDEF M4MOB_RAM
        call m4mob_show
ENDIF
        jr   m4bg_v2
m4bg_v1:
        ld   hl,(m4bg_late)
        inc  hl
        ld   (m4bg_late),hl
m4bg_v2:
        ld   a,(m4bg_palq)
        or   a
        jr   z,m4bg_v3
        xor  a
        ld   (m4bg_palq),a
        ld   hl,m4bg_paln
        ld   de,m4bg_pal
        ld   bc,40
        ldir
        ld   b,a
        ld   a,16
        call m4bg_wreg
        ld   hl,m4bg_pal
        ld   bc,$209A
        otir
m4bg_v3:
IFDEF M4PAG_RAM
        xor  a
        ld   (m4pag_haut),a
ENDIF
        ld   a,(m4bg_nowy)
        ld   b,a
        ld   a,23
        call m4bg_wreg
        ld   hl,(m4bg_now)
        ld   a,(m4bg_lock)
        or   a
        jr   z,m4bg_v4
        ld   a,b                ; le HUD est aux lignes 0 a 15 de la page et suit R#23, comme sur la SMS
        cp   M4BG_IRQ+1
        jr   c,m4bg_v6
        cp   32
        jr   c,m4bg_v4          ; HUD sorti par le haut : rien a separer
m4bg_v6:
IFDEF M4PAG_RAM
        ld   a,(m4pag_on)
        ld   (m4pag_haut),a
ENDIF
        ld   b,M4BG_IRQ
        ld   a,19
        call m4bg_wreg
        ld   a,(m4bg_swap)      ; couleurs du HUD
        ld   b,a
        ld   hl,m4bg_pal
        add  a,a
        add  a,l
        ld   l,a
        jr   nc,m4bg_v5
        inc  h
m4bg_v5:
        ld   a,16
        call m4bg_wreg
        ld   bc,M4BG_NSWAP*2*256+$9A
        otir
        ld   hl,0
m4bg_v4:
IFDEF M4PAG_RAM
        ld   a,(m4pag_38)
        or   a
        jr   z,m4bg_v9
        ld   a,(m4pag_on)
        or   a
        ret  z
        ld   a,(m4pag_haut)
        jp   m4pag_vb
m4bg_v9:
ENDIF
IFDEF M4BG_FIXE
        ret
ELSE
        ld   b,l
        ld   a,26
        call m4bg_wreg
        ld   b,h
        ld   a,27
        jp   m4bg_wreg
ENDIF

; ---------------------------------------------------------------- palette
m4bg_palette:
        xor  a                  ; le VBlank ignore une demande incomplete
        ld   (m4bg_palq),a
        ld   de,m4bg_paln
        ld   bc,32
        ldir
        ld   a,(m4bg_lock)
        or   a
        jr   z,m4bg_p1
        ld   a,(m4bg_swap)
        add  a,a
        ld   c,a
        push hl
        ld   hl,m4bg_paln       ; couleurs du terrain, pour la coupure
        add  hl,bc
        ld   de,m4bg_paln+32
        push bc
        ld   c,M4BG_NSWAP*2
        ldir
        pop  bc
        ld   hl,m4bg_paln
        add  hl,bc
        ex   de,hl
        pop  hl
        add  hl,bc              ; couleurs du HUD, pour le haut de l'ecran
        ld   c,M4BG_NSWAP*2
        ldir
m4bg_p1:
        ld   a,1
        ld   (m4bg_palq),a
        ret

; ---------------------------------------------------------------- colonnes entrantes
; Les noms sont traduits tout de suite : m4bg_work n'a plus besoin de la banque de l'ecran.
m4bg_column:
IFDEF M4FIX_RAM
        call m4fix_col
ENDIF
IFDEF M4ANI_RAM
        call m4ani_open
ENDIF
        ld   c,a
m4bg_k1:
IFDEF M4PAG_RAM
        ld   a,(m4pag_on)       ; pages : la file ne tient qu'une colonne
        ld   b,a
        ld   a,(m4bg_qn)
        add  a,b
        cp   2
        ld   a,(m4bg_qn)
ELSE
        ld   a,(m4bg_qn)        ; file pleine : dessiner jusqu'a liberer une case
        cp   2
ENDIF
        jr   c,m4bg_k2
        push bc
        push hl
        call m4bg_work
        pop  hl
        pop  bc
        jr   m4bg_k1
m4bg_k2:
        ld   b,a                ; case = (en cours + en attente) & 1
        ld   a,(m4bg_qr)
        add  a,b
        call m4bg_slot
        ex   de,hl              ; DE = case, HL = noms
        ld   a,c
        ld   (de),a
        inc  de
        ld   b,M4BG_COLN
m4bg_k3:
        ld   c,(hl)
        inc  hl
        ld   a,(hl)
        inc  hl
        push hl
        and  $0F
        or   M4BG_TABLE/256
        ld   h,a
        ld   l,c
        ld   a,(hl)
IFDEF M4ANI_RAM
        ld   hl,m4ani_first
        cp   (hl)
        call nc,m4ani_add
ENDIF
        pop  hl
        ld   (de),a
        inc  de
        djnz m4bg_k3
IFDEF M4PAG_RAM
        ld   a,(m4pag_on)
        or   a
        call nz,m4pag_col
ENDIF
        ld   hl,m4bg_qn
        inc  (hl)
        ret

m4bg_redraw:
        ld   hl,-2*M4BG_COLN    ; une colonne de noms, dans la pile
        add  hl,sp
        ld   sp,hl
        xor  a
m4bg_r1:
        push af
        add  a,a
        ld   l,a
        ld   h,0
        ld   de,M4BG_NAMES+M4BG_COL0*64
        add  hl,de
        ex   de,hl
        ld   hl,2
        add  hl,sp
        push hl
        ld   b,M4BG_COLN
m4bg_r2:
        ld   a,(de)
        ld   (hl),a
        inc  hl
        inc  de
        ld   a,(de)
        ld   (hl),a
        inc  hl
        ld   a,e
        add  a,63
        ld   e,a
        jr   nc,m4bg_r3
        inc  d
m4bg_r3:
        djnz m4bg_r2
        pop  hl
        pop  af
        push af
        call m4bg_column
        pop  af
        inc  a
        cp   32
        jr   nz,m4bg_r1
        ld   hl,2*M4BG_COLN
        add  hl,sp
        ld   sp,hl
IFDEF M4PAG_RAM
        ld   a,(m4pag_on)
        or   a
        jp   z,m4bg_flushb
        call m4pag_jette
m4bg_r4:
        call m4bg_work          ; les pages suivront l'image demandee ensuite
        ld   a,(m4bg_qn)
        or   a
        jr   nz,m4bg_r4
        ret
ELSE
        jp   m4bg_flushb
ENDIF

; A impair ou pair -> HL = case. L'ancien HL passe dans DE.
m4bg_slot:
        ex   de,hl
        ld   hl,m4bg_slots
        rra
        ret  nc
        ld   hl,m4bg_slots+M4BG_SLOT
        ret

; Sections interdites aux interruptions : 120 T au plus, pour ne pas gener la coupure du HUD.
; La copie suivante est calculee pendant que le VDP execute la precedente.
; Entre deux petits travaux : une cellule de colonne, ou une copie d'animation, si le VDP est libre deja, sinon rien. Preserve IX, IY et l'autre jeu.
m4bg_pump:
IFDEF M4PAG_RAM
        ld   a,(m4pag_on)       ; pages : c'est l'interruption qui lance les copies, rien a faire entre deux sprites
        dec  a
        ret  z
        call m4bg_pumpb
m4bg_ul:
        ld   hl,m4pag_lock      ; garde AF
        ld   (hl),0
        ret
m4bg_pumpb:
ENDIF
IFDEF M4MOB_RAM
        ld   a,(m4mob_rdy)      ; image prete : ne rien lancer avant le VBlank
        or   a
        jr   z,m4bg_g1
        xor  a
        ret
m4bg_g1:
ENDIF
        ld   a,(m4bg_qn)
IFDEF M4MOB_RAM
        ld   hl,m4mob_busy
        or   (hl)
ELSE
        or   a
ENDIF
IFDEF M4PAG_RAM
        jr   nz,m4bg_o9
        ld   a,(m4pag_on)
        or   a
        jr   nz,m4bg_o9
        jp   m4bg_pu1
m4bg_o9:
ELSE
IFDEF M4ANI_RAM
        jp   z,m4bg_pu1
ELSE
        ret  z
ENDIF
ENDIF
IFDEF M4FIX_RAM
        ld   a,(m4fix_seq)
        or   a
        ret  nz
ENDIF
        ld   e,1
        ld   c,$8F
        jr   m4bg_o0

m4bg_work:
IFDEF M4PAG_RAM
        ld   a,(m4pag_on)
        or   a
        jr   z,m4bg_wb
        ld   a,(m4bg_qn)        ; rien d'urgent et de l'avance dans la file : tout de suite fini
IFDEF M4FIX_RAM
        ld   hl,m4fix_busy
        or   (hl)
ENDIF
IFDEF M4HUD_RAM
        ld   hl,m4hud_busy
        or   (hl)
ENDIF
        jr   nz,m4bg_wb
IFDEF M4FIX_RAM
        ld   a,(m4fix_seq)
        or   a
        jr   nz,m4bg_wb
ENDIF
        ld   hl,(m4pag_qw)
        ld   a,l
        sub  h
        jr   z,m4bg_wb          ; vide : l'interruption dort peut-etre, lancer la suite d'ici
        cp   3*8
        jp   c,m4pag_next       ; sinon completer la file suffit, sans toucher au VDP
        or   a                  ; NZ : a rappeler
        ret
m4bg_wb:
        call m4bg_workb
        jr   m4bg_ul
m4bg_workb:
ENDIF
IFDEF M4MOB_RAM
        ld   a,(m4mob_rdy)      ; image prete : ne rien lancer avant le VBlank
        or   a
        jr   z,m4bg_g2
        xor  a
        ret
m4bg_g2:
ENDIF
        ld   a,(m4bg_qn)
IFDEF M4MOB_RAM
        ld   hl,m4mob_busy
        or   (hl)
ENDIF
IFDEF M4FIX_RAM
        ld   hl,m4fix_busy
        or   (hl)
ENDIF
IFDEF M4HUD_RAM
        ld   hl,m4hud_busy
        or   (hl)
ENDIF
IFDEF M4PAG_RAM
        ld   hl,m4pag_on
        or   (hl)
ENDIF
        or   a
        ret  z
        ld   e,3
        ld   c,$8F
m4bg_o0:
IFDEF M4PAG_RAM
        call m4pag_ask
        jr   z,m4bg_o1
ELSE
        ld   a,2                ; S#2 : copie en cours ?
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
        ei
        bit  0,b
        jr   z,m4bg_o1
ENDIF
        dec  e
        jr   nz,m4bg_o0
IFDEF M4PAG_RAM
        ld   a,(m4pag_on)       ; VDP pris : preparer la suite des pages
        or   a
        jr   z,m4bg_oa
IFDEF M4FIX_RAM
        ld   a,(m4fix_busy)
        or   a
ENDIF
        call z,m4pag_next
        or   1
        ret
m4bg_oa:
ENDIF
        inc  e                  ; NZ : a rappeler
        ret
m4bg_o1:
IFDEF M4FIX_RAM
        ld   a,(m4fix_seq)      ; finir la tranche commencee, puis les colonnes, puis les autres tranches
        or   a
        jp   nz,m4fix_step
ENDIF
        ld   a,(m4bg_qn)
        or   a
        jr   z,m4bg_rest
IFDEF M4PAG_RAM
        ld   a,(m4pag_on)       ; la colonne est deja dans la file de l'interruption ; le reste attend qu'elle soit dessinee
        or   a
        jp   nz,m4pag_step
ENDIF
        ld   a,(m4bg_row)
        or   a
        call z,m4bg_open
        cp   M4BG_COLN+1
        jr   z,m4bg_o3
; Lance la cellule preparee, VDP libre ; A = m4bg_row. Prepare la suivante. Rend NZ.
m4bg_cell:
        inc  a
        ld   (m4bg_row),a
        ld   hl,m4bg_pre
        ld   c,$99
        di
        outi
        ld   a,$A0              ; R#32 : SX
        out  ($99),a
        outi
        ld   a,$A2              ; R#34 : SY
        out  ($99),a
        outi
        ld   a,$A6              ; R#38 : DY
        out  ($99),a
        ei
        nop
        di
        outi
        ld   a,$AA              ; R#42 : NY, use par la copie precedente
        out  ($99),a
        outi
        ld   a,$AE              ; R#46 : HMMM
        out  ($99),a
        ei
        ld   a,(m4bg_row)
        cp   M4BG_COLN+1
        call nz,m4bg_prep
        or   1                  ; NZ
        ret
m4bg_o3:                        ; colonne finie, derniere copie comprise
        xor  a
        ld   (m4bg_row),a
        ld   a,(m4bg_qr)
        xor  1
        ld   (m4bg_qr),a
        ld   hl,m4bg_qn
        dec  (hl)
        ret  nz
; File de colonnes vide : objets fixes, puis HUD, puis tuiles animees. Rend Z quand il ne reste rien.
m4bg_rest:
IFDEF M4MOB_RAM
        ld   a,(m4mob_busy)
        or   a
        jp   nz,m4mob_step
ENDIF
IFDEF M4FIX_RAM
        ld   a,(m4fix_busy)
        or   a
        jp   nz,m4fix_scan
ENDIF
IFDEF M4HUD_RAM
        ld   a,(m4hud_busy)
        or   a
        jp   nz,m4hud_step
ENDIF
IFDEF M4PAG_RAM
        ld   a,(m4pag_on)
        or   a
        jp   nz,m4pag_step
ENDIF
        xor  a
        ret

IFDEF M4ANI_RAM
; Pour l'attente seule : m4bg_work puis, s'il ne reste rien, une case animee.
m4bg_idle:
IFDEF M4PAG_RAM
        call m4bg_idleb
        jp   m4bg_ul
m4bg_idleb:
ENDIF
        call m4bg_work
        ret  nz
IFDEF M4MOB_RAM
        call m4mob_conv
        ld   a,(m4mob_rdy)
        or   a
        ret  nz
ENDIF
        jr   m4bg_pu2
m4bg_pu1:                       ; de m4bg_pump, colonnes a jour : seulement si l'animation est en retard
        ld   a,(m4ani_late)
        cp   M4ANI_LATE
        ret  c
IFDEF M4FIX_RAM
        ld   a,(m4fix_seq)
        ld   hl,m4fix_busy
        or   (hl)
        ret  nz
ENDIF
m4bg_pu2:
IFDEF M4PAG_RAM
        ld   a,(m4bg_qn)        ; pages : la colonne d'abord
        or   a
        ret  nz
ENDIF
        ld   a,(m4ani_busy)
        or   a
        ret  z
IFDEF M4PAG_RAM
        ld   a,(m4pag_haut)
        or   a
        ret  nz
        ld   c,$8F
        call m4pag_ask
        ret  nz
ELSE
        ld   a,2                ; S#2 : copie en cours ?
        ld   c,$8F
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
        ei
        bit  0,b
        ret  nz
ENDIF
        jp   m4ani_step
ENDIF

; Lance la commande dont les 15 registres sont en HL. Rend NZ.
m4bg_send:
        ld   d,32               ; par 3 registres : l'interruption de ligne se sert aussi de R#17
        ld   b,5
m4bg_s1:
        ld   a,d
        ld   c,$9B
        di
        out  ($99),a
        ld   a,$91
        out  ($99),a
        outi
        outi
        outi
        ei
        inc  b                  ; OUTI compte dans B
        inc  b
        inc  b
        inc  d
        inc  d
        inc  d
        djnz m4bg_s1
        or   1
        ret

; Debut de colonne : registres communs a ses cellules, puis premiere copie. Rend A = 1.
m4bg_open:
        ld   a,(m4bg_qr)
        call m4bg_slot
        ld   a,(hl)
        inc  hl
        ld   (m4bg_celp),hl
        add  a,a
        add  a,a
        add  a,a
        ld   d,$A4              ; R#36 : DX
        call m4bg_dreg
        ld   hl,m4bg_oreg
m4bg_n1:
        ld   d,(hl)
        inc  hl
        ld   a,(hl)
        inc  hl
        call m4bg_dreg
        ld   a,d
        cp   $AD
        jr   nz,m4bg_n1
        ld   hl,$D008
        ld   (m4bg_pre+3),hl
        ld   hl,m4bg_rows+M4BG_COL0
        ld   (m4bg_rowp),hl
        call m4bg_prep
        ld   a,1
        ret
m4bg_oreg:
        defb $A1,0, $A3,1, $A5,0, $A7,0, $A8,8, $A9,0, $AB,0, $AD,0

; Prepare la copie de la cellule suivante de la colonne en cours.
m4bg_prep:
        ld   hl,(m4bg_rowp)
        ld   c,(hl)
        inc  hl
        ld   (m4bg_rowp),hl
        ld   hl,(m4bg_celp)
        ld   b,(hl)
        inc  hl
        ld   (m4bg_celp),hl
        ld   hl,m4bg_pre
        ld   a,b
        add  a,a
        add  a,a
        add  a,a
        ld   (hl),a             ; SX
        inc  hl
        ld   a,b
        rrca
        rrca
        and  $38
        ld   (hl),a             ; SY
        inc  hl
        ld   (hl),c             ; DY
        ret

; Finit les colonnes en attente et les objets fixes.
m4bg_flush:
IFDEF M4PAG_RAM
        ld   a,(m4pag_on)       ; de meme : aucune image n'attend une colonne
        or   a
        jr   nz,m4bg_f3
ENDIF
m4bg_flushb:                    ; tout le decor, meme cache
        ld   a,(m4bg_row)
        or   a
        jr   z,m4bg_f3
        cp   M4BG_COLN+1
        jr   z,m4bg_f3
IFDEF M4FIX_RAM
        ld   a,(m4fix_seq)
        or   a
        jr   nz,m4bg_f3
ENDIF
        ld   c,$8F
m4bg_f1:
IFDEF M4PAG_RAM
        call m4pag_ask
        jr   nz,m4bg_f1
ELSE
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
        ei
        bit  0,b
        jr   nz,m4bg_f1
ENDIF
        ld   a,(m4bg_row)
        call m4bg_cell
IFDEF M4PAG_RAM
        xor  a
        ld   (m4pag_lock),a
ENDIF
        jr   m4bg_flushb
m4bg_f3:
        call m4bg_wants
        ld   hl,m4bg_qn
IFDEF M4PAG_RAM
        jr   nz,m4bg_f4
        ld   a,(m4pag_on)       ; aucune image n'attend une colonne
        or   a
        ld   a,0
        ret  nz
m4bg_f4:
ENDIF
        or   (hl)
        ret  z
        call m4bg_work
        jr   m4bg_flushb

; Registre D - 128 = A
m4bg_dreg:
        di
        out  ($99),a
        ld   e,a
        ld   a,d
        out  ($99),a
        ei
        ld   a,e
        ret

; Rangee A -> ligne A dans l'anneau. L'anneau SMS fait 224 lignes, celui du V9958 256 : chaque rangee est posee a sa
; distance de la premiere ligne visible au chargement, de -16 a +207. Detruit D et E.
m4bg_rowy:
        add  a,a
        add  a,a
        add  a,a
        ld   e,a
        ld   a,(m4bg_org)
        ld   d,a
        ld   a,e
        sub  d
        jr   nc,m4bg_y1
        add  a,224
m4bg_y1:
        cp   208
        jr   c,m4bg_y2
        add  a,32               ; - 224
m4bg_y2:
        add  a,d
        ret

; ---------------------------------------------------------------- fin du HUD
; La scrutation du HBlank a 33 T de gigue, trop pour deux ecritures dans les 57 T disponibles. Une seconde lecture,
; une ligne plus tard, la ramene a 17 T ; la suite est a duree fixe. Durees en T MSX (attente M1 comprise).
m4bg_line:
        ld   a,(m4bg_lock)
        or   a
        ret  z
IFDEF M4PAG_RAM
        ld   a,(m4pag_38)
        or   a
        jp   nz,m4pag_line
ENDIF
        ld   a,1                ; S#1
        out  ($99),a
        ld   a,$8F
        out  ($99),a
        in   a,($99)
        rra
        jr   nc,m4bg_l9         ; ce n'est pas la ligne R#19
        ld   a,2                ; S#2
        out  ($99),a
        ld   a,$8F
        out  ($99),a
        ld   a,(m4bg_swap)      ; premiere entree a changer
        out  ($99),a
        ld   a,$90
        out  ($99),a
        ld   a,26               ; registres a partir de R#26
        out  ($99),a
        ld   a,$91
        out  ($99),a
IFDEF M4PAG_RAM
        ld   b,6
ELSE
        ld   b,8                ; 115 T : laisse environ 160 T de retard possible (sections DI, BIOS plus lent)
ENDIF
m4bg_la:
        djnz m4bg_la
m4bg_l0:
        in   a,($99)
        and  $20
        jr   nz,m4bg_l0
m4bg_l1:
        in   a,($99)            ; fin de la ligne 13, a 33 T pres
        and  $20
        jr   z,m4bg_l1
        ld   b,11               ; 184 T
m4bg_l2:
        djnz m4bg_l2
        ld   hl,m4bg_palt
        ld   bc,$009A
        nop
        in   a,($99)            ; fin de la ligne 14, -17 a +16 T
        and  $20
        jr   nz,m4bg_l3
        ld   hl,m4bg_palt       ; 22 T : rattrape les cas en avance
        ld   hl,m4bg_palt
m4bg_l3:
        outi                    ; couleurs du terrain, pendant la ligne 15
        outi
        outi
        outi
        outi
        outi
        outi
        outi
        ld   hl,m4bg_now
        inc  c                  ; $9B
        ld   a,(hl)             ; 32 T
        ld   a,(hl)
        ld   a,(hl)
        ld   a,(hl)
        outi                    ; fin de la ligne 15
        outi
m4bg_l9:
        xor  a
        out  ($99),a
        ld   a,$8F
        out  ($99),a
        ret
