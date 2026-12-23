  DEVICE NOSLOT64K
  org $4000
  db "AB"
  dw start,0,0,0,0,0,0
  MACRO WR r,v
  ld a,v
  out ($99),a
  ld a,128+r
  out ($99),a
  ENDM
  MACRO MARK n
  ld a,n
  out ($2F),a
  ENDM
start: di
  ld sp,$F000
  ld a,5
  call $5F          ; CHGMOD
  di
  WR 9,$82-$80+0    ; 50 Hz, 192 lignes (NT=1)
  WR 1,$42          ; affichage, IRQ coupees, sprites 16x16
  WR 8,$08          ; sprites actives, TP=0
  WR 2,$1F          ; page 0
  WR 5,$EF          ; SAT $7600 (page 0 => page 0 ligne 236)
  WR 11,$03         ; -> page 3 : $1F600 => R11=3,R5=$EF
  WR 6,$3E          ; motifs $1F000
  WR 15,2
  WR 7,0
; palette : index i -> couleur distincte
  WR 16,0
  ld hl,pal
  ld bc,$209A
  otir
; page 0 : motif decodable
  WR 14,0
  xor a
  out ($99),a
  ld a,$40
  out ($99),a
  ld d,0            ; y
fy: ld e,0          ; x/2
fx: bit 0,d
  jr nz,.odd
  ld a,e            ; pixels x&15 : pair = (2e)&15, impair = +1
  add a,a
  and 15
  ld c,a
  rlca
  rlca
  rlca
  rlca
  or c
  inc a
  jr .o
.odd: ld a,e
  rrca
  rrca
  rrca
  and 15
  ld c,a
  rlca
  rlca
  rlca
  rlca
  or c
.o: out ($98),a
  inc e
  bit 7,e
  jr z,fx
  inc d
  jr nz,fy
; sprites : 32 sprites tous affiches (8 par ligne), couleurs a zero sauf test
  call sprinit
; --- mesures
  ld b,3
mloop: push bc
  call vsync
  MARK 1
  call col8x8       ; 22 HMMM 8x8, attente CE avant chaque
  MARK 2
  call wce
  MARK 3
  call vsync
  MARK 4
  call col8x16      ; 11 HMMM 8x16
  MARK 5
  call wce
  MARK 6
  call vsync
  MARK 7
  call col1         ; 1 HMMM 8x176
  MARK 8
  call wce
  MARK 9
  call vsync
  MARK 10
  call colcpu       ; 4 octets x 176 lignes par le CPU
  MARK 11
  call vsync
  MARK 12
  call lmmm1        ; LMMM 8x176
  call wce
  MARK 13
  call vsync
  MARK 14
  call satup        ; 128 octets
  MARK 15
  call patup        ; 1024 octets OUTI deroules
  MARK 16
  call vsync
  MARK 17
  call pathm        ; 32 HMMM 64x1
  call wce
  MARK 18
  call vsync
  MARK 19
  ld b,22
.o: push bc
  call onecell
  pop bc
  djnz .o
  MARK 20
  pop bc
  dec b
  jp nz,mloop
; --- scene visuelle
  call scene
  MARK 99
  ld de,0           ; scroll
vl: ld a,(scr)
  ld c,a
  add a,7
  rrca
  rrca
  rrca
  and 31
  ld (rr),a
  ld a,c
  neg
  and 7
  ld (rr+1),a
; attendre VBlank -> scroll HUD = 0
.w1: in a,($99)
  and $40
  jr z,.w1
  WR 26,0
  WR 27,0
  WR 19,14
  WR 15,1
  in a,($99)
.w2: in a,($99)
  rrca
  jr nc,.w2         ; FH ligne 14
  WR 15,2
  WR 17,26
  ld hl,rr
  ld bc,$029B
.h0: in a,($99)
  and $20
  jr nz,.h0         ; sortir du HBlank courant
.h1: in a,($99)
  and $20
  jr z,.h1          ; debut HBlank fin ligne 15
  outi
  outi
  ld hl,cnt
  inc (hl)
  ld a,(hl)
  cp 25
  jr nz,vl
  ld (hl),0
  ld a,(scr)
  add a,37
  ld (scr),a
  jp vl
scr equ $E000
cnt equ $E001
rr  equ $E002
sat equ $E100
vsync:
.a: in a,($99)
  and $40
  jr nz,.a
.b: in a,($99)
  and $40
  jr z,.b
.c: in a,($99)
  and $40
  jr nz,.c
  ld bc,600         ; ~4 ms de garde (bordure haute)
.d: dec bc
  ld a,b
  or c
  jr nz,.d
  ret
wce: in a,($99)
  rrca
  jr c,wce
  ret
onecell:            ; cellule isolee 8x8 lancee + attendue
  ld hl,cmd0
  call go
  jr wce
go: WR 17,32
  ld bc,$0F9B
  otir
  ret
; colonne 22 cellules : liste preparee en RAM de 22 x (SX,SY) ; ecrit seulement ce qui change
col8x8:
  ld hl,cmd0
  call go
  ld b,21
  ld hl,lst
  ld d,24
