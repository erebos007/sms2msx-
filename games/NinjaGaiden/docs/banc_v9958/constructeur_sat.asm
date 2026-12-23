; Constructeur de table d'attributs, chemin rapide (objet entierement a l'ecran)
; Un objet = pose precompilee : nb_plans, puis par plan : dy, dx, motif_relatif, couleur_CC
; Entrees par objet (liste OBJL, 6 octets) : ptr pose (2), Y ecran, X ecran, base motifs, 0
  DEVICE NOSLOT64K
SATSH equ $C100          ; copie RAM, 32 x 4
COLSH equ $C200          ; couleur courante de chaque emplacement
DIRTY equ $C220          ; 1 = colonne de couleurs a reecrire
  org $4000
build:
  ld ix,objl
  ld de,SATSH
  ld b,32                ; emplacements restants
.obj:
  ld l,(ix+0)
  ld h,(ix+1)
  ld a,h
  or a
  jr z,.fin
  ld a,(hl)              ; nombre de plans
  inc hl
  cp b
  jr z,.ok
  jr nc,.suiv            ; pas la place : objet entier refuse
.ok:
  ld c,a                 ; plans a emettre
  ld a,b
  sub c
  ld b,a
.plan:
  ld a,(vscroll)
  add a,(ix+2)
  add a,(hl)             ; Y + dy + R#23
  cp 216
  jr nz,.y
  inc a                  ; 216 couperait la table : 1 ligne plus bas
.y:
  ld (de),a
  inc hl
  inc e
  ld a,(ix+3)
  add a,(hl)
  ld (de),a
  inc hl
  inc e
  ld a,(ix+4)
  add a,(hl)
  ld (de),a
  inc hl
  inc e
  ; couleur de l'emplacement n = E/4
  push bc
  ld b,(hl)
  inc hl
  push hl
  ld a,e
  rrca
  rrca
  and 31
  ld l,a
  ld h,COLSH>>8
  ld a,(hl)
  cp b
  jr z,.same
  ld (hl),b
  set 5,l
  ld (hl),1
.same:
  pop hl
  pop bc
  inc e
  dec c
  jp nz,.plan
.suiv:
  push de
  ld de,6
  add ix,de
  pop de
  jr .obj
.fin:
  ld a,b
  or a
  jr z,.r
  ld a,216
  ld (de),a
.r:
  halt
vscroll: db 0
objl:
  DUP 4
  dw pose
  db 80,100,0,0
  EDUP
  dw 0
pose: db 7
  db 0,0,0,1, 0,0,4,$42, 0,0,8,$44, 0,16,12,1, 0,16,16,$42, 16,0,20,1, 16,0,24,$42
  ds $8000-$
  SAVEBIN "sat.bin",$4000,$1000
