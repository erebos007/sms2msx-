; Musique et bruitages : chemin court du pilote d'origine (banque 7). Place par foret.py : ce fichier dans la fin libre de la
; banque, son_maj.asm au debut, sur l'entree d'origine.
; Memes calculs, meme RAM a chaque image, verifie par tests/son/compare_son.c. Seul le cas courant est ici : une note
; qui dure, son vibrato, son enveloppe. Tout le reste (nouvelle note, commande, bruitage) saute dans le code d'origine,
; avant d'avoir rien change.
; Une voie = 48 octets : +0 etat, +1 registre, +6 volume, +7 vibrato, +8 enveloppe, +10 duree, +11 hauteur, +14 arret,
; +18 vibrato en cours, +20 a +23 ses compteurs, +29 phase de l'enveloppe, +31 niveau, +32 a +36 pentes, +37 desaccord.

; Puce : retient A pour le registre r si l'octet change (voir sn76489_ay.inc). x = 0, ou 8 pour l'octet de suite
MACRO son_puce r, x
LOCAL sp_1
        ld hl,SN_OCT+x+r
        cp (hl)
        jr z,sp_1
        ld (hl),a
        ld l,(SN_OCT+16+r)&255
        ld (hl),1
sp_1:
ENDM

; Enveloppe et volume de la voie v, registre de volume r
MACRO son_volume v, r
LOCAL sv_1, sv_2, sv_3
        ld hl,v+8
        ld a,(hl)
        or a
        jr z,sv_1
        call son_env
        jp c,$85BE
sv_1:   ld b,a
        ld a,(v)
        and $14                 ; note finie, ou voie prise par un bruitage
        ret nz
        ld a,(v+6)
        add a,b
        bit 4,a
        jr z,sv_2
        ld a,15
sv_2:   ld hl,v+1
        or (hl)
        add a,$10
        son_puce r, 0
        ld a,r
        ld (SN_REG),a
        ret
ENDM

; Une voie de musique : note de registre r
MACRO son_voie v, r
LOCAL vo_1, vo_2, vo_4, vo_5, vo_6, vo_7, vo_9
        ld ix,v                 ; pour le code d'origine
        ld hl,v+10
        dec (hl)
        jp z,vo_7
        ld a,(v)
        bit 2,a
        ret nz
        ld l,(v+14)&255
        ld a,(hl)
        or a
        jr z,vo_1
        dec (hl)
        jr nz,vo_1
        call $867C
vo_1:   ld a,(v+7)
        or a
        jp z,vo_6
        ld a,(v)
        and $60
        jp nz,vo_6
        ld a,(v+7)
        rlca
        jr nc,vo_4              ; vibrato en table
        ld hl,v+20
        dec (hl)
        jr z,vo_2
        ld de,(v+11)
        ld l,(v+$10)&255
        call son_desac
        jr vo_5
vo_2:   inc (hl)
        call son_vib
        jr vo_5
vo_4:   jp $858F
vo_7:   jp $855D
vo_5:
        ld a,e
        and 15
        ld hl,v+1
        or (hl)
        son_puce r, 0
        ld a,r
        ld (SN_REG),a
        ld a,e
        and $F0
        or d
        rrca
        rrca
        rrca
        rrca
        or a
        jp p,vo_9
        call sn76489
        jr vo_6
vo_9:
        son_puce r, 8
vo_6:   son_volume v, r+1
ENDM

son_v1: son_voie $C140, 0
son_v2: son_voie $C170, 2
son_v3: son_voie $C1A0, 4
son_v4: ld ix,$C1D0
        ld hl,$C1D0+10
        dec (hl)
        jr z,sv4_1
        son_volume $C1D0, 7
sv4_1:  jp $86E6

