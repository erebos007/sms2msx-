; v14 : envois de motifs de tuiles differes.
; Code copie en RAM $EE40 au demarrage (depuis la banque 51, $AB00) ; file d'attente de 32 entrees de 5 octets en $EF60 (jusqu'a $EFFF).
; Le jeu SMS envoie une tuile (msx_outi32, chemin rapide) : au lieu de convertir tout de suite (environ 3 300 cycles), on note (adresse SMS de la tuile,
; pointeur source en ROM, banque courante) et on rend la main (environ 400 cycles). La conversion (sh_try v9, $034A) est faite plus tard, une tuile par
; tour de la boucle d'attente d'image (msx_wfc), interruptions coupees, hors des fenetres ou le moteur lit les stocks de tuiles (L_EBC9).
; Lissage (run 9 : 7 vidages forces a 32 = 2 images sans IRQ et un tick de 3-4 images) : quand la file contient 16 tuiles ou plus, wfc_step en convertit deux
; par tour au lieu d'une ; le vidage force a 32 reste la securite.
; Ordre : toute ecriture de motif immediate (file pleine, source non eligible, conv_row) vide d'abord la file.
; L'activation des cellules sales (mark_tdirty) se fait au moment de la conversion, pas de l'envoi, pour que les cellules soient redessinees avec le contenu final.
; Les equates des etiquettes de l'etage 2 (mark_tdirty, calc_off, msx_bank_a, L_E114, L_E003, L_EBDD, L_EBC9, L_EBCA, L_EA0C) sont ajoutes en tete par apply_v14.py.
V_ADDR   equ $F003
OB_SRC   equ $F0F0
OB_N     equ $F0F2
QCNT     equ $ED10
QHEAD    equ $ED11
DEFER    equ $ED12
TF_ADDR  equ $ED13
TF_OLD   equ $ED15
TF_SRC   equ $ED16
TF_BANK  equ $ED18
QBUF     equ $EF60
SH_TRY2  equ $034A
    org $EE40

; remplace sh_try ($E013) : enfile la tuile si mt_defer l'a acceptee, sinon conversion immediate
tile_sh:
    ld a,(DEFER)
    or a
    jp z,SH_TRY2
    xor a
    ld (DEFER),a
    ld a,(QHEAD)
    ld hl,QCNT
    add a,(hl)
    and 31
    ld e,a
    add a,a
    add a,a
    add a,e
    ld e,a
    ld d,0
    ld hl,QBUF
    add hl,de
    ex de,hl
    ld hl,(V_ADDR)
    ld a,l
    ld (de),a
    inc de
    ld a,h
    ld (de),a
    inc de
    ld hl,(OB_SRC)
    ld a,l
    ld (de),a
    inc de
    ld a,h
    ld (de),a
    inc de
    ld a,(L_E114)
    ld (de),a
    ld hl,QCNT
    inc (hl)
    ld hl,(OB_SRC)
    ld de,32
    add hl,de
    ld (OB_SRC),hl
    xor a
    ld (OB_N),a
    ret

; remplace `call mark_tdirty` de msx_outi32 (chemin rapide) : HL = (V_ADDR)
mt_defer:
    ld a,(QCNT)
    cp 32
    jr nc,md_no
    push hl
    ld hl,(OB_SRC)
    ld a,l
    and 3
    jr nz,md_x
    ld a,h
    sub $80
    cp $40
    jr nc,md_x
    ld a,(L_E114)
    ld e,a
    ld d,0
    ld hl,L_E003
    add hl,de
    ld a,(hl)
    or a
    jr z,md_x
    pop hl
    ld a,1
    ld (DEFER),a
    ret
md_x:
    pop hl
md_no:
    xor a
    ld (DEFER),a
    push hl
    call tf_all
    pop hl
    jp mark_tdirty

; remplace `call mark_tdirty` de conv_row : vide la file d'abord (tf_all rend la main tout de suite si la file est vide)
mt_flush:
    push hl
    call tf_all
    pop hl
    jp mark_tdirty

; remplace `call L_EA0C` de msx_wfc : une tuile (deux si la file en contient 16 ou plus) puis le moteur
wfc_step:
    push hl
    call tf1
    ld a,(QCNT)
    cp 16
    call nc,tf1
    pop hl
    jp L_EA0C

tf_all:
    ld a,(QCNT)
    or a
    ret z
    ld a,(L_EBC9)
    or a
    call nz,L_EBCA
    call tf1
    jr tf_all

; convertit la plus ancienne tuile de la file (rien si file vide ou instantane du moteur en cours)
tf1:
    ld a,(QCNT)
    or a
    ret z
    ld a,(L_EBC9)
    or a
    ret nz
    call L_EBDD
    push af
    di
    ld hl,(OB_SRC)
    ld (TF_SRC),hl
    ld a,(QHEAD)
    ld e,a
    add a,a
    add a,a
    add a,e
    ld e,a
    ld d,0
    ld hl,QBUF
    add hl,de
    ld e,(hl)
    inc hl
    ld d,(hl)
    inc hl
    ld c,(hl)
    inc hl
    ld b,(hl)
    inc hl
    ld a,(hl)
    ld (TF_BANK),a
    ld (TF_ADDR),de
    ld (OB_SRC),bc
    ld a,(QHEAD)
    inc a
    and 31
    ld (QHEAD),a
    ld hl,QCNT
    dec (hl)
    ld a,(L_E114)
    ld (TF_OLD),a
    ld a,(TF_BANK)
    ld (L_E114),a
    ld hl,(TF_ADDR)
    inc hl
    inc hl
    inc hl
    call calc_off
    call SH_TRY2
    ld a,(TF_OLD)
    call msx_bank_a
    ld hl,(TF_ADDR)
    call mark_tdirty
    ld hl,(TF_SRC)
    ld (OB_SRC),hl
    pop af
    ret po
    ei
    ret
