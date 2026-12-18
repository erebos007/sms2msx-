; Demo moteur MSX2 (SCREEN 5) : decor foret du stage 1, Ryu controle au clavier, 2 ennemis.
; But : mesurer si la cadence est limitee par le CPU, le VDP ou la "glue", sans le moteur du port.
; Pages : 0/1 affichage (double tampon), 2 decor source (256x192, monde de 256 px qui boucle),
; 3 planche de sprites (8 images 16x32 en y=768).
; Simulation : 1 tick par VBlank (rattrapage si le rendu est lent). Presentation : bascule de
; page faite dans l'interruption, donc toujours dans le retour de balayage.
; Rendu : defilement change -> recopie du decor (2 HMMM de 256x176) ; sinon restauration des
; seuls rectangles de sprites (HMMM 18x32) ; puis sprites en LMMM transparent.
; Compteurs 32 bits en $C000.. lus par tools/demo_probe.tcl.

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
pscroll equ 0C030h      ; 2 octets (page 0, page 1)
oldr    equ 0C040h      ; page p : oldr + 16*p, 3 entrees (x, y, valide)
newl    equ 0C060h      ; 3 entrees (x, y, image, valide)
cmd     equ 0C070h      ; SX SY DX DY NX NY CLR ARG CMD
ready   equ 0C0FFh

GROUND  equ 144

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
        xor a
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
        ld (pscroll), a
        ld (pscroll + 1), a
        ld (e1d), a
        ld a, 0FFh
        ld (e2d), a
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
isr:
        ld hl, c_vbl
        call inc32
        ld a, (pending)
        or a
        ret z
        out (99h), a
        ld a, 82h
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
r_wait: ld a, (pending)         ; la page arriere ne doit plus etre affichee
        or a
        jr z, r_go
        ld hl, c_fwait
        call inc32
        jr r_wait
r_go:   ld a, (backp)
        ld (curpg), a
        ; liste des sprites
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
        ; decor
        ld a, (curpg)
        ld e, a
        ld d, 0
        ld hl, pscroll
        add hl, de
        ld a, (scroll)
        cp (hl)
        jr z, r_rest
        ld (hl), a
        call full_copy
        jr r_draw
r_rest: ld a, (curpg)           ; restauration des anciens rectangles
        add a, a
        add a, a
        add a, a
        add a, a
        add a, oldr & 0FFh
        ld l, a
        ld h, oldr >> 8
        ld b, 3
r_rl:   push bc
        push hl
        ld a, (hl)
        inc hl
        ld c, (hl)
        inc hl
        ld b, a
        ld a, (hl)
        or a
        call nz, restore
        pop hl
        inc hl
        inc hl
        inc hl
        pop bc
        djnz r_rl
r_draw: ld a, (curpg)           ; sprites + memorisation des rectangles
        add a, a
        add a, a
        add a, a
        add a, a
        add a, oldr & 0FFh
        ld e, a
        ld d, oldr >> 8
        ld hl, newl
        ld b, 3
r_dl:   push bc
        push hl
        ld a, (hl)
        ld (de), a
        inc de
        inc hl
        ld a, (hl)
        ld (de), a
        inc de
        inc hl
        inc hl
        ld a, (hl)
        ld (de), a
        inc de
        pop hl
        push hl
        push de
        or a
        call nz, draw_spr
        pop de
        pop hl
        ld bc, 4
        add hl, bc
        pop bc
        djnz r_dl
        call waitce             ; image complete avant la bascule
        ld a, (curpg)
        or a
        ld a, 1Fh
        jr z, r_p0
        ld a, 3Fh
r_p0:   ld (pending), a
        ld a, (curpg)
        xor 1
        ld (backp), a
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

; recopie du terrain (lignes 16..191) avec le defilement A
full_copy:
        push af
        ld hl, c_full
        call inc32
        pop af
        ld e, a
        ld d, 0
        ld (cmd + 0), de        ; SX = s
        ld hl, 528
        ld (cmd + 2), hl
        ld hl, 0
        ld (cmd + 4), hl        ; DX = 0
        call dy16
        ld hl, 256
        or a
        sbc hl, de
        ld (cmd + 8), hl        ; NX = 256 - s
        ld hl, 176
        ld (cmd + 10), hl
        push de
        ld a, 0D0h
        call do_cmd
        pop de
        ld a, e
        or a
        ret z
        ld (cmd + 8), de        ; NX = s
        ld hl, 256
        or a
        sbc hl, de
        ld (cmd + 4), hl        ; DX = 256 - s
        ld hl, 0
        ld (cmd + 0), hl
        ld a, 0D0h
        jp do_cmd

dy16:   ld a, (curpg)           ; DY = 256*page + 16
        ld (cmd + 7), a
        ld a, 16
        ld (cmd + 6), a
        ret

; B = x, C = y : restaure 18x32 depuis le decor (avec bouclage du monde)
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
        ld a, (scroll)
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

; HL -> entree (x, y, image) : LMMM transparent 16x32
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