; Vibrato. HL = v+20 -> DE = hauteur de la note, desaccord compris. IY = reglages du vibrato, garde comme a l'origine
son_vib:
        inc l
        dec (hl)
        jr nz,sb_1
        ld a,l
        sub 21-16
        ld l,a
        ld e,(hl)
        inc l
        ld d,(hl)
        push de
        pop iy
        inc de
        ld a,l
        add a,21-17
        ld l,a
        ld a,(de)
        ld (hl),a
        inc l
        ld a,(hl)               ; pas du vibrato, signe
        ld c,a
        rla
        sbc a,a
        ld b,a
        dec l
        dec l
        dec l
        dec l
        ld a,(hl)
        add a,c
        ld (hl),a
        ld e,a
        inc l
        ld a,(hl)
        adc a,b
        ld (hl),a
        ld d,a
        jr sb_2
sb_1:   dec l
        dec l
        ld d,(hl)
        dec l
        ld e,(hl)
        inc l
sb_2:   ld a,l                  ; v+19
        sub 19-11
        ld l,a
        ld a,(hl)
        add a,e
        ld e,a
        inc l
        ld a,(hl)
        adc a,d
        ld d,a
        ld a,l
        add a,23-12
        ld l,a
        dec (hl)
        jr nz,son_desac
        ld a,(iy+3)
        ld (hl),a
        dec l
        xor a
        sub (hl)
        ld (hl),a
; DE + desaccord. L = v+$10 a v+$1F
son_desac:
        ld a,l
        and $F0
        add a,37-$10
        ld l,a
        ld a,(hl)
        ld c,a
        rla
        sbc a,a
        ld b,a
        ex de,hl
        add hl,bc
        ex de,hl
        ret

; HL = v+8, A = son contenu, non nul -> A = volume a ajouter, 0 a 127. Retenue : laisser faire le code d'origine
son_env:
        jp m,se_1
        ld e,l
        ld d,h
        dec a
        add a,a
        ld c,a
        ld b,0
        ld hl,$8AED
        add hl,bc
        ld a,(hl)
        inc hl
        ld h,(hl)
        ld l,a
        ld a,e
        add a,31-8
        ld e,a
        ld a,(de)
        ld c,a
        add hl,bc
        ld a,(hl)
        or a
        scf
        ret m
        ex de,hl
        inc (hl)
        or a
        ret
se_1:   ld a,l
        add a,29-8
        ld l,a
        ld e,(hl)
        inc l
        inc l
        bit 4,e
        jr z,se_3
        ld a,(hl)               ; attaque
        inc l
        sub (hl)
        jr nc,se_2
        xor a
se_2:   dec l
        ld (hl),a
        or a
        jr nz,se_9
        ld a,e
        xor $30
        dec l
        dec l
        ld (hl),a
        xor a
        ret
se_3:   bit 5,e
        jr z,se_6
        ld a,(hl)               ; retombee jusqu'au palier
        inc l
        inc l
        add a,(hl)
        inc l
        ld d,(hl)
        dec l
        dec l
        dec l
        jr c,se_4
        cp d
        jr c,se_8
se_4:   ld (hl),d
        dec l
        dec l
        ld a,e
        xor $30
        bit 3,e
        jr nz,se_5
        xor $50                 ; en tout $60
se_5:   ld (hl),a
        ld a,d
        jr se_9
se_6:   bit 6,e
        jr z,se_7
        ld a,(hl)               ; pente du palier
        ld d,l
        inc l
        inc l
        inc l
        inc l
        add a,(hl)
        ld l,d
        jr nc,se_10
        ld a,$FF
se_10:  ld (hl),a
        cp $FF
        jr nz,se_9
        dec l
        dec l
        ld a,e
        and $8F
        ld (hl),a
        ld a,$FF
        jr se_9
se_7:   ld a,(hl)               ; relachement
        ld d,l
        inc l
        inc l
        inc l
        inc l
        inc l
        add a,(hl)
        ld l,d
        ret c
se_8:   ld (hl),a
se_9:   rrca
        rrca
        rrca
        rrca
        and 15
        ret

