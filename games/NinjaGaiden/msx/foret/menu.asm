; Menu de choix du stage, au demarrage, avec le BIOS encore present (ecran texte). Repris de msx/v12/stage_menu.asm.
; Curseurs ou joystick : choisir ; ESPACE ou bouton : jouer. Sort par RET avec le stage et l'acte du jeu en CHOIX, CHOIX+1.
; Les noms affiches sont ceux du joueur : le jeu compte les stages depuis 0 et commence a l'acte 2 du stage 0.
        section MENU
        org $4900
defc CHGMOD = $005F
defc CHPUT = $00A2
defc CLS = $00C3
defc POSIT = $00C6
defc GTSTCK = $00D5
defc GTTRIG = $00D8
defc KILBUF = $0156
defc LINL40 = $F3AE
defc FORCLR = $F3E9
defc BAKCLR = $F3EA
defc BDRCLR = $F3EB
defc SEL = $D000
defc LASTD = $D001
defc HELD = $D002
defc READY = $D003
defc SNSMAT = $0141
defc INV = $D004            ; 1 = invincible
defc TOUCHE = $D005
defc SCC_VUE = $D006        ; SN_SCC tel que trouve
defc TOUCHE_S = $D007
defc NENT = 28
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
    ld (INV),a
    inc a
    ld (TOUCHE),a
    ld (TOUCHE_S),a
    ld a,(SN_SCC)
    ld (SCC_VUE),a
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
    ld a,3                      ; touche I : invincible ou non
    call SNSMAT
    and $40
    ld hl,TOUCHE
    cp (hl)
    ld (hl),a
    jr z,cf_1
    or a
    jr nz,cf_1
    ld a,(INV)
    xor 1
    ld (INV),a
    call dessine_inv
cf_1:
    ld a,5                      ; touche S : SCC ou PSG, si une SCC est la
    call SNSMAT
    and 1
    ld hl,TOUCHE_S
    cp (hl)
    ld (hl),a
    jr z,cf_2
    or a
    jr nz,cf_2
    ld a,(SCC_VUE)
    ld b,a
    ld a,(SN_SCC)
    inc a
    ld a,b
    jr z,cf_3
    ld a,$FF
cf_3:
    ld (SN_SCC),a
    call dessine_son
cf_2:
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
    ld (CHOIX),a
    ld a,c
    and 3
    ld (CHOIX+1),a
    ld a,(INV)
    ld (INVINCIBLE),a
    ret
entry_val:
    call entry_adr
    ld a,(hl)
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
    ld h,3
    ld l,22
    call POSIT
    ld hl,txt_echap
    call puts
    call dessine_son
dessine_inv:
    ld h,3
    ld l,21
    call POSIT
    ld hl,txt_inv
    call puts
    ld a,(INV)
    or a
    ld hl,txt_non
    jr z,puts
    ld hl,txt_oui
dessine_son:
    ld a,(SCC_VUE)
    inc a
    ret z
    ld h,3
    ld l,20
    call POSIT
    ld hl,txt_son
    call puts
    ld a,(SN_SCC)
    inc a
    ld hl,txt_psg
    jr z,puts
    ld hl,txt_scc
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
    call entry_adr
    inc hl
    jp puts
; HL = fiche de la ligne A : valeur, texte sur 7 caracteres, 0
entry_adr:
    ld l,a
    ld h,0
    add hl,hl
    add hl,hl
    add hl,hl
    ld de,entries
    add hl,de
    ret
txt_title:
    db "NINJA GAIDEN MSX2+ - CHOIX DU STAGE",0
txt_help:
    db "CURSEURS : CHOISIR   ESPACE : JOUER",0
txt_inv:
    db "I : INVINCIBLE  ",0
txt_son:
    db "S : SON  ",0
txt_psg:
    db "PSG",0
txt_scc:
    db "SCC",0
txt_non:
    db "NON",0
txt_oui:
    db "OUI",0
txt_echap:
    db "ECHAP : REVENIR A CE MENU",0
entries:                        ; stage * 4 + acte ; 0 = le jeu depuis l'introduction
    db 0,"DEBUT ",0
    db 2,"1-1   ",0
    db 3,"1 BOSS",0
    db 5,"2-1   ",0
    db 6,"2-2   ",0
    db 7,"2 BOSS",0
    db 8,"3-1   ",0
    db 9,"3-2   ",0
    db 10,"3-3   ",0
    db 11,"3 BOSS",0
    db 12,"4-1   ",0
    db 13,"4-2   ",0
    db 14,"4-3   ",0
    db 15,"4 BOSS",0
    db 16,"5-1   ",0
    db 17,"5-2   ",0
    db 18,"5-3   ",0
    db 19,"5 BOSS",0
    db 20,"6-1   ",0
    db 21,"6-2   ",0
    db 22,"6-3   ",0
    db 23,"6 BOSS",0
    db 24,"7-1   ",0
    db 25,"7-2   ",0
    db 26,"7-3   ",0
    db 27,"7 BOSS",0
    db 30,"8-1   ",0
    db 31,"8-2   ",0
