; v13 : ajout d'un rectangle de restauration a la liste d'une page, sans doublon.
; Remplace le debut de L_A511 du moteur v5 (banque 51, $A511) par JP $A940.
; Entree : HL = base du cache de la page ($EC00 ou $EC80), C = x (bit 0 = largeur), D = y.
; Format du cache : +0 drapeau d'invalidation, +1 nombre de rectangles, +2..+4 signature de defilement, liste d'(x, y) a partir de +$10 (56 entrees au plus).
; Avant : chaque cellule redessinee ajoutait une entree, meme deja presente ; a l'arret, les memes cellules (animations) remplissaient les 56 entrees,
; ce qui invalidait le cache et declenchait une recopie complete du terrain (jusqu'a 12 par 6 s au stage 4-1).
; Maintenant une entree identique n'est pas ajoutee. Le depassement reste signale par le drapeau comme avant.
        org $A940
rect_add:
        inc hl
        ld a,(hl)
        cp $38
        jr nc,ra_full
        or a
        jr z,ra_app
        ld b,a
        push hl
        ld a,l
        add a,$0F
        ld l,a
ra_l:
        ld a,(hl)
        inc hl
        cp c
        jr nz,ra_n
        ld a,(hl)
        cp d
        jr z,ra_dup
ra_n:
        inc hl
        djnz ra_l
        pop hl
ra_app:
        ld a,(hl)
        ld b,a
        inc a
        ld (hl),a
        ld a,b
        add a,a
        add a,$0F
        add a,l
        ld l,a
        jr nc,ra_w
        inc h
ra_w:
        ld (hl),c
        inc hl
        ld (hl),d
        ret
ra_dup:
        pop hl
        ret
ra_full:
        dec hl
        ld (hl),$01
        ret
