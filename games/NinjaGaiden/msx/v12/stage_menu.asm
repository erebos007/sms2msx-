; v12b : menu de choix du stage (ROM MSX2 de test). Lance au boot, avant l'etage 2, avec le BIOS encore present.
; Le boot ($4000) saute ici au lieu de $E000. 27 lignes = les couples (stage, acte) que le jeu charge reellement (table $1BFD : 0 = acte absent, saute) :
;   stages 0 et 7 : actes 2 et 3 ; stage 1 : actes 1 a 3 ; stages 2 a 6 : actes 0 a 3. Acte 3 = routine differente ($16A2) et musique $8D/$8C : combat de fin de stage.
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
NENT   equ 27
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
    xor a
    ld (SEL),a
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
    jp z,chk_fire
    ld hl,HELD
    inc (hl)
    ld a,(hl)
    cp 12
    jp c,chk_fire
    ld (hl),8
    jr apply
newdir:
    ld a,b
    ld (LASTD),a
    xor a
    ld (HELD),a
    ld a,b
    or a
    jp z,chk_fire
apply:
    ld a,(SEL)
    ld c,a
    ld a,b
    cp 1
    jr z,up
    cp 5
    jr z,down
    cp 3
    jr z,side
    cp 7
    jr z,side
    jp chk_fire
up:
    ld a,c
    cp 14
    jr c,up_c0
    cp 14
    jr z,up_w1
    dec a
    jr moved
up_w1:
    ld a,NENT-1
    jr moved
up_c0:
    or a
    jr z,up_w0
    dec a
    jr moved
up_w0:
    ld a,13
    jr moved
down:
    ld a,c
    cp 14
    jr c,dn_c0
    cp NENT-1
    jr z,dn_w1
    inc a
    jr moved
dn_w1:
    ld a,14
    jr moved
dn_c0:
    cp 13
    jr z,dn_w0
    inc a
    jr moved
dn_w0:
    xor a
    jr moved
side:
    ld a,c
    cp 14
    jr c,sd_r
    sub 14
    jr moved
sd_r:
    add a,14
    cp NENT
    jr c,moved
    ld a,NENT-1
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
    jp z,ml
    di
    ld a,(SEL)
    call entry_val
    ld c,a
    rrca
    rrca
    and 7
    ld ($FF40),a
    ld a,c
    and 3
    ld ($FF41),a
    jp $E000
entry_val:
    push hl
    push de
    ld e,a
    ld d,0
    ld hl,entries
    add hl,de
    add hl,de
    ld a,(hl)
    pop de
    pop hl
    ret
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
    ld h,2
    cp 14
    jr c,mk1
    ld h,22
    sub 14
mk1:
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
    cp NENT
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
    ld h,4
    cp 14
    jr c,de1
    ld h,24
    sub 14
de1:
    add a,5
    ld l,a
    push bc
    call POSIT
    pop bc
    ld a,c
    ld e,a
    ld d,0
    ld hl,entries
    add hl,de
    add hl,de
    ld a,(hl)
    inc hl
    ld b,(hl)
    ld c,a
    ld a,'S'
    call putc
    ld a,'T'
    call putc
    ld a,c
    rrca
    rrca
    and 7
    add a,'1'
    call putc
    ld a,' '
    call putc
    ld a,'A'
    call putc
    ld a,c
    and 3
    add a,'0'
    call putc
    ld a,' '
    call putc
    ld a,b
    or a
    ret z
    ld hl,txt_debut
    dec a
    jr z,puts
    ld hl,txt_boss
    jr puts
txt_title:
    db "NINJA GAIDEN MSX2 - CHOIX DU STAGE",0
txt_help:
    db "CURSEURS/JOYSTICK : CHOISIR  ESPACE/FEU : JOUER",0
txt_debut:
    db "DEBUT",0
txt_boss:
    db "BOSS?",0
entries:
    db 2,1
    db 3,2
    db 5,1
    db 6,0
    db 7,2
    db 8,1
    db 9,0
    db 10,0
    db 11,2
    db 12,1
    db 13,0
    db 14,0
    db 15,2
    db 16,1
    db 17,0
    db 18,0
    db 19,2
    db 20,1
    db 21,0
    db 22,0
    db 23,2
    db 24,1
    db 25,0
    db 26,0
    db 27,2
    db 30,1
    db 31,2
