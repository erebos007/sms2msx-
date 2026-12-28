; Objets du jeu -> sprites et bitmap. Le jeu note ses objets dans BRUT pendant sa logique ; ici on trouve leur fiche de pose,
; puis on les confie aux objets mobiles en bitmap (mode4_mob.inc), aux objets fixes (mode4_fix.inc), et le reste aux
; sprites (mode4_spr.inc). Le premier objet, le heros, passe toujours d'abord ; les autres changent d'ordre d'une image a
; l'autre quand il en manque.
; A definir :
;   BRUT, OBJ_N         4 octets par objet, 40 au plus, multiple de 256 : pose (16 bits), x, y. Octet haut 1 = numero de pose
;                       du heros, sinon adresse du dessin dans la ROM SMS
;   LISTE               1 + 6 x 40 octets, multiple de 256 ; MANQUE : compte les poses inconnues
;   B_POSES, pose_ninja, pose_haut   index des poses, fait au rangement de la cartouche
; Appeler traduire (banque B_POSES en place), puis mobiles, puis objets. mode4_mob.inc et mode4_fix.inc sont facultatifs : sans M4MOB_RAM ni
; M4FIX_RAM, tout va aux sprites, et ni mobiles ni secours n'existent. secours s'appelle apres le dernier objets de l'image.

; BRUT -> LISTE : nombre, puis adresse de la fiche, x, y
traduire:
        xor  a
        ld   (LISTE),a
        ld   a,(OBJ_N)
        or   a
        ret  z
        ld   b,a
        ld   de,LISTE+1
        ld   hl,BRUT
tr_1:   push bc
        ld   c,(hl)
        inc  l
        ld   a,(hl)
        inc  l
        push hl
        ld   l,a
        dec  a
        jr   z,tr_3
        ld   h,pose_haut/256    ; autres objets : adresse du dessin. Liste des dessins de meme octet haut
        ld   a,(hl)
        inc  h
        ld   h,(hl)
        ld   l,a
        ld   a,h
        or   a
        jr   z,tr_8
        ld   b,(hl)
        inc  hl
        ld   a,c
tr_2:   cp   (hl)
        inc  hl
        jr   z,tr_6
        inc  hl
        inc  hl
        djnz tr_2
        jr   tr_8
tr_6:   ld   c,(hl)
        inc  hl
        ld   b,(hl)
        jr   tr_4
tr_3:   ld   l,c                ; le heros : son numero de dessin
        ld   h,pose_ninja/256
        ld   c,(hl)
        inc  h
        ld   b,(hl)
        inc  b
        dec  b
        jr   z,tr_8
tr_4:   ex   de,hl
        ld   (hl),c
        inc  l
        ld   (hl),b
        inc  l
        ex   de,hl
        pop  hl
        ld   a,(hl)             ; x
        ld   (de),a
        inc  e
        xor  a
        ld   (de),a
        inc  e
        inc  l
        ld   a,(hl)             ; y - 16
        sub  16
        ld   (de),a
        inc  e
        sbc  a,a
        ld   (de),a
        inc  e
        inc  l
        push hl
        ld   hl,LISTE
        inc  (hl)
        pop  hl
        jr   tr_5
tr_8:   ld   hl,MANQUE          ; dessin inconnu : objet non affiche
        inc  (hl)
        pop  hl
        inc  l
        inc  l
tr_5:   pop  bc
        djnz tr_1
        ret

; Le heros d'abord ; les autres dans un ordre, puis dans l'autre quand il en manque.
objets:
IFDEF M4MOB_RAM
        ld   a,(m4mob_sec)
        or   a
        jr   z,ob_s
        xor  a                  ; image recommencee : ses objets en bitmap aussi
        ld   (m4mob_n),a
ob_s:
ENDIF
        ld   a,(LISTE)
        or   a
        ret  z
        ld   hl,LISTE+1
        ld   b,a
        call poser
        dec  b
        ret  z
        ld   de,6
        ld   a,(m4spr_lost)
        rra
        jr   nc,ob_12
        ld   a,b
        dec  a
        jr   z,ob_12
ob_11:  add  hl,de
        dec  a
        jr   nz,ob_11
        ld   de,-12
        jr   ob_13
ob_12:  ld   de,0
ob_13:  call poser
        add  hl,de
        djnz ob_13
        ret

