; Rejoue un stage SMS : a chaque image, la camera, au plus une colonne, et les objets (option -DOBJETS), les immobiles dans
; le decor (option -DFIXES en plus), le HUD mis a jour (option -DHUD),
; les tuiles animees (option -DANIM).
; Cartouche ASCII16 : ce code, l'ecran de depart, le parcours (convert.py --parcours), les poses, les objets fixes. Espace : recommencer.
; -DCHARGE=n : occupe le Z80 environ n ms par pas avant l'affichage, a la place de la logique du jeu.

defc GTTRIG  = $00D8
defc H_KEYI  = $FD9A
defc H_TIMI  = $FD9F

defc M4BG_RAM = $C000
IFDEF OBJETS
defc M4SPR_RAM = $C200
defc M4BG_MODE = $62
ENDIF
IFDEF FIXES
defc M4FIX_RAM = $C900
ENDIF
IFDEF HUD
defc M4HUD_RAM = $CA00
ENDIF
IFDEF ANIM
defc M4ANI_RAM = $CC00
ENDIF
defc DUS      = $C100           ; pas de jeu dus
defc LECTURE  = $C102           ; position dans le parcours
defc PAS      = $C104           ; 16 bits : pas de jeu termines
defc VU       = $C106           ; 16 bits : pas de jeu affiche
defc TAMPON   = $C108           ; drapeaux, X, palette, colonne, noms
defc BANQUE   = $C140           ; banque du parcours
defc PRET     = $C142           ; pas de l'image prete
defc SAUTS    = $C144           ; images sautees de suite pour rattraper le jeu
defc CASES    = $CB00           ; nombre de cases du HUD, puis position et nom
defc PHASES   = $CBE0           ; nombre de groupes animes, puis groupe et phase
defc LISTE    = $C800           ; nombre d'objets, puis pose, x, y

        org $4000
        defb "AB"
        defw debut
        defs 12
nombre: defb 0                  ; ecrits par pack.py : nombre de fichiers, premiere banque de chacun
premier: defs 8

debut:
        di
        ld   sp,$F000
        xor  a
        ld   ($6000),a
        call page2
        call m4bg_init

charge:
        di
        ld   a,$C9
        ld   (H_KEYI),a
        ld   (H_TIMI),a
        ld   a,(premier+1)
        ld   (BANQUE),a
        ld   ($7000),a
        ld   hl,($8002)
        ld   (LECTURE),hl
        ld   a,1
        ld   ($7000),a
        call m4bg_load
IFDEF OBJETS
        ld   a,(premier+2)
        call m4spr_init
        di
ENDIF
IFDEF FIXES
        ld   a,(premier+3)
        call m4fix_init
ENDIF
        xor  a
        ld   (DUS),a
        ld   h,a
        ld   l,a
        ld   (PAS),hl
        ld   (VU),hl
        ld   hl,m4bg_line
        ld   (H_KEYI+1),hl
        ld   hl,vblank
        ld   (H_TIMI+1),hl
        ld   a,$C3
        ld   (H_KEYI),a
        ld   (H_TIMI),a
        call m4bg_show
        ei

; ---------------------------------------------------------------- attente d'image : le temps libre dessine les colonnes
attente:
IFDEF ANIM
        call m4bg_idle
ELSE
        call m4bg_work
ENDIF
        ld   hl,DUS
        ld   a,(hl)
        or   a
        jr   z,attente
        dec  (hl)
IFDEF CHARGE
        ld   c,CHARGE*4
ch_1:   ld   b,63               ; 0,25 ms
ch_2:   djnz ch_2
        dec  c
        jr   nz,ch_1
ENDIF
; ---------------------------------------------------------------- un pas : lire, dessiner, deplacer
pas:
        ld   a,(BANQUE)
        ld   ($7000),a
        ld   hl,(LECTURE)
        ld   de,TAMPON
        ldi
        ldi
        ld   a,(TAMPON)
        add  a,a
        jp   c,fin
        jp   p,p_0
        ld   hl,BANQUE          ; suite dans la banque suivante
        inc  (hl)
        ld   hl,$8000
        ld   (LECTURE),hl
        jr   pas
p_0:    and  4                  ; bit 1 du drapeau : palette
        jr   z,p_1
        push hl                 ; les palettes sont dans la premiere banque du parcours
        ld   a,(premier+1)
        ld   c,(hl)
        ld   ($7000),a
        ld   a,c
        pop  hl
        inc  hl
        push hl
        ld   h,0
        ld   l,a
        add  hl,hl
        add  hl,hl
        add  hl,hl
        add  hl,hl
        add  hl,hl
        add  hl,hl
        ld   de,$8040
        add  hl,de
        call m4bg_palette
        pop  hl
        ld   a,(BANQUE)
        ld   ($7000),a
p_1:    ld   a,(TAMPON)
        rra
        jr   nc,p_2
        ld   de,TAMPON+2
        ld   bc,1+M4BG_COLN*2
        ldir
p_2:    ld   c,(hl)             ; objets
        ld   a,c
        add  a,a
        add  a,a
        add  a,c
        inc  a
        ld   c,a
        ld   b,0
        ld   de,LISTE
        ldir
        ld   a,(TAMPON)
        and  4
        jr   z,p_6
        ld   a,(hl)             ; HUD
        ld   c,a
        add  a,a
        add  a,c
        inc  a
        ld   c,a
        ld   de,CASES
        ldir
