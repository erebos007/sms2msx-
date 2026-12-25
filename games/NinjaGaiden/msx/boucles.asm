; Boucles du jeu sur sa table d'objets, deroulees. Place par foret.py dans les zeros de la fin de la banque 1.
; Memes calculs, meme RAM que l'original. La table : 40 objets de 32 octets, alignes, de $CA20 a $CF1F.
; L'octet bas de l'adresse est ecrit en dur dans chaque tour : plus d'addition ni de compteur.

; Balayage des objets (Objects_Scan) : retire ceux qui sont sortis, donne les autres a l'affichage. C = 0, puis $40
bo_objets:
        ld hl,$CA20
        ld a,(hl)               ; le heros : routine generale, son dessin est special
        or a
        call nz,bo_heros
        call bo_page_40
        ld h,$CB
        call bo_page
        ld h,$CC
        call bo_page
        ld h,$CD
        call bo_page
        ld h,$CE
        call bo_page
        ld hl,$CF00
        ld a,(hl)
        or a
        call nz,bo_objet
        ld de,$0020
        ld hl,$CF20
        ret

MACRO bo_test n
        ld l,n
        ld a,(hl)
        or a
        call nz,bo_objet
ENDM
bo_page:
        bo_test $00
        bo_test $20
bo_page_40:
        bo_test $40
        bo_test $60
        bo_test $80
        bo_test $A0
        bo_test $C0
        ld l,$E0
        ld a,(hl)
        or a
        ret z
; HL = objet actif. Garde H. Remplace msx_objet, sauf pour le heros
bo_objet:
        inc l
        inc l
        ld a,(hl)
        cp $D0
        jr nc,bo_o4
        ld b,a                  ; y
        inc l
        ld a,(hl)
        inc l
        ld d,(hl)               ; x
        inc l
        or (hl)
        jr nz,bo_o4
        ld a,c
        ld c,d
        or a                    ; premier objet du passage
        jr nz,bo_o1
        ld (OBJ_N),a
        inc a
        ld (OBJ_NEUF),a
bo_o1:  inc l
        ld a,(hl)
        inc l
        push hl
        ld h,(hl)
        ld l,a
        ld a,(hl)               ; dessin de 0 tuile : rien a montrer
        or a
        jr z,bo_o3
        ex de,hl
        ld hl,OBJ_N
        ld a,(hl)
        inc (hl)
        add a,a
        add a,a
        ld l,a
        ld h,BRUT/256
        ld (hl),e
        inc l
        ld (hl),d
        inc l
        ld (hl),c
        inc l
        ld (hl),b
bo_o3:  pop hl
        ld c,$40
        ret
bo_o4:  ld a,l
        and $E0
        ld l,a
        ld (hl),0
        ret
bo_heros:
        push hl
        pop ix
        ld a,(ix+2)
        cp $D0
        jr nc,bo_h1
        ld a,(ix+3)
        or (ix+5)
        jr nz,bo_h1
        call msx_objet
        ld h,$CA
        ret
bo_h1:  ld (ix+0),0
        ret

; Defilement : retire C (bo_gauche) ou ajoute C (bo_droite) a la position des 39 objets, heros exclu
MACRO bo_pas op, op2
LOCAL bp_1
        ld a,(hl)
        op c
        ld (hl),a
        jr nc,bp_1
        inc l
        op2 (hl)
bp_1:
ENDM
MACRO bo_defil op, op2, suite
LOCAL df_1, df_2, df_3
        ld hl,$CA44
        call df_2
        ld h,$CB
        call df_1
        ld h,$CC
        call df_1
        ld h,$CD
        call df_1
        ld h,$CE
        call df_1
        ld hl,$CF04
        bo_pas op, op2
        ld hl,$CF24
        ld de,$0020
        ld b,d
        jp suite
df_1:   ld l,$04
        bo_pas op, op2
        ld l,$24
        bo_pas op, op2
        ld l,$44
df_2:   bo_pas op, op2
        ld l,$64
        bo_pas op, op2
        ld l,$84
        bo_pas op, op2
        ld l,$A4
        bo_pas op, op2
        ld l,$C4
        bo_pas op, op2
        ld l,$E4
        bo_pas op, op2
        ret
ENDM
bo_droite:
        bo_defil add, inc, $9276
bo_gauche:
        bo_defil sub, dec, $925B

; Vingt objets de $CCA0 a $CF00 : ceux dont l'octet 5 est nul passent par sub_5324
MACRO bo_apparait n
        ld l,n
        ld a,(hl)
        or a
        call z,sub_5324
ENDM
bo_apparitions:
        ld hl,$CCA5
        ld de,$0020
        ld b,e
        call ba_2
        ld h,$CD
        call ba_1
        ld h,$CE
        call ba_1
        ld h,$CF
        bo_apparait $05
        ld l,$25
        ld b,0
        ret
ba_1:   bo_apparait $05
        bo_apparait $25
        bo_apparait $45
        bo_apparait $65
        bo_apparait $85
ba_2:   bo_apparait $A5
        bo_apparait $C5
        bo_apparait $E5
        ret

; Collisions du sabre et du heros : cinq objets de $CAC0, puis dix de $CB60 ; seuls les actifs (bit 0) comptent
MACRO bo_touche n, r
        ld l,n
        bit 0,(hl)
        call nz,r
ENDM
bo_collisions5:
        ld hl,$CAC0
        bo_touche $C0, bo_t1
        bo_touche $E0, bo_t1
        inc h
        bo_touche $00, bo_t1
        bo_touche $20, bo_t1
        bo_touche $40, bo_t1
        ld iy,$CB60
        ld b,0
        jp msx_2E94
bo_collisions10:
        ld hl,$CB60
        bo_touche $60, bo_t2
        bo_touche $80, bo_t2
        bo_touche $A0, bo_t2
        bo_touche $C0, bo_t2
        bo_touche $E0, bo_t2
        inc h
        bo_touche $00, bo_t2
        bo_touche $20, bo_t2
        bo_touche $40, bo_t2
        bo_touche $60, bo_t2
        bo_touche $80, bo_t2
        ld iy,$CCA0
        ld b,0
        jp msx_2EB0
bo_t1:  push hl
        pop iy
        exx
        call sub_0DD9
        call c,sub_2F06
        exx
        ret
bo_t2:  push hl
        pop iy
        exx
        call sub_0DD9
        call c,sub_2F10
        exx
        ret
