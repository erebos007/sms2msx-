; Mise a jour du HUD verrouille : score, temps, barres de vie. ASM Z80 (z88dk-z80asm), sans rien de propre a un jeu.
; S'utilise avec mode4_bg.inc.
;
; Avant inclusion des fichiers mode4, definir M4HUD_RAM : M4HUD_SIZE (130) octets de RAM exclusifs, adresse multiple
; de 256. m4bg_load prepare tout.
;
;   m4hud_put    A,B,HL  B cases a partir de la position A (rangee x 32 + colonne, 0 a 63) ; HL = leurs noms SMS
;                        (16 bits). Banque de l'ecran en $8000, interruptions permises. Detruit AF, BC, DE et HL
;
; Seules les cases qui changent vraiment sont redessinees, dans m4bg_work, apres les colonnes et les objets fixes.
; Elles n'attendent ni ne retardent le defilement. Une case remplacee deux fois n'est dessinee qu'avec la derniere valeur.
; Un nom doit avoir ete vu par convert.py, dans l'ecran ou dans le parcours : sinon la cellule 0 s'affiche.

defc M4HUD_SIZE = 130
defc m4hud_new  = M4HUD_RAM             ; cellules demandees
defc m4hud_old  = M4HUD_RAM+64          ; cellules dessinees
defc m4hud_busy = M4HUD_RAM+128
defc m4hud_pos  = M4HUD_RAM+129         ; reprise de la recherche

m4hud_init:
        ld   hl,M4BG_NAMES
        xor  a
        ld   (m4hud_pos),a
        ld   b,64
        call m4hud_put
        ld   hl,m4hud_new
        ld   de,m4hud_old
        ld   bc,64
        ldir
        xor  a
        ld   (m4hud_busy),a
        ret

m4hud_put:
        ld   e,a
        ld   d,m4hud_new/256
m4hud_p1:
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
        pop  hl
        ld   (de),a
        inc  e
        djnz m4hud_p1
        ld   a,1
        ld   (m4hud_busy),a
        ret

; Appele par m4bg_work, VDP libre : une case de plus. Rend Z quand tout est dessine.
m4hud_step:
        ld   a,(m4hud_pos)
        ld   l,a
        ld   h,m4hud_new/256
        ld   b,64
m4hud_s1:
        ld   a,(hl)
        set  6,l
        cp   (hl)
        jr   nz,m4hud_s2
        inc  l
        ld   a,l
        and  63
        ld   l,a
        djnz m4hud_s1
        xor  a
        ld   (m4hud_busy),a
        jp   m4bg_rest
m4hud_s2:
        ld   (hl),a
        ld   b,a                ; cellule
        ld   a,l
        and  63
        ld   (m4hud_pos),a
        ld   c,a
        ld   a,b
        add  a,a
        add  a,a
        add  a,a
        ld   (m4bg_cmd),a
        ld   a,b
        rrca
        rrca
        and  $38
        ld   (m4bg_cmd+2),a
        ld   a,c
        add  a,a
        add  a,a
        add  a,a
        ld   (m4bg_cmd+4),a
        ld   a,c
        rlca
        rlca
        rlca
        and  1                  ; rangee
        call m4bg_rowy
        ld   (m4bg_cmd+6),a
        ld   hl,m4bg_cmd        ; le reste est celui de m4bg_draw : page 1 vers page 0, 8 x 8, HMMM
        jp   m4bg_send
