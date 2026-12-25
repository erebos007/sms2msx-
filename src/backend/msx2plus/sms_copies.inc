; Copies vers la VRAM d'un jeu SMS, faites d'un bloc au lieu d'un acces a la fois : un acces remplace par sms_ports.inc coute
; environ cinq fois celui de la SMS. A brancher (JP) en tete des routines du jeu de meme forme, facultatif.
; Memes donnees de sortie que les originales : HL apres la source, BC = 0, A = 0, DE garde. En plus de ce que demande sms_ports.inc :
;   msx_copie     BC octets de (HL) vers l'adresse ou la commande DE (bits 14 et 15 : ecriture, ou palette)
;   msx_remplit   BC mots H, L a partir de l'adresse DE
;   msx_lit       A = octet de la table de noms a l'adresse DE, 0 ailleurs. Garde le reste
;   msx_ecrit4    4 octets de (HL) vers la table de noms, adresse DE ; HL avance, A = le dernier
; Dans un stage (SCENE = 0) les motifs sont deja convertis : ils ne sont pas copies.

msx_copie:
        ld   a,d
        cp   $C0
        jr   nc,mc_un                   ; palette
        and  $3F
        cp   $38
        jr   nc,mc_noms
        ld   a,(SCENE)
        or   a
        jr   nz,mc_1
        add  hl,bc                      ; stage : rien a garder
        ld   bc,0
        ret
mc_1:   ld   a,h                        ; source en page 0 : invisible quand les motifs y sont
        cp   $40
        jr   c,mc_un
        push hl
        ld   a,d
        and  $3F
        ld   h,a
        ld   l,e
        add  hl,bc
        dec  hl
        ld   a,h
        pop  hl
        cp   $38
        jr   nc,mc_un                   ; deborde sur la table de noms
        push de
        ld   a,d
        and  $3F
        add  a,M4EC_TILES/256
        ld   d,a
IFDEF M4EC_NEUF
        ld   a,1
        ld   (M4EC_NEUF),a
ENDIF
        call seg_decor
        ldir
        call seg_jeu
        pop  de
        xor  a
        ret
mc_noms:
        push hl
        ld   a,d
        and  $3F
        ld   h,a
        ld   l,e
        add  hl,bc
        dec  hl
        ld   a,h                        ; page du dernier octet
        pop  hl
        cp   $3F
        jr   nc,mc_un
        push de
        push hl
        call mc_sale
        pop  hl
        ld   a,d
        and  $07
        add  a,NOMS/256
        ld   d,a
        ldir
        pop  de
        xor  a
        ret
mc_un:  push hl                         ; un octet a la fois
        ld   a,e
        call vctrl
        ld   a,d
        call vctrl
        pop  hl
mc_2:   ld   a,(hl)
        inc  hl
        push hl
        call vdata
        pop  hl
        dec  bc
        ld   a,b
        or   c
        jr   nz,mc_2
        ret
; Rangees changees : de la page D a la page A. Garde BC et DE
mc_sale:
        and  7
        ld   h,a
        ld   a,d
        and  7
        ld   l,a
        ld   a,h
        sub  l
        inc  a                          ; nombre de pages
        push bc
        ld   b,a
        ld   a,l
        add  a,M4EC_SALE & 255
        ld   l,a
        ld   h,M4EC_SALE/256
mc_3:   ld   (hl),h
        inc  l
        djnz mc_3
        ld   a,h
        ld   (NOMS_NEUF),a
        pop  bc
        ret

msx_remplit:
        push hl
        ld   a,d
        and  $3F
        cp   $38
        jr   c,mr_un
        ld   h,a
        ld   l,e
        add  hl,bc
        add  hl,bc
        dec  hl
        ld   a,h
        cp   $3F
        jr   nc,mr_un
        call mc_sale
        pop  hl
        push hl
        push de
        ld   a,d
        and  $07
        add  a,NOMS/256
        ld   d,a
        ex   de,hl
        ld   (hl),d                     ; premier mot, puis recopie de proche en proche
        inc  hl
        ld   (hl),e
        dec  bc
        ld   a,b
        or   c
        jr   z,mr_2
        ld   d,h
        ld   e,l
        inc  de
        dec  hl
        sla  c
        rl   b
        ldir
mr_2:   pop  de
        pop  hl
        xor  a
        ret
mr_un:  ld   a,e
        call vctrl
        ld   a,d
        call vctrl
        pop  hl
mr_1:   ld   a,h
        push hl
        call vdata
        pop  hl
        ld   a,l
        push hl
        call vdata
        pop  hl
        dec  bc
        ld   a,b
        or   c
        jr   nz,mr_1
        ret

msx_lit:
        push hl
        ex   de,hl
        call lit_nom
        ex   de,hl
        pop  hl
        ret

msx_ecrit4:
        push de
        ld   a,d
        and  $3F
        sub  $38
        cp   7
        jr   nc,me4_1
        push hl
        add  a,M4EC_SALE & 255
        ld   l,a
        ld   h,M4EC_SALE/256
        ld   (hl),h
        ld   a,h
        ld   (NOMS_NEUF),a
        pop  hl
        ld   a,d
        and  7
        add  a,NOMS/256
        ld   d,a
        push bc
        ldi
        ldi
        ldi
        ldi
        pop  bc
        pop  de
        dec  hl
        ld   a,(hl)
        inc  hl
        ret
me4_1:  inc  hl                         ; hors de la table : rien a montrer
        inc  hl
        inc  hl
        ld   a,(hl)
        inc  hl
        pop  de
        ret
