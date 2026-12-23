; Decor SMS mode 4 sur V9958, en SCREEN 5. ASM Z80 (z88dk-z80asm), sans appel BIOS, sans rien de propre a un jeu.
;
; Avant inclusion, definir M4BG_RAM : M4BG_SIZE (40) octets de RAM exclusifs.
; Donnees : une banque de 16 Ko par ecran, vue en $8000, produite par tools/mode4/convert.py.
; Mode d'emploi : docs/FRAMEWORK_MODE4_BG.md.
;
;   m4bg_init            registres du VDP, ecran eteint
;   m4bg_load            charge la banque deja placee en $8000 : palette, cellules, decor, defilement
;   m4bg_scroll  B, C    B = decalage du decor vers la droite (registre 8 SMS change de signe), C = registre 9 SMS
;                        horizontal : libre ; vertical : -16 a +16 autour de la valeur chargee
;   m4bg_show            allume l'ecran et l'interruption de VBlank
;   m4bg_vblank          a appeler a chaque VBlank
;   m4bg_line            a appeler en tete de chaque interruption (H.KEYI), pour le HUD verrouille
;
; Toutes s'appellent interruptions coupees et detruisent AF, BC, DE et HL.
; R#15 vaut 0 a l'entree et a la sortie, comme le veut le BIOS.
;
; VRAM : page 0 = decor, anneau de 256 x 256 ; page 1 = cellules de 8 x 8.
; HUD verrouille (bit 6 du registre 0 SMS) : 16 lignes fixes. R#19 = M4BG_IRQ, 4 couleurs changees pendant la ligne 15,
; puis R#26 et R#27 a la fin de la ligne 15.

defc M4BG_SIZE  = 40
IFNDEF M4BG_IRQ
defc M4BG_IRQ   = 10            ; ligne d'interruption : m4bg_l0 doit etre atteint pendant la ligne 13
ENDIF
defc M4BG_NSWAP = 4             ; couleurs propres au HUD : entrees 1 a 4

defc m4bg_cmd   = M4BG_RAM      ; 15 octets pour R#32..R#46
defc m4bg_palt  = M4BG_RAM+15   ; couleurs du terrain
defc m4bg_palh  = M4BG_RAM+23   ; couleurs du HUD
defc m4bg_next  = M4BG_RAM+31   ; R#26, R#27, R#23 demandes
defc m4bg_now   = M4BG_RAM+34   ; R#26, R#27 de l'image en cours
defc m4bg_lock  = M4BG_RAM+36   ; 1 = HUD verrouille

defc M4BG_TABLE = $8000         ; nom SMS sur 12 bits -> numero de cellule
defc M4BG_NAMES = $9000
defc M4BG_PAL   = $9700
defc M4BG_PALH  = $9720
defc M4BG_COUNT = $9740
defc M4BG_X     = $9741
defc M4BG_Y     = $9742
defc M4BG_EDGE  = $9743
defc M4BG_FLAGS = $9744         ; bit 0 = HUD verrouille, bit 1 = 8 pixels de gauche masques
defc M4BG_CELLS = $9800

; ---------------------------------------------------------------- mise en route
m4bg_init:
        ld   hl,m4bg_regs
m4bg_i1:
        ld   a,(hl)
        inc  hl
        cp   $FF
        ret  z
        ld   b,(hl)
        inc  hl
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
        defb 25,$02
        defb 45,0
        defb $FF

m4bg_show:
        ld   a,1
        ld   b,$60
        jp   m4bg_wreg

; ---------------------------------------------------------------- chargement
m4bg_load:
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
        ld   a,c
        and  2
        ld   b,a                ; masque des 8 pixels de gauche
        ld   a,25
        call m4bg_wreg
        ld   a,(M4BG_EDGE)
        ld   b,a
        ld   a,7
        call m4bg_wreg

        ld   hl,M4BG_PAL+2
        ld   de,m4bg_palt
        ld   bc,M4BG_NSWAP*2
        ldir
        ld   hl,M4BG_PALH+2
        ld   de,m4bg_palh
        ld   bc,M4BG_NSWAP*2
        ldir
        ld   a,16
        ld   b,0
        call m4bg_wreg
        ld   hl,M4BG_PAL
        ld   bc,$209A
        otir

        call m4bg_cells
        call m4bg_draw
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
; L'anneau SMS fait 224 lignes, celui du V9958 256 : chaque rangee est posee a sa distance de la premiere ligne
; visible, de -16 a +207.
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
        ld   a,(M4BG_Y)
        ld   b,a
        ld   a,c
        add  a,a
        add  a,a
        add  a,a
        sub  b
        jr   nc,m4bg_d2
        add  a,224
m4bg_d2:
        cp   208
        jr   c,m4bg_d3
        add  a,32               ; - 224
m4bg_d3:
        add  a,b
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
        ret

m4bg_vblank:
        ld   hl,(m4bg_next)
        ld   (m4bg_now),hl
        ld   a,(m4bg_next+2)
        ld   b,a
        ld   a,23
        call m4bg_wreg
        ld   a,(m4bg_lock)
        or   a
        jr   z,m4bg_v1
        ld   a,b                ; la ligne d'interruption est comparee apres R#23
        add  a,M4BG_IRQ
        ld   b,a
        ld   a,19
        call m4bg_wreg
        ld   a,16               ; couleurs du HUD
        ld   b,1
        call m4bg_wreg
        ld   hl,m4bg_palh
        ld   bc,M4BG_NSWAP*2*256+$9A
        otir
        ld   hl,0
m4bg_v1:
        ld   b,l
        ld   a,26
        call m4bg_wreg
        ld   b,h
        ld   a,27
        jp   m4bg_wreg

; ---------------------------------------------------------------- fin du HUD
; La scrutation du HBlank a 33 T de gigue, trop pour deux ecritures dans les 57 T disponibles. Une seconde lecture,
; une ligne plus tard, la ramene a 17 T ; la suite est a duree fixe. Durees en T MSX (attente M1 comprise).
m4bg_line:
        ld   a,(m4bg_lock)
        or   a
        ret  z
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
        ld   a,1                ; palette a partir de l'entree 1
        out  ($99),a
        ld   a,$90
        out  ($99),a
        ld   a,26               ; registres a partir de R#26
        out  ($99),a
        ld   a,$91
        out  ($99),a
        ld   b,12               ; 171 T : vise le milieu de la ligne 13, soit une marge d'environ 100 T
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
