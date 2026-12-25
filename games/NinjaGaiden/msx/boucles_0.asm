; Suite de boucles.asm : memes calculs, meme RAM que l'original. Place par foret.py dans la place liberee de la banque 0.

; Cases sous le heros (sub_3896) : HL = premiere case, adresse SMS. Quatre colonnes de cinq noms, lues dans la table des
; noms, puis remplaces par leur type (table $C700). Case et decor inchanges : les noms de la derniere fois resservent.
defc BO_CASES = $FFE6           ; 22 octets, voir foret.asm
bo_cases:
        ld de,(BO_CASES)
        ld a,(NOMS_NEUF)
        ld b,a
        ld a,(ECRAN_NEUF)
        or b
        jr nz,bc_1
        sbc hl,de
        jr z,bc_2
        add hl,de
bc_1:   ld (BO_CASES),hl
        xor a
        ld (NOMS_NEUF),a
        ld de,BO_CASES+2-4
        ld a,4
        call msx_names20
bc_2:   ld hl,BO_CASES+2
        ld bc,$C900
        ld d,$C7
REPT 20
        ld e,(hl)
        inc l
        ld a,(de)
        ld (bc),a
        inc c
ENDR
        ld h,b
        ld l,c
        ld b,0
        jp msx_3928

; Objets actifs (bit 0) d'une suite d'objets : IX = l'objet, B = tours restants, DE = $20, comme dans l'original
MACRO bo_actif n, k, r
        ld l,n
        ld b,k
        bit 0,(hl)
        call nz,r
ENDM
MACRO bo_appel r
        push hl
        push hl
        pop ix
        ld de,$0020
        call r
        pop hl
        ret
ENDM
bo_a1:  bo_appel $915E
bo_a2:  bo_appel sub_4DA6
bo_a3:  bo_appel sub_4CD9
bo_ennemis10:
        ld hl,$CB60
        bo_actif $60, 10, bo_a1
bo_ennemis9:
        ld h,$CB
        bo_actif $80, 9, bo_a1
        bo_actif $A0, 8, bo_a1
        bo_actif $C0, 7, bo_a1
        bo_actif $E0, 6, bo_a1
        ld h,$CC
        bo_actif $00, 5, bo_a1
        bo_actif $20, 4, bo_a1
        bo_actif $40, 3, bo_a1
        bo_actif $60, 2, bo_a1
        bo_actif $80, 1, bo_a1
        ld ix,$CCA0
        ld b,0
        jp $9145
bo_armes:                       ; sub_4D91
        ld h,$CA
        bo_actif $C0, 5, bo_a2
        bo_actif $E0, 4, bo_a2
        ld h,$CB
        bo_actif $00, 3, bo_a2
        bo_actif $20, 2, bo_a2
        bo_actif $40, 1, bo_a2
        ld ix,$CB60
        ld b,0
        ret
bo_tirs:                        ; sub_4CAE
        ld h,$CA
        bo_actif $40, 4, bo_a3
        bo_actif $60, 3, bo_a3
        bo_actif $80, 2, bo_a3
        bo_actif $A0, 1, bo_a3
        ld ix,$CAC0
        ld b,0
        jp msx_4CC2

; Boites du heros et de ses armes (sub_1A84) : une entree de huit octets par objet, nulle s'il est inactif
MACRO bo_boite n, d
LOCAL bb_1
        ld a,(n)
        and 1
        ld (d),a
        jr z,bb_1
        ld ix,n
        ld hl,d
        call Object_ToSprite
bb_1:
ENDM
bo_boites:
        bo_boite $CA20, $C810
        bo_boite $CA00, $C818
        bo_boite $CA40, $C820
        bo_boite $CA60, $C828
        bo_boite $CA80, $C830
        bo_boite $CAA0, $C838
        ld ix,$CAA0
        ld hl,$C840
        ret

; Compteurs du jeu (sub_00C2) : $C6DF avance de 1, $C6DE a $C6D8 sont ses restes par 128, 64... 2
bo_compteurs:
        ld hl,$C6DF
        ld a,(hl)
        inc a
        ld (hl),a
        dec l
        and $7F
        ld (hl),a
        dec l
        and $3F
        ld (hl),a
        dec l
        and $1F
        ld (hl),a
        dec l
        and $0F
        ld (hl),a
        dec l
        and $07
        ld (hl),a
        dec l
        and $03
        ld (hl),a
        dec l
        and $01
        ld (hl),a
        dec l
        ld bc,0
        xor a
        ret
