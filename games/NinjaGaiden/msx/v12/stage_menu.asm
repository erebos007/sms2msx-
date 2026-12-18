; v12 : menu de choix du stage (ROM MSX2 de test). Lance au boot, avant l'etage 2, avec le BIOS encore present.
; Le boot ($4000) saute ici au lieu de $E000. 32 lignes = 8 stages x 4 actes (stage = ligne / 4, acte = ligne mod 4, valeurs brutes de $DFD0 / $DFD1).
; Commandes : curseurs ou joystick (haut/bas dans une colonne, gauche/droite change de colonne), ESPACE ou bouton = jouer.
; Le choix est depose en $FF40 (stage) et $FF41 (acte), hors des zones effacees par l'etage 2 ; une routine du ROM SMS ($0569) les recopie
; dans $DFD0 / $DFD1 juste avant Mode_Stage ($1507). Ligne par defaut : stage 0 acte 2 (demarrage direct habituel).
CHGMOD equ $005F
CHPUT  equ $00A2
CLS    equ $00C3
POSIT  equ $00C6
GTSTCK equ $00D5
GTTRIG equ $00D8
KILBUF equ $0156
LINL40 equ $F3AE
FORCLR equ $F3E9
BAKCLR equ $F3EA
BDRCLR equ $F3EB
SEL    equ $D000
LASTD  equ $D001
HELD   equ $D002
READY  equ $D003
    org $4C40
menu:
    di
    ld a,15
    ld (FORCLR),a
    ld a,4
    ld (BAKCLR),a
    ld (BDRCLR),a
    ld a,40
    ld (LINL40),a
    xor a
    call CHGMOD
    ld a,2
    ld (SEL),a
    xor a
    ld (LASTD),a
    ld (HELD),a
    call draw_all
    ld a,$5A
    ld (READY),a
    ei
    call KILBUF
ml:
    halt
    call getdir
    ld b,a
    ld a,(LASTD)
    cp b
    jr nz,newdir
    ld a,b
    or a
    jr z,chk_fire
    ld hl,HELD
    inc (hl)
    ld a,(hl)
    cp 12
    jr c,chk_fire
    ld (hl),8
    jr apply
newdir:
    ld a,b
    ld (LASTD),a
    xor a
    ld (HELD),a
    ld a,b
    or a
    jr z,chk_fire
apply:
    ld a,(SEL)
    ld c,a
    ld a,b
    cp 1
    jr z,up
    cp 5
    jr z,down
    cp 3
    jr z,right
    cp 7
    jr z,right
    jr chk_fire
up:
    ld a,c
    and $0F
    jr nz,up1
    ld a,c
    or $0F
    jr moved
up1:
    ld a,c
    dec a
    jr moved
down:
    ld a,c
    and $0F
    cp 15
    jr z,dn1
    ld a,c
    inc a
    jr moved
dn1:
    ld a,c
    and $F0
    jr moved
right:
    ld a,c
    xor $10
moved:
    ld (SEL),a
    ld a,c
    ld d,' '
    call mark
    ld a,(SEL)
    ld d,'>'
    call mark
chk_fire:
    call getfire
    or a
    jr z,ml
    di
    ld a,(SEL)
    ld c,a
    rrca
    rrca
    and 7
    ld ($FF40),a
    ld a,c
    and 3
    ld ($FF41),a
    jp $E000
getdir:
    xor a
    call GTSTCK
    or a
    ret nz
    ld a,1
    call GTSTCK
    or a
    ret nz
    ld a,2
    jp GTSTCK
getfire:
    ld b,0
gf_l:
    ld a,b
    push bc
    call GTTRIG
    pop bc
    or a
    ret nz
    inc b
    ld a,b
    cp 5
    jr nz,gf_l
    xor a
    ret
mark:
    push bc
    push de
    push hl
    ld c,a
    and $10
    ld h,2
    jr z,mk1
    ld h,22
mk1:
    ld a,c
    and $0F
    add a,5
    ld l,a
    push de
    call POSIT
    pop de
    ld a,d
    call CHPUT
    pop hl
    pop de
    pop bc
    ret
draw_all:
    xor a
    call CLS
    ld h,3
    ld l,1
    call POSIT
    ld hl,txt_title
    call puts
    ld h,3
    ld l,2
    call POSIT
    ld hl,txt_help
    call puts
    ld b,0
da_l:
    ld a,b
    push bc
    call draw_entry
    pop bc
    inc b
    ld a,b
    cp 32
    jr nz,da_l
    ld a,(SEL)
    ld d,'>'
    call mark
    ret
puts:
    ld a,(hl)
    or a
    ret z
    call putc
    inc hl
    jr puts
putc:
    push af
    push bc
    push de
    push hl
    call CHPUT
    pop hl
    pop de
    pop bc
    pop af
    ret
draw_entry:
    ld c,a
    and $10
    ld h,4
    jr z,de1
    ld h,24
de1:
    ld a,c
    and $0F
    add a,5
    ld l,a
    push bc
    call POSIT
    pop bc
    ld a,c
    rrca
    rrca
    and 7
    add a,'1'
    call putc
    ld a,'-'
    call putc
    ld a,c
    and 3
    add a,'1'
    call putc
    ld a,' '
    call putc
    call putc
    ld a,'S'
    call putc
    ld a,c
    rrca
    rrca
    and 7
    add a,'0'
    call putc
    ld a,' '
    call putc
    ld a,'A'
    call putc
    ld a,c
    and 3
    add a,'0'
    call putc
    ret
txt_title:
    db "NINJA GAIDEN MSX2 - CHOIX DU STAGE",0
txt_help:
    db "CURSEURS/JOYSTICK : CHOISIR  ESPACE/FEU : JOUER",0
