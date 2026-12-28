; Trois boucles du code SMS, reecrites pour prendre moins de temps : meme RAM du jeu a la sortie. penguin.py met chaque
; morceau dans la banque 0, a la place des routines « de » jusqu'a l'etiquette « a », sans deplacer la suite.

;; de Sprites_Build a Object_AddSprites
Sprites_Build:
    ld a,($EFD5)                   ; SCENE : 0 = niveau, le moteur ne veut que la liste des objets
    or a
    jp z,msx_objets
    xor a                          ; ecran fixe : comme sur SMS
    ld (ram_SpriteCount),a
    ld a,(ram_SpriteOrder)
    cpl
    ld (ram_SpriteOrder),a
    ld iy,ram_Penguin
    ld de,$0040
    or a
    jr z,bsb_1
    ld iy,ram_C940
    ld de,$FFC0
bsb_1:
    ld b,$16
bsb_2:
    push bc
    ld a,(iy+2)
    or a
    push de
    call nz,Object_AddSprites
    pop de
    add iy,de
    pop bc
    djnz bsb_2
    ld a,(ram_SpriteCount)
    ld e,a
    ld d,$00
    ld hl,ram_SpriteY
    add hl,de
    ld (hl),$D0
    ret

;; de Tile_AtPointRaw a NameTable_AddrXY
Tile_AtPointRaw:
    call NameTable_AddrXY
    ld d,h
    ld e,l
    inc de
    ld a,h
    cp $3F
    jr nc,btp_2                    ; sous la table de noms : 0, comme msx_lit
    add a,$B0                      ; NOMS = $E800
    ld d,a
    ld a,(de)
    ld d,h
    and $F0
    cp $E0
    ret nz
    jr btp_1

;; de NameTable_AddrXY a Object_ProbeFeet
NameTable_AddrXY:
    ld a,(ram_ScrollY)
    add a,c
    jr c,bna_1
    cp $E0
    jr c,bna_2
bna_1:
    add a,$20
bna_2:
    and $F8
    ld l,a
    ld h,$07
    add hl,hl
    add hl,hl
    add hl,hl                      ; $3800 + 64 x rangee
    ld a,b
    and $F8
    rrca
    rrca
    or l
    ld l,a
    ret
btp_1:
    ld (ram_C2A6),a
    ld a,(ram_BgAnimFrame)
    or a
    ld a,$E0
    ret z
btp_2:
    xor a
    ret

;; de Objects_Update a Collide_Boxes
Objects_Update:
    ld a,(ram_ObjIndex)
    ld c,a
    rrca
    rrca
    ld l,a
    and $3F
    add a,$C4
    ld h,a
    ld a,l
    and $C0
    inc a
    ld l,a                         ; HL = etat de l'objet C : $C401 + 64 x C
    ld a,19
    sub c
    ld b,a
    ld de,$0040
bou_1:
    ld a,(hl)
    or a
    jr nz,bou_3
bou_2:
    add hl,de
    inc c
    djnz bou_1
    xor a
    ld hl,ram_ObjIndex
    ld (hl),a
    ret
bou_3:
    ld e,a
    ld a,(ram_C2AA)
    or a
    jr z,bou_4
    dec l
    ld a,(hl)
    inc l
    cp $0F
    jr c,bou_5
    cp $13
    jr c,bou_4
bou_5:
    ld e,$40
    jr bou_2
bou_4:
    ld a,c
    ld (ram_ObjIndex),a
    dec l
    push hl
    pop iy
    ld hl,bou_6
    push hl
    ld hl,$1B5C
    add hl,de
    add hl,de
    ld a,(hl)
    inc hl
    ld h,(hl)
    ld l,a
    jp (hl)
bou_6:
    ld hl,ram_ObjIndex
    inc (hl)
    ld a,(hl)
    sub $13
    jr nz,Objects_Update
    ld (hl),a
    ret
