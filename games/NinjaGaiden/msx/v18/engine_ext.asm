; v18 : v17 + restauration des cellules par groupes : les cellules marquees adjacentes d'une meme rangee sont copiees en une seule commande (largeur 8 x n).
; Code en banque 51 a $AE00 (appele depuis le moteur v5 modifie par patch_engine_v17.py).
; En-tete ajoute par apply_v18.py : adresses des etiquettes du moteur (L_A4C6, L_A087, L_A085, L_A58A, L_A1FC, L_A438, eng_s6_issue).
; Tables de bits : $EC00 (page 0) et $EC80 (page 1), 112 octets (896 cellules), bit = numero de cellule de la table de noms (rangee = n / 32).
; Listes de sprites : $FB78 (page 0) et $EDD1 (page 1) ; en-tete : +0 invalide, +1 nombre, +2..+4 signature de defilement ; entrees (x, y) des +5, 21 au plus.
EPAGE      equ $F00D
ESTATE     equ $F00E
BM0        equ $EC00
BM1        equ $EC80
CELL_BYTES equ 112
LST0       equ $FB78
LST1       equ $EDD1
BITS       equ $FBC0
CELL_N     equ $FBA8
CELL_MODE  equ $FBAA
CELL_RES   equ $FBAB
CP_POS     equ $FBAC
CELL_X     equ $FBAD
CELL_Y     equ $FBAE
CELL_K     equ $FBAF
    org $AE00
    jp lst_ix
    jp cell_pre
    jp cell_phase
    jp full_pre
    jp cell_mark

; sortie : IX = liste de sprites de la page EPAGE
lst_ix:
    ld a,(EPAGE)
    or a
    ld ix,LST0
    ret z
    ld ix,LST1
    ret

; entree : HL = numero de cellule ; memorise le numero (mode ajout) puis calcule x, y comme avant
cell_pre:
    ld (CELL_N),hl
    xor a
    ld (CELL_MODE),a
    jp L_A4C6

; fin de L_A4C6 : C = x|1, D = y valides. Mode ajout : pose le bit de la cellule dans les deux pages. Mode lecture : signale la cellule visible
cell_mark:
    ld a,(CELL_MODE)
    or a
    jr z,cm_set
    ld a,1
    ld (CELL_RES),a
    ret
cm_set:
    ld hl,(CELL_N)
    ld a,l
    and 7
    ld c,a
    ld b,0
    srl h
    rr l
    srl h
    rr l
    srl h
    rr l
    ld e,l
    ld d,0
    ld hl,BITS
    add hl,bc
    ld c,(hl)
    ld hl,BM0
    add hl,de
    ld a,(hl)
    or c
    ld (hl),a
    ld hl,BM1
    add hl,de
    ld a,(hl)
    or c
    ld (hl),a
    ret

; recherche l'octet non nul suivant de la table de la page EPAGE a partir de CP_POS ; sortie NZ : HL = octet, E = indice, A = octet ; Z : plus de cellule
cph_find:
    ld a,(EPAGE)
    or a
    ld hl,BM0
    jr z,cf_a
    ld hl,BM1
cf_a:
    ld a,(CP_POS)
    ld e,a
    ld d,0
    add hl,de
cf_l:
    ld a,e
    cp CELL_BYTES
    jr nc,cf_none
    ld a,(hl)
    or a
    jr nz,cf_ok
    inc hl
    inc e
    jr cf_l
cf_ok:
    ld a,e
    ld (CP_POS),a
    ld a,(hl)
    or a
    ret
cf_none:
    xor a
    ret

; HL = numero de cellule ; sortie NZ : le bit etait pose et il est efface ; Z : il etait absent. Table de la page EPAGE.
bm_tc:
    ld a,l
    and 7
    ld c,a
    ld b,0
    srl h
    rr l
    srl h
    rr l
    srl h
    rr l
    ld e,l
    ld d,0
    ld hl,BITS
    add hl,bc
    ld c,(hl)
    ld a,(EPAGE)
    or a
    ld hl,BM0
    jr z,bt_a
    ld hl,BM1
bt_a:
    add hl,de
    ld a,(hl)
    and c
    ret z
    ld a,c
    cpl
    and (hl)
    ld (hl),a
    or 1
    ret

; remplace la fin de l'etat 6 (liste de sprites vide) : restaure les cellules marquees, un groupe de cellules adjacentes par appel, puis passe a l'etat 3
cell_phase:
    call cph_find
    jp z,cph_done
    call $E9DD
    jp nz,L_A087
    call cph_find
    jp z,cph_done
    ld b,0
cb_l:
    srl a
    jr c,cb_f
    inc b
    jr cb_l
cb_f:
    push hl
    ld hl,BITS
    ld c,b
    ld b,0
    add hl,bc
    ld a,(hl)
    cpl
    pop hl
    and (hl)
    ld (hl),a
    ld h,0
    ld l,e
    add hl,hl
    add hl,hl
    add hl,hl
    add hl,bc
    ld (CELL_N),hl
    ld a,1
    ld (CELL_MODE),a
    xor a
    ld (CELL_RES),a
    call L_A4C6
    xor a
    ld (CELL_MODE),a
    ld a,(CELL_RES)
    or a
    jp z,L_A085
    ld a,c
    ld (CELL_X),a
    ld a,d
    ld (CELL_Y),a
    ld a,c
    and $FE
    ld b,31
    jr z,ru_a
    neg
    rrca
    rrca
    rrca
    and $1F
    ld b,a
ru_a:
    ld hl,(CELL_N)
    ld a,l
    and $1F
    ld c,a
    ld a,32
    sub c
    cp b
    jr nc,ru_b
    ld b,a
ru_b:
    ld a,b
    ld (CELL_K),a
    ld d,1
ru_l:
    ld a,(CELL_K)
    cp d
    jr z,ru_e
    ld hl,(CELL_N)
    ld c,d
    ld b,0
    add hl,bc
    push de
    call bm_tc
    pop de
    jr z,ru_e
    inc d
    jr ru_l
ru_e:
    ld a,d
    add a,a
    add a,a
    add a,a
    ld e,a
    ld a,(CELL_Y)
    ld b,a
    ld a,(CELL_X)
    ld c,a
    ld a,e
    jp L_A438
cph_done:
    xor a
    ld (CP_POS),a
    call L_A58A
    ld a,$03
    ld (ESTATE),a
    jp L_A085

; recopie complete de la page EPAGE : efface sa table de bits, puis L_A1FC
full_pre:
    ld a,(EPAGE)
    or a
    ld hl,BM0
    jr z,fp_a
    ld hl,BM1
fp_a:
    ld d,h
    ld e,l
    inc de
    ld (hl),0
    ld bc,CELL_BYTES-1
    ldir
    xor a
    ld (CP_POS),a
    jp L_A1FC