IFDEF M4MOB_RAM
; Les objets que le decor peut porter : dessines en bitmap, retires de LISTE (octet haut de la fiche a 0).
mobiles:
        ld   a,(m4mob_tot)
        or   a
        ret  z
        ld   a,(m4mob_sec)      ; salle en secours : les sprites d'abord
        or   a
        ret  nz
        ld   a,(LISTE)
        or   a
        jp   z,m4mob_end
        ld   b,a
        ld   hl,LISTE+1
        ld   a,B_POSES
        call m4_bank
mo_1:   push bc
        push hl
        ld   c,(hl)
        inc  hl
        ld   b,(hl)
        dec  bc
        ld   a,(bc)
        add  a,a
        jr   nc,mo_2            ; numero d'objet mobile : 128 a 255
        rrca
        inc  hl
        ld   e,(hl)
        inc  hl
        ld   d,(hl)
        inc  hl
        ld   c,(hl)
        inc  hl
        ld   b,(hl)
        ex   de,hl
        ld   d,b
        ld   e,c
        call m4mob_put
        jr   c,mo_2
        pop  hl
        push hl
        inc  hl
        ld   (hl),0
mo_2:   pop  hl
        ld   de,6
        add  hl,de
        pop  bc
        djnz mo_1
        jp   m4mob_end

; Apres les sprites, dans une salle en secours : dessine en bitmap ceux qui n'ont pas tenu, efface ceux de l'image d'avant
secours:
        ld   a,(m4mob_sec)
        or   a
        ret  z
        ld   hl,m4mob_on
        ld   a,(m4mob_n)
        or   (hl)
        ld   hl,m4mob_full
        or   (hl)
        jp   nz,m4mob_end
        ld   (m4mob_nb),a
        ret
ENDIF

; Pose l'objet en HL, avance de 6. Preserve B et DE.
poser:  push bc
        push de
        ld   a,B_POSES
        call m4_bank
        ld   c,(hl)
        inc  hl
        ld   b,(hl)
        inc  hl
        ld   e,(hl)
        inc  hl
        ld   d,(hl)
        inc  hl
        push de
        ld   e,(hl)
        inc  hl
        ld   d,(hl)
        inc  hl
        ex   (sp),hl
        ld   a,b
        or   a
        jr   z,po_2             ; deja dessine par mobiles
IFDEF M4IMM_RAM
        dec  bc                         ; son numero parmi les dessins, 0 = aucun
        ld   a,(bc)
        inc  bc
        or   a
        jr   z,po_i1
        push bc
        push de
        push hl
        call m4imm_put
        pop  hl
        pop  de
        pop  bc
        jp   nc,po_2                    ; il est dans le decor
        ld   a,B_POSES
        call m4_bank
po_i1:
ENDIF
IFDEF M4FIX_RAM
        dec  bc
        ld   a,(bc)             ; son numero d'objet fixe, 0 = aucun, 128 et plus = mobile
        inc  bc
        dec  a
        jp   m,po_1
        inc  a
        push bc
        push de
        push hl
        call m4fix_put
        pop  hl
        pop  de
        pop  bc
        jr   nc,po_2
ENDIF
po_1:
IFDEF M4MOB_RAM
        ld   a,(m4mob_sec)
        or   a
        jr   z,po_5
        ld   a,(m4spr_low)      ; les versions reduites suffisent souvent : les essayer d'abord pour toute l'image
        or   a
        jr   z,po_5
        ld   a,2
        ld   (m4mob_sec),a
        xor  a
        ld   (m4mob_ref),a
        push bc
        push de
        push hl
        call m4spr_pose
        ld   a,1
        ld   (m4mob_sec),a
        pop  hl
        pop  de
        pop  bc
        ld   a,(m4mob_ref)
        or   a
        jr   z,po_2
        push bc
        push de
        push hl
        ld   a,B_POSES
        call m4_bank
        dec  bc
        ld   a,(bc)
        cp   128
        call nc,m4mob_put
        pop  hl
        pop  de
        pop  bc
        jr   nc,po_2            ; sans place en bitmap non plus : en sprites, avec ce qui tient
po_5:
ENDIF
        call m4spr_pose
po_2:   call m4bg_work
        pop  hl
        pop  de
        pop  bc
        ret