.l: 
.w: in a,($99)
  rrca
  jr c,.w
  WR 17,32
  ld c,$9B
  outi              ; SX
  xor a
  out ($9B),a
  outi              ; SY
  ld a,1
  out ($9B),a       ; page 1
  inc b
  inc b
  WR 17,38
  ld a,d            ; DY
  out ($9B),a
  add a,8
  ld d,a
  WR 17,42
  ld a,8            ; NY
  out ($9B),a
  WR 46,$D0
  djnz .l
  ret
col8x16:
  ld hl,cmd16
  call go
  ld b,10
  ld hl,lst
  ld d,32
.l:
.w: in a,($99)
  rrca
  jr c,.w
  WR 17,32
  ld c,$9B
  outi
  xor a
  out ($9B),a
  outi
  ld a,1
  out ($9B),a
  inc b
  inc b
  WR 17,38
  ld a,d
  out ($9B),a
  add a,16
  ld d,a
  WR 17,42
  ld a,16
  out ($9B),a
  WR 46,$D0
  djnz .l
  ret
col1: ld hl,cmd176
  jp go
lmmm1: ld hl,cmdl
  jp go
; CPU : 176 lignes x 4 octets, page 2 (R14=4+), adresse +128 par ligne
colcpu:
  ld hl,$4000+16*128+60
  ld de,128
  ld ix,0
  WR 14,4
  exx
  ld hl,$4000
  exx
  ld b,176
  ld c,$99
.l: out (c),l
  out (c),h
  exx
  ld c,$98
  outi
  outi
  outi
  outi
  exx
  add hl,de
  bit 7,h
  jr z,.n
  res 7,h
  set 6,h
  WR 14,5
.n: djnz .l
  ret
satup: WR 14,7
  xor a
  out ($99),a
  ld a,$76
  out ($99),a
  ld hl,sat
  ld c,$98
  DUP 128
  outi
  EDUP
  ret
patup: WR 14,7
  xor a
  out ($99),a
  ld a,$70
  out ($99),a
  ld hl,zeros
  ld a,8
  ld c,$98
.l:
  DUP 128
  outi
  EDUP
  dec a
  jp nz,.l
  ret
pathm: ld b,32
  ld d,0
.l: push bc
  call wce
  WR 17,32
  ld hl,cmdp
  ld bc,$0F9B
  otir
  pop bc
  djnz .l
  ret
sprinit:
  WR 14,7           ; couleurs $1F400
  xor a
  out ($99),a
  ld a,$74
  out ($99),a
  ld bc,512
.c: xor a
  out ($98),a
  dec bc
  ld a,b
  or c
  jr nz,.c
  ld hl,sat
  ld b,32
  ld c,0
.s: ld a,c
  and $F8
  add a,a
  add a,40
  ld (hl),a
  inc hl
  ld a,c
  and 7
  add a,a
  add a,a
  add a,a
  add a,a
  add a,a
  ld (hl),a
  inc hl
  ld (hl),0
  inc hl
  ld (hl),0
  inc hl
  inc c
  djnz .s
  jp satup
; scene : objet a 4 plans (indices 1..15), MSK actif
scene:
  WR 25,$02         ; MSK=1 SP2=0
  WR 14,7
  xor a
  out ($99),a
  ld a,$74
  out ($99),a
  ld hl,cols
  ld e,4
.p: ld b,16
.q: ld a,(hl)
  out ($98),a
  djnz .q
  inc hl
  dec e
  jr nz,.p
  ld a,0
  out ($99),a
  ld a,$70
  out ($99),a
  ld hl,plans
  ld bc,128*256+$98
  otir
  WR 14,7
  xor a
  out ($99),a
  ld a,$76
  out ($99),a
  ld hl,satv
  ld bc,17*256+$98
  otir
  ret
cols: db $01,$42,$44,$48     ; plan 0 CC=0, les autres CC=1
plans:
  DUP 8
  db $55
  EDUP
  DUP 8
  db $55
  EDUP
  DUP 8
  db $55
  EDUP
  DUP 8
  db $55
  EDUP
  DUP 16
  db $33
  EDUP
  DUP 16
  db $33
  EDUP
  DUP 16
  db $0F
  EDUP
  DUP 16
  db $0F
  EDUP
  DUP 16
  db $00
  EDUP
  DUP 16
  db $FF
  EDUP
satv: db 99,100,0,0, 99,100,4,0, 99,100,8,0, 99,100,12,0, 216
pal:
NN=0
  DUP 16
  db ((NN&7)<<4)|((NN>>3)*7)
  db (NN*3)&7
NN=NN+1
  EDUP
;        SX   SY    DX   DY    NX  NY   CLR ARG CMD
cmd0:  dw 16, 256+8, 248, 512+16, 8, 8
  db 0,0,$D0
cmd16: dw 16, 256+16, 248, 512+16, 8, 16
  db 0,0,$D0
cmd176: dw 16, 256+16, 248, 512+16, 8, 176
  db 0,0,$D0
cmdl:  dw 16, 256+16, 248, 512+16, 8, 176
  db 0,0,$98
cmdp:  dw 0, 256+16, 64, 512+200, 64, 1
  db 0,0,$D0
lst:
NN=0
  DUP 24
  db (NN*40)&$F8,(NN*56)&$F8
NN=NN+1
  EDUP
zeros equ $
  ds $C000-$
  SAVEBIN "t.rom",$4000,$8000
