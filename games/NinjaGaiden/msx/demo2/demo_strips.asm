; Demo moteur MSX2 v2 (SCREEN 5) : defilement par bandes avec R#18 (methode de Grauw), meme scene que msx/demo/demo.asm.
; Difference unique avec la demo v1 : le defilement. La v1 recopie tout le decor (256x176) a chaque changement de defilement ;
; la v2 recopie 1/16 de la bande defilante (16 px de large) par pixel de defilement vers la page cachee, et R#18 donne le decalage fin.
; Consequences de la methode, signalees dans le rapport :
;  - la page affichee ne change que tous les 16 px : les sprites logiciels sont donc restaures/dessines directement sur la page affichee (pas de double tampon) ;
;  - R#18 decale tout l'ecran (HUD et lignes statiques comprises, jusqu'a -7/+8 px) ; il n'est ecrit qu'au VBlank (VDP au repos : la presentation
;    se termine par une attente de fin de commande et la suivante ne commence qu'apres l'interruption).
; Pages : 0/1 affichage, 2 decor source (256x192, monde de 256 px qui boucle), 3 planche de sprites (8 images 16x32 en y=768).
; Bande defilante : lignes BY0..BY0+BH-1 (80..175). Lignes 0..79 et 176..191 : statiques (copie initiale).
; Origine de fenetre Wd d'une page : multiple de 16 ; la page affichee montre S dans [Wd, Wd+15] avec R#18 = (S - Wd - 8) & 15
; (H=1..7 decale vers la gauche, H=8..15 vers la droite, V9938).
; Compteurs 32 bits en $C000.. lus par tools/demo_probe.tcl : c_full = bandes de 16 px recopiees, c_rest = restaurations, c_pres = presentations appliquees au VBlank.

H_TIMI  equ 0FD9Fh
NEWKEY8 equ 0FBEDh
CHGMOD  equ 005Fh
RSLREG  equ 0138h
ENASLT  equ 0024h
EXPTBL  equ 0FCC1h

