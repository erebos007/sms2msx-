  DEVICE NOSLOT64K
; --- RAM du jeu (adresses SMS inchangees)
COLBUF  equ $C600        ; 22 mots de noms
COLADR  equ $C6CA        ; adresse VRAM SMS de la colonne
COLFLG  equ $C6CC
PHASE   equ $C6D9        ; 0,2 : tuiles de sprites ; 1 : decor anime ; 3 : palette
; --- RAM ajoutee
NAMES   equ $E800        ; table de noms, 1 792 octets, aligne sur 2 Ko
COLLST  equ $E700        ; 22 couples (SX,SY)
COLN    equ $E740
COLX    equ $E741
COLY    equ $E742
CELLS   equ $8000        ; ROM : nom SMS (12 bits) -> SX,SY ; 8 Ko par acte
B_CELLS equ 5
  org $4000
COMMIT_COL:
        ld   hl,COLFLG
        ld   a,(hl)
        or   a
        ret  z
        ld   (hl),0             ; comme l'original
        ld   a,($DFFF)
        push af
        ld   a,B_CELLS
        call SETBANK
        ld   hl,(COLADR)
        ld   a,l
        and  $3E
        add  a,a
        add  a,a
        ld   (COLX),a           ; x = colonne * 8 dans l'anneau
        ld   a,l
        or   $80                ; rangee 2, comme SET 7,L a l'origine
        ld   l,a
        ld   a,h
        and  7
        or   NAMES>>8
        ld   h,a                ; HL = copie RAM du nom
        ld   de,COLBUF
        ld   ix,COLLST
        ld   b,22
.l:     ld   a,(de)
        inc  e
        ld   (hl),a
        inc  l
        ld   c,a
        ld   a,(de)
        inc  e
        ld   (hl),a             ; la collision lit deja le nouveau nom
        push hl
        and  $0F                ; tuile, miroirs, palette ; priorite a part
        ld   h,a
        ld   l,c
        add  hl,hl
        ld   a,h
        add  a,CELLS>>8
        ld   h,a
        ld   a,(hl)
        ld   (ix+0),a
        inc  l
        ld   a,(hl)
        ld   (ix+1),a
        pop  hl
        inc  ix
        inc  ix
        ld   a,l
        add  a,63               ; rangee suivante
        ld   l,a
        jr   nc,.n
        inc  h
.n:     djnz .l
        ld   a,16
        ld   (COLY),a
        ld   a,22
        ld   (COLN),a           ; en dernier : la pompe peut partir
        pop  af
SETBANK:
        ld   ($DFFF),a          ; miroir relu par le jeu, AVANT le registre
        ld   ($7000),a          ; ASCII16 : fenetre $8000-$BFFF
        ret
; --- remplace CALL $0BF8 en $1A53 seulement. IX = objet
OBJN    equ $E750
OBJP    equ $E752
OBJ_PUSH:
        push de
        push hl
        ld   a,(OBJN)
        cp   24
        jr   nc,.full
        inc  a
        ld   (OBJN),a
        ld   hl,(OBJP)
        push ix
        pop  de                 ; DE = objet
        inc  de
        inc  de                 ; +2 : Y, X, pose = 6 octets
        ex   de,hl
        push bc
        ld   bc,6
        ldir
        pop  bc
        ld   a,($DFFF)          ; banque de la pose
        ld   (de),a
        inc  de
        ld   (OBJP),de
.full:  pop  hl
        pop  de
        ld   c,$40              ; "table pleine" : $1A5B ne vide rien
        ret
  SAVEBIN "commit.bin",$4000,$1000