p_6:    ld   a,(TAMPON)
        and  8
        jr   z,p_9
        ld   a,(hl)             ; tuiles animees
        add  a,a
        inc  a
        ld   c,a
        ld   de,PHASES
        ldir
p_9:    ld   (LECTURE),hl
        ld   a,1
        ld   ($7000),a
IFDEF HUD
        ld   a,(TAMPON)
        and  4
        jr   z,p_8
        ld   hl,CASES
        ld   b,(hl)
        inc  hl
p_7:    push bc
        ld   a,(hl)
        inc  hl
        push hl
        ld   b,1
        call m4hud_put
        pop  hl
        inc  hl
        inc  hl
        pop  bc
        djnz p_7
p_8:
ENDIF
IFDEF ANIM
        ld   a,(TAMPON)
        and  8
        jr   z,p_11
        ld   hl,PHASES
        ld   b,(hl)
        inc  hl
p_10:   push bc
        ld   a,(hl)
        inc  hl
        ld   b,(hl)
        inc  hl
        push hl
        call m4ani_set
        pop  hl
        pop  bc
        djnz p_10
p_11:
ENDIF
        ld   a,(TAMPON)
        rra
        jr   nc,p_3
        ld   a,(TAMPON+2)
        ld   hl,TAMPON+3
colonne:
        call m4bg_column
p_3:
IFDEF OBJETS
        ld   a,(m4bg_dirty)     ; une image prete attend encore : ne pas la remplacer, sauter celle-ci
        or   a
        jr   nz,p_4
        ld   a,(DUS)            ; le jeu est en retard : sauter l'image, 3 de suite au plus
        or   a
        jr   z,p_12
        ld   hl,SAUTS
        inc  (hl)
        ld   a,(hl)
        cp   4
        jr   c,p_4
p_12:   xor  a
        ld   (SAUTS),a
        call m4bg_work          ; la colonne avance pendant la construction des sprites
        call objets
ENDIF
        ld   a,1                ; M4BG_Y est dans la banque de l'ecran
        ld   ($7000),a
        ld   a,(TAMPON+1)
        ld   b,a
        ld   a,(M4BG_Y)
        ld   c,a
        ld   hl,(PAS)
        inc  hl
        ld   (PRET),hl
        call m4bg_scroll
        jr   p_5
p_4:    call m4bg_work          ; l'image prete attend ses colonnes : les finir d'abord, sans plus
        call m4bg_wants
        jr   nz,p_4
p_5:    ld   hl,(PAS)
        inc  hl
        ld   (PAS),hl
        jp   attente

fin:    xor  a
        call GTTRIG
        or   a
        jr   z,fin
        jp   charge

IFDEF OBJETS
; Le premier objet (le heros) toujours d'abord ; les autres dans un ordre, puis dans l'autre.
objets: ld   a,(M4BG_Y)
        ld   c,a
IFDEF FIXES
        ld   a,(TAMPON+1)
        ld   b,a
        push bc
        call m4fix_begin
        pop  bc
ENDIF
        call m4spr_begin
        call o_0
IFDEF FIXES
        call m4fix_end
ENDIF
        ret
o_0:    ld   a,(LISTE)
        or   a
        jp   z,m4spr_end
        ld   hl,LISTE+1
        ld   b,a
        call poser
        dec  b
        jp   z,m4spr_end
        ld   de,5
        ld   a,(m4spr_lost)     ; des objets omis : changer de sens
        rra
        jr   nc,o_2             ; HL est deja sur le deuxieme
        ld   a,b
        dec  a
        jr   z,o_2
o_1:    add  hl,de
        dec  a
        jr   nz,o_1
        ld   de,-10             ; du dernier au deuxieme
        jr   o_3
o_2:    ld   de,0
o_3:    call poser
        add  hl,de
        djnz o_3
        jp   m4spr_end

; Pose l'objet en HL, avance de 5. Preserve B et DE.
poser:  push bc
        push de
        ld   a,(hl)
        inc  hl
        ld   c,(hl)
        inc  hl
        ld   b,(hl)
        inc  hl
        ld   e,(hl)
        inc  hl
        ld   d,(hl)
        inc  hl
        push hl
        ld   h,b
        ld   l,c
IFDEF FIXES
        push af
        push de
        push hl
        call m4fix_put
        pop  hl
        pop  de
        jr   nc,po_1
        pop  af
        call m4spr_put
        push af
po_1:   pop  af
ELSE
        call m4spr_put
ENDIF
        call m4bg_work
        pop  hl
        pop  de
        pop  bc
        ret

m4_bank:
        ld   ($7000),a
        ret
ENDIF

vblank: push af
        ld   hl,DUS
        inc  (hl)
        ld   a,(m4bg_dirty)
        push af
        call m4bg_vblank
        pop  af
        ld   hl,m4bg_dirty
        sub  (hl)               ; 1 si une nouvelle image vient d'etre montree
        jr   z,vb_fin
        ld   hl,(PRET)
        ld   (VU),hl
vb_fin: pop  af
        ret

        include "page2.inc"
        include "mode4_bg.inc"
IFDEF OBJETS
        include "mode4_spr.inc"
ENDIF
IFDEF FIXES
        include "mode4_fix.inc"
ENDIF
IFDEF HUD
        include "mode4_hud.inc"
ENDIF
IFDEF ANIM
        include "mode4_anim.inc"
ENDIF
