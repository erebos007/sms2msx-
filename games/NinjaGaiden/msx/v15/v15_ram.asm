; v15 : blocs d'animation de tuiles non alignes (ou sans miroir) servis par une zone miroir dediee.
; Code copie en RAM $ED20 au demarrage (depuis la banque 51, $AD00), table d'alias a la suite (ajoutee par apply_v15.py).
; Equates L_E114, tile_sh, mt_defer et md_room ajoutes en tete par apply_v15.py (tile_sh, mt_defer et md_room = code RAM v14 en $EE40).
; Contrat : l'adresse source du jeu (OB_SRC) et la banque du jeu (L_E114) ne changent pas. Pour une tuile couverte par la table,
; la file differee de la v14 recoit l'adresse miroir (AL_SRC) et la banque pseudo AL_PB, dont l'entree de L_E003 designe la zone miroir.
; File pleine : md_room convertit la plus ancienne tuile (au lieu de vider toute la file par le chemin v14), puis la tuile est enfilee.
OB_SRC   equ $F0F0
QCNT     equ $ED10
DEFER    equ $ED12
AL_SRC   equ $ED19
AL_PB    equ 1
    org $ED20

; remplace `call mt_defer` de msx_outi32 : HL = (V_ADDR). Alias trouve : DEFER = 2 (apres md_room si la file est pleine) ; sinon comportement v14.
mt_defer2:
    push hl
    call al_find
    pop hl
    jp nc,mt_defer
    ld a,(QCNT)
    cp 32
    call nc,md_room
    ld a,2
    ld (DEFER),a
    ret

; remplace le saut de $E013 : DEFER = 2 -> enfile (AL_SRC, banque AL_PB) via tile_sh, puis rend a OB_SRC la valeur du jeu + 32
tile_sh2:
    ld a,(DEFER)
    cp 2
    jp nz,tile_sh
    ld hl,(OB_SRC)
    push hl
    ld a,(L_E114)
    push af
    ld hl,(AL_SRC)
    ld (OB_SRC),hl
    ld a,AL_PB
    ld (L_E114),a
    ld a,1
    ld (DEFER),a
    call tile_sh
    pop af
    ld (L_E114),a
    pop hl
    ld de,32
    add hl,de
    ld (OB_SRC),hl
    xor a
    ret

; Entree : (OB_SRC) = source du jeu, (L_E114) = banque du jeu. Sortie : C = 1 et AL_SRC = adresse miroir si la tuile est couverte.
; Entrees de 7 octets : banque, debut, ecart maximal (dernier debut de tuile - debut), delta ; octet $FF = fin.
al_find:
    ld de,(OB_SRC)
    ld hl,AL_TAB
alf_l:
    ld a,(hl)
    cp $FF
    jr z,alf_no
    ld a,(L_E114)
    cp (hl)
    jr z,alf_chk
    ld bc,7
alf_adv:
    add hl,bc
    jr alf_l
alf_chk:
    inc hl
    ld a,e
    sub (hl)
    ld c,a
    inc hl
    ld a,d
    sbc a,(hl)
    ld b,a
    jr c,alf_n1
    inc hl
    ld a,(hl)
    sub c
    inc hl
    ld a,(hl)
    sbc a,b
    jr c,alf_n2
    ld a,c
    and 3
    jr nz,alf_n2
    inc hl
    ld a,(hl)
    inc hl
    ld h,(hl)
    ld l,a
    add hl,de
    ld (AL_SRC),hl
    scf
    ret
alf_n1:
    ld bc,5
    jr alf_adv
alf_n2:
    ld bc,3
    jr alf_adv
alf_no:
    or a
    ret
