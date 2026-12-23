; tuile SMS 32 octets (4 plans entrelaces) -> 32 octets SCREEN 5, avec permutation de palette
  DEVICE NOSLOT64K
  org $4000
; TAB : 4 tables de 256 octets alignees ; TAB[j][b] = bits (7-2j) et (6-2j) de b en positions 4 et 0
; PERM : 256 octets, remappe deux indices a la fois
TAB  equ $8000
PERM equ $8400
conv: ld hl,$C000
  ld c,$98
  ld b,8
row: push bc
  ld e,(hl)       ; p0
  inc hl
  ld d,(hl)       ; p1
  inc hl
  ld c,(hl)       ; p2
  inc hl
  ld a,(hl)       ; p3
  inc hl
  push hl
  ld b,a
JJ=0
  DUP 4
  ld h,(TAB>>8)+JJ
  ld l,b
  ld a,(hl)
  add a,a
  ld l,c
  or (hl)
  add a,a
  ld l,d
  or (hl)
  add a,a
  ld l,e
  or (hl)
  ld h,PERM>>8
  ld l,a
  ld a,(hl)
  out ($98),a
JJ=JJ+1
  EDUP
  pop hl
  pop bc
  dec b
  jp nz,row
  halt
  ds $4400-$
raw: ld hl,$C000
  ld c,$98
  DUP 32
  outi
  EDUP
  halt
  SAVEBIN "conv.bin",$4000,$1000
