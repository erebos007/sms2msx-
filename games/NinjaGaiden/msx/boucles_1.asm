; Suite de boucles.asm : memes calculs, meme RAM que l'original. Place par foret.py dans la place liberee de la banque 0.
; Objet IX contre les cinq boites d'armes (b2_sub_9F31) : C = touche, HL avance comme dans l'original
MACRO bo_contre d
LOCAL bh_1
        ld hl,d
        ld a,(hl)
        or a
        jr z,bh_1
        call Object_Collide
        ret c
bh_1:
ENDM
bo_armes_objet:
        bo_contre $C818
        bo_contre $C820
        bo_contre $C828
        bo_contre $C830
        bo_contre $C838
        ld hl,$C840
        ret

; Type de la case du decor en HL (b2_sub_9F1D) : lu dans la table des noms, sans passer par le VDP. IY avance comme avant
bo_nom:
        ld c,0
        ld a,h
        or $F8
        inc a
        jr z,bn_1               ; $3Fxx : pas la table
        add a,$EF
        ld b,a
        ld c,l
        ld a,(bc)
        ld c,a
bn_1:   ld b,$C7
        add iy,de
        ld a,(bc)
        ret
