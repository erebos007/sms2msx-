; v8 : recopie native de la table de noms SMS (boucle de sub_14E2, $14F3-$1504). Banque 51 (ASCII8), visible en $A000, appelee par la passerelle $E3E7.
; Entree : HL = nombre d'entrees, DE = source (1 octet de nom par entree), B = attribut de base, C = seuil (attribut | $10 si nom >= C).
; V_ADDR/V_CODE sont deja poses par le RST $18 du jeu. Chemin rapide : les entrees identiques a NAMES sont sautees ; les autres passent par vdata.
; Repli : si V_CODE != 1, adresse impaire, plage hors NAMES ou chevauchement de la SAT, chaque octet passe par vdata.
V_LATCH  equ $F000
V_CODE   equ $F002
V_ADDR   equ $F003
V_RDBUF  equ $F005
V_NTBASE equ $F006
V_SATBASE equ $F008
NAMES    equ $F100
vdata    equ $E6AD
    org $A840
nt_blit:
    push iy
    push ix
    push de
    pop ix
    ld a,(V_CODE)
    cp $01
    jp nz,nb_slow
    ld a,h
    cp $04
    jp nc,nb_slow
    push hl
    ld hl,(V_ADDR)
    bit 0,l
    jp nz,nb_slow_p
    ld de,(V_NTBASE)
    or a
    sbc hl,de
    jp c,nb_slow_p
    ld a,h
    cp $07
    jp nc,nb_slow_p
    ld de,NAMES
    add hl,de
    push hl
    pop iy
    pop hl
    push hl
    add hl,hl
    push iy
    pop de
    add hl,de
    ld de,NAMES+$0700
    or a
    sbc hl,de
    jr c,nb_chk2
    jp nz,nb_slow_p
nb_chk2:
    ld hl,(V_NTBASE)
    ld de,$0700
    add hl,de
    ld de,(V_SATBASE)
    or a
    sbc hl,de
    jr c,nb_go
    jp nz,nb_slow_p
nb_go:
    pop hl
nb_loop:
    ld a,(ix+0)
    inc ix
    ld d,a
    cp c
    ld a,b
    jr c,nb_a
    or $10
nb_a:
    ld e,a
    ld a,(iy+0)
    cp d
    jr nz,nb_chg
    ld a,(iy+1)
    cp e
    jr nz,nb_chg
    inc iy
    inc iy
nb_next:
    dec hl
    ld a,h
    or l
    jr nz,nb_loop
    push iy
    pop hl
    ld de,$10000-NAMES
    add hl,de
    ld de,(V_NTBASE)
    add hl,de
    ld a,h
    and $3F
    ld h,a
    ld (V_ADDR),hl
    dec ix
    ld a,(ix+0)
    inc ix
    cp c
    ld a,b
    jr c,nb_b
    or $10
nb_b:
    ld (V_RDBUF),a
    xor a
    ld (V_LATCH),a
    jr nb_fin
nb_chg:
    push hl
    push de
    push iy
    pop hl
    ld de,$10000-NAMES
    add hl,de
    ld de,(V_NTBASE)
    add hl,de
    ld (V_ADDR),hl
    pop de
    push de
    ld a,d
    call vdata
    pop de
    ld a,e
    call vdata
    pop hl
    inc iy
    inc iy
    jr nb_next
nb_slow_p:
    pop hl
nb_slow:
nb_sl:
    ld a,(ix+0)
    inc ix
    ld d,a
    cp c
    ld a,b
    jr c,nb_sa
    or $10
nb_sa:
    ld e,a
    push hl
    push de
    ld a,d
    call vdata
    pop de
    ld a,e
    call vdata
    pop hl
    dec hl
    ld a,h
    or l
    jr nz,nb_sl
nb_fin:
    push ix
    pop de
    xor a
    ld h,a
    ld l,a
    pop ix
    pop iy
    ret