c_vbl   equ 0C000h
c_ticks equ 0C004h
c_pres  equ 0C008h
c_full  equ 0C00Ch
c_idle  equ 0C010h
c_vwait equ 0C014h
c_fwait equ 0C018h
c_rest  equ 0C01Ch
tdone   equ 0C020h
pending equ 0C021h
backp   equ 0C022h
scroll  equ 0C023h
rx      equ 0C024h
ry      equ 0C025h
vy      equ 0C026h
face    equ 0C027h
anim    equ 0C028h
animc   equ 0C029h
e1x     equ 0C02Ah
e1d     equ 0C02Bh
e2x     equ 0C02Ch
e2d     equ 0C02Dh
curpg   equ 0C02Eh
oldr    equ 0C040h      ; page p : oldr + 16*p, 3 entrees (x page, y, valide)
newl    equ 0C060h      ; 3 entrees (x ecran, y, image, valide)
cmd     equ 0C070h      ; SX SY DX DY NX NY CLR ARG CMD
dpg     equ 0C080h      ; page affichee (0/1)
wd0     equ 0C081h      ; origine de fenetre de la page 0
wd1     equ 0C082h      ; origine de fenetre de la page 1 (wd0 + dpg donne l'adresse)
hdir    equ 0C083h      ; direction cible de la page cachee : 1 = Wd+16, 0FFh = Wd-16
hk      equ 0C084h      ; bandes deja recopiees dans la page cachee (0..16)
sdir    equ 0C085h      ; dernier sens de defilement (1, 0FFh, 0 = aucun)
tmp     equ 0C086h
p18     equ 0C087h      ; valeur de R#18 a appliquer au prochain VBlank
optr    equ 0C08Ah      ; 2 octets
wdcur   equ 0C08Ch      ; origine de fenetre de la page en cours de restauration
dscr    equ 0C0A0h      ; 3 octets : x page, y, image
ready   equ 0C0FFh

GROUND  equ 144
BY0     equ 80
BH      equ 96
MARG    equ 2

        org 4000h
        defb "AB"
        defw init
        defw 0, 0, 0
        defs 6, 0

; ---------------------------------------------------------------- init
init:
        di
        call RSLREG             ; slot primaire de la page 1 -> page 2
        rrca
        rrca
        and 3
        ld c, a
        ld b, 0
        ld hl, EXPTBL
        add hl, bc
        ld a, (hl)
        and 80h
        or c
        ld c, a
        inc hl
        inc hl
        inc hl
        inc hl
        ld a, (hl)
        and 0Ch
        or c
        ld h, 80h
        call ENASLT
        ld a, 5
        call CHGMOD
        di
        ld a, 20h               ; ecran coupe pendant le chargement, IE0
        ld c, 1
        call wrreg
        ld a, 0Ah               ; sprites materiels coupes (comme le moteur du port)
        ld c, 8
        call wrreg
        ld a, 8                 ; R#18 : S = Wd -> decalage de 8 px vers la droite
        ld c, 18
        call wrreg
        ld a, 1Fh
        ld c, 2
        call wrreg
        xor a                   ; palette
        ld c, 16
        call wrreg
        ld hl, pal
        ld bc, 209Ah
        otir
        ld a, 4                 ; decor -> page 2 ($10000)
        ld hl, 0
        call setaddr
        ld hl, bg
        ld de, 16384
        call wrvram
        ld a, 5
        ld hl, 0
        call setaddr
        ld hl, bg + 16384
        ld de, 8192
        call wrvram
        ld hl, sheet            ; planche -> page 3 ($18000), 32 lignes de 64 octets
        ld de, 0
        ld b, 32
sh_row: push bc
        ex de, hl
        ld a, 6
        call setaddr
        ld bc, 128
        add hl, bc
        ex de, hl
        ld bc, 4098h
        otir
        pop bc
        djnz sh_row
        ld a, 60h               ; ecran actif, IE0
        ld c, 1
        call wrreg
        ld hl, 0                ; pages 0 et 1 = decor complet (HUD compris)
        call copy_page
        ld hl, 256
        call copy_page
        ld hl, 0C000h           ; etat
        ld de, 0C001h
        ld bc, 0FFh
        ld (hl), 0
        ldir
        ld a, 1
        ld (hdir), a
        ld (e1d), a
        ld a, 0FFh
        ld (e2d), a
        ld a, 8
        ld (p18), a
        ld a, 64
        ld (rx), a
        ld a, GROUND
        ld (ry), a
        ld a, 180
        ld (e1x), a
        ld a, 60
        ld (e2x), a
        ld a, 0C3h
        ld (H_TIMI), a
        ld hl, isr
        ld (H_TIMI + 1), hl
        ld a, 0A5h
        ld (ready), a
        ei

; ---------------------------------------------------------------- boucle principale
main:
        ld a, (c_vbl)
        ld b, a
        ld a, (tdone)
        cp b
        jr nz, work
        ld hl, c_idle
        call inc32
        jr main
work:   call tick
        ld hl, tdone
        inc (hl)
        ld hl, c_ticks
        call inc32
        ld a, (c_vbl)
        ld hl, tdone
        cp (hl)
        jr nz, work             ; rattrapage : la simulation ne perd jamais de tick
        call render
        jr main

; ---------------------------------------------------------------- interruption (H.TIMI)
; La presentation (page + R#18) est appliquee ici, dans le retour de balayage, VDP au repos.
isr:
        ld hl, c_vbl
        call inc32
        ld a, (pending)
        or a
        ret z
        out (99h), a
        ld a, 82h
        out (99h), a
        ld a, (p18)
        out (99h), a
        ld a, 92h
        out (99h), a
        xor a
        ld (pending), a
        ld hl, c_pres
        jp inc32

; ---------------------------------------------------------------- logique (1 tick)
tick:
        ld a, (NEWKEY8)
        cpl
        ld b, a
        bit 7, b
        jr z, t_nr
        xor a
        ld (face), a
        ld a, (rx)
        cp 128
        jr nc, t_sr
        add a, 2
        ld (rx), a
        jr t_nl
t_sr:   ld hl, scroll
        inc (hl)
        inc (hl)
        ld a, 1
        ld (sdir), a
        jr t_nl
t_nr:   bit 4, b
        jr z, t_nl
        ld a, 1
        ld (face), a
        ld a, (rx)
        cp 66
        jr c, t_sl
        sub 2
        ld (rx), a
        jr t_nl
t_sl:   ld hl, scroll
        dec (hl)
        dec (hl)
        ld a, 0FFh
        ld (sdir), a
t_nl:   ld a, (ry)
        cp GROUND
        jr nz, t_air
        ld a, b
        and 21h                 ; espace ou haut
        jr z, t_anim
        ld a, -8
        ld (vy), a
t_air:  ld a, (vy)
        ld c, a
        ld a, (ry)
        add a, c
        cp GROUND
        jr c, t_up
        ld a, GROUND
        ld (ry), a
        xor a
        ld (vy), a
        jr t_anim
t_up:   ld (ry), a
        ld hl, vy
        inc (hl)
t_anim: ld hl, animc
        inc (hl)
        ld a, (hl)
        rrca
        rrca
        rrca
        and 1
        ld (anim), a
        ld hl, e1x              ; ennemi 1 : patrouille 150..210
        ld a, (e1d)
        add a, (hl)
        ld (hl), a
        cp 150
        jr z, t_f1
        cp 210
        jr nz, t_e2
t_f1:   ld a, (e1d)
        neg
        ld (e1d), a
t_e2:   ld hl, e2x              ; ennemi 2 : patrouille 20..80
        ld a, (e2d)
        add a, (hl)
        ld (hl), a
        cp 20
        jr z, t_f2
        cp 80
        ret nz
t_f2:   ld a, (e2d)
        neg
        ld (e2d), a
        ret

; ---------------------------------------------------------------- rendu (1 presentation)
render:
r_wait: ld a, (pending)         ; la presentation precedente doit avoir ete appliquee au VBlank
        or a
        jr z, r_go
        ld hl, c_fwait
        call inc32
        jr r_wait
r_go:   call build_list
        call check_flip         ; bascule de page si S sort de la fenetre de la page affichee
        call build_strips       ; bandes de la page cachee
        call sprite_pass        ; restauration et dessin sur la page affichee
        call waitce             ; VDP au repos avant le VBlank
        call get_j
        sub 8
        and 0Fh
        ld (p18), a
        ld a, (dpg)
        or a
        ld a, 1Fh
        jr z, r_p0
        ld a, 3Fh
r_p0:   ld (pending), a
        ret

; liste des sprites (coordonnees ecran voulues)
build_list:
        ld ix, newl
        ld a, (rx)
        ld (ix + 0), a
        ld a, (ry)
        ld (ix + 1), a
        ld a, (face)
        add a, a
        ld b, a
        ld a, (anim)
        add a, b
        ld (ix + 2), a
        ld (ix + 3), 1
        ld a, (e1x)
        ld b, a
        ld a, (e1d)
        call mk_enemy
        ld (ix + 4), a
        ld (ix + 5), GROUND
        ld (ix + 6), c
        ld (ix + 7), b
        ld a, (e2x)
        ld b, a
        ld a, (e2d)
        call mk_enemy
        ld (ix + 8), a
        ld (ix + 9), GROUND
        ld (ix + 10), c
        ld (ix + 11), b
        ret

; B = x monde, A = direction -> A = x ecran, C = image, B = visible
mk_enemy:
        ld c, 4                 ; regarde a droite si d > 0
        bit 7, a
        jr z, mk_r
        ld c, 6
mk_r:   ld a, (anim)
        add a, c
        ld c, a
        ld a, (scroll)
        neg
        add a, b
        ld b, 0
        cp 239
        ret nc
        cp 2
        ret c
        inc b
        ret

; A = j = S - Wd de la page affichee (signe)
get_j:  ld a, (dpg)
        ld e, a
        ld d, 0
        ld hl, wd0
        add hl, de
        ld a, (scroll)
        sub (hl)
        ret

; A = origine de fenetre de la page cachee = Wd(page affichee) + 16 * hdir
hwin:   ld a, (dpg)
        ld e, a
        ld d, 0
        ld hl, wd0
        add hl, de
        ld a, (hl)
        ld e, a
        ld a, (hdir)
        cp 1
        ld a, e
        jr nz, hw_l
        add a, 16
        ret
hw_l:   sub 16
        ret

; bascule de page si j sort de 0..15 (au plus 2 fois)
check_flip:
        ld b, 2
cf_l:   push bc
        call get_j
        pop bc
        cp 16
        ret c                   ; 0..15 : rien a faire
        bit 7, a
        ld a, 1
        jr z, cf_do
        ld a, 0FFh
cf_do:  push bc
        call do_flip
        pop bc
        djnz cf_l
        ret

; A = direction (1 ou 0FFh) : termine la page cachee puis l'affiche
do_flip:
        ld (tmp), a
        ld hl, hdir
        cp (hl)
        jr z, df_ok
        ld (hl), a              ; page cachee mal orientee : on la reconstruit
        xor a
        ld (hk), a
df_ok:  ld a, (hk)
        cp 16
        jr nc, df_done
        call copy_strip
        jr df_ok
df_done:
        call hwin               ; A = origine de la page cachee
        push af
        ld a, (dpg)
        xor 1
        ld e, a
        ld d, 0
        ld hl, wd0
        add hl, de
        pop af
        ld (hl), a              ; wd[cachee] = origine
        ld a, (dpg)
        xor 1
        ld (dpg), a             ; la page cachee devient la page affichee
        ld a, (hdir)
        neg
        ld (hdir), a            ; l'ancienne page affichee vise le sens inverse...
        ld a, 16
        ld (hk), a              ; ...et elle est deja complete pour ce sens
        ret

; recopie la bande hk de la bande defilante dans la page cachee (16 x BH), hk++
copy_strip:
        call hwin               ; A = origine W de la page cachee
        ld c, a
        ld a, (hk)
        add a, a
        add a, a
        add a, a
        add a, a                ; 16 * hk
        ld d, a
        add a, c
        ld (cmd + 0), a        ; SX = W + 16 * hk (modulo 256)
        xor a
        ld (cmd + 1), a
        ld hl, 512 + BY0
        ld (cmd + 2), hl        ; SY
        ld a, d
        ld (cmd + 4), a         ; DX = 16 * hk
        xor a
        ld (cmd + 5), a
        ld a, (dpg)
        xor 1
        ld (cmd + 7), a        ; DY = 256 * page cachee + BY0
        ld a, BY0
        ld (cmd + 6), a
        ld hl, 16
        ld (cmd + 8), hl
        ld hl, BH
        ld (cmd + 10), hl
        ld hl, c_full
        call inc32
        ld a, 0D0h
        call do_cmd
        ld hl, hk
        inc (hl)
        ret

; recopie, dans la page cachee, les bandes necessaires au defilement courant
build_strips:
        ld a, (sdir)
        or a
        jr z, bs_go
        ld hl, hdir
        cp (hl)
        jr z, bs_go
        ld (hl), a              ; le sens a change : la page cachee vise l'autre cote
        xor a
        ld (hk), a
bs_go:  call get_j
        ld b, a
        ld a, (hdir)
        cp 1
        ld a, b
        jr z, bs_r
        ld c, a                 ; vers la gauche : besoin = 16 + MARG - j
        ld a, 16 + MARG
        sub c
        jr bs_n
bs_r:   add a, 1 + MARG         ; vers la droite : besoin = j + 1 + MARG
bs_n:   cp 17
        jr c, bs_lim
        ld a, 16
bs_lim: ld b, a
bs_l:   ld a, (hk)
        cp b
        ret nc
        push bc
        call copy_strip
        pop bc
        jr bs_l

; restauration des anciens rectangles puis dessin des sprites sur la page affichee
sprite_pass:
        ld a, (dpg)
        ld (curpg), a
        ld e, a
        ld d, 0
        ld hl, wd0
        add hl, de
        ld a, (hl)
        ld (wdcur), a
        call get_j
        sub 8
        ld (tmp), a             ; decalage page - ecran (signe, -8..7)
        ld a, (curpg)
        add a, a
        add a, a
        add a, a
        add a, a
        add a, oldr & 0FFh
        ld l, a
        ld h, oldr >> 8
        ld (optr), hl
        ld b, 3
sp_rl:  push bc
        ld hl, (optr)
        ld a, (hl)
        inc hl
        ld c, (hl)
        inc hl
        ld b, a
        ld a, (hl)
        inc hl
        ld (optr), hl
        or a
        call nz, restore
        pop bc
        djnz sp_rl
        ld a, (curpg)
        add a, a
        add a, a
        add a, a
        add a, a
        add a, oldr & 0FFh
        ld l, a
        ld h, oldr >> 8
        ld (optr), hl
        ld ix, newl
        ld b, 3
sp_dl:  push bc
        ld a, (tmp)
        bit 7, a
        jr nz, sp_neg
        ld c, a
        ld a, (ix + 0)
        add a, c
        jr c, sp_inv
        cp 241
        jr nc, sp_inv
        jr sp_ok
sp_neg: neg
        ld c, a
        ld a, (ix + 0)
        sub c
        jr c, sp_inv
sp_ok:  ld d, a                 ; x page
        ld a, (ix + 3)
        jr sp_st
sp_inv: ld d, 0
        xor a
sp_st:  ld e, a                 ; valide
        ld hl, (optr)
        ld (hl), d
        inc hl
        ld a, (ix + 1)
        ld (hl), a
        inc hl
        ld (hl), e
        inc hl
        ld (optr), hl
        ld a, e
        or a
        jr z, sp_nx
        ld hl, dscr
        ld (hl), d
        inc hl
        ld a, (ix + 1)
        ld (hl), a
        inc hl
        ld a, (ix + 2)
        ld (hl), a
        ld hl, dscr
        call draw_spr
sp_nx:  ld de, 4
        add ix, de
        pop bc
        djnz sp_dl
        ret

; HL = Y destination : copie de la page 2 entiere (init)
copy_page:
        ld (cmd + 6), hl
        ld hl, 0
        ld (cmd + 0), hl
        ld (cmd + 4), hl
        ld hl, 512
        ld (cmd + 2), hl
        ld hl, 256
        ld (cmd + 8), hl
        ld hl, 192
        ld (cmd + 10), hl
        ld a, 0D0h
        jp do_cmd

; B = x page, C = y : restaure 18x32 depuis le decor (origine de fenetre wdcur, bouclage du monde)
restore:
        push bc
        ld hl, c_rest
        call inc32
        pop bc
        ld a, c
        ld (cmd + 2), a
        ld (cmd + 6), a
        ld a, 2
        ld (cmd + 3), a
        ld a, (curpg)
        ld (cmd + 7), a
        ld hl, 32
        ld (cmd + 10), hl
        ld a, b
        and 0FEh
        ld (cmd + 4), a         ; DX
        xor a
        ld (cmd + 5), a
        ld (cmd + 9), a
        ld (cmd + 1), a
        ld a, (wdcur)
        add a, b
        and 0FEh
        ld (cmd + 0), a         ; SX
        cp 256 - 18 + 1
        jr nc, rs_split
        ld a, 18
        ld (cmd + 8), a
        ld a, 0D0h
        jp do_cmd
rs_split:
        ld c, a                 ; w1 = 256 - sx
        xor a
        sub c
        ld (cmd + 8), a
        ld b, a
        push bc
        ld a, 0D0h
        call do_cmd
        pop bc
        ld a, (cmd + 4)
        add a, b
        ld (cmd + 4), a
        ld a, 18
        sub b
        ld (cmd + 8), a
        xor a
        ld (cmd + 0), a
        ld a, 0D0h
        jp do_cmd

; HL -> entree (x page, y, image) : LMMM transparent 16x32
draw_spr:
        ld a, (hl)
        ld (cmd + 4), a
        inc hl
        ld a, (hl)
        ld (cmd + 6), a
        inc hl
        ld a, (hl)
        add a, a
        add a, a
        add a, a
        add a, a
        ld (cmd + 0), a
        xor a
        ld (cmd + 1), a
        ld (cmd + 5), a
        ld (cmd + 9), a
        ld (cmd + 11), a
        ld (cmd + 2), a
        ld a, 3
        ld (cmd + 3), a         ; SY = 768
        ld a, (curpg)
        ld (cmd + 7), a
        ld a, 16
        ld (cmd + 8), a
        ld a, 32
        ld (cmd + 10), a
        ld a, 98h               ; LMMM + TIMP
        jp do_cmd

; A = code commande : envoie R#32..R#46 depuis cmd
do_cmd:
        ld (cmd + 14), a
        xor a
        ld (cmd + 12), a
        ld (cmd + 13), a
        call waitce
        di
        ld a, 32
        out (99h), a
        ld a, 91h
        out (99h), a
        ld hl, cmd
        ld bc, 0F9Bh
        otir
        ei
        ret

waitce:
        di
        ld a, 2
        out (99h), a
        ld a, 8Fh
        out (99h), a
        in a, (99h)
        ld b, a
        xor a
        out (99h), a
        ld a, 8Fh
        out (99h), a
        ei
        rr b
        ret nc
        ld hl, c_vwait
        call inc32
        jr waitce

; ---------------------------------------------------------------- utilitaires
wrreg:  out (99h), a
        ld a, c
        or 80h
        out (99h), a
        ret

; A = R#14, HL = adresse 14 bits (ecriture)
setaddr:
        out (99h), a
        ld a, 8Eh
        out (99h), a
        ld a, l
        out (99h), a
        ld a, h
        and 3Fh
        or 40h
        out (99h), a
        ret

wrvram: ld a, (hl)
        out (98h), a
        inc hl
        dec de
        ld a, d
        or e
        jr nz, wrvram
        ret

inc32:  inc (hl)
        ret nz
        inc hl
        inc (hl)
        ret nz
        inc hl
        inc (hl)
        ret nz
        inc hl
        inc (hl)
        ret

pal:    binary "demo_pal.bin"
sheet:  binary "demo_sheet.bin"
bg:     binary "demo_bg.bin"
