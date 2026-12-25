; Installe le jeu SMS en RAM : page 0 = banque SMS 0 dans un segment du memory mapper, et un second segment pour les donnees
; du moteur, avec les memes vecteurs. Il faut 64 Ko libres de RAM. Finit par JP demarre_2.
; A definir : PILE, NOMS, SEG, SEG_JEU, SEG_DECOR.

; Appele une fois, cartouche en pages 1 et 2, RAM en page 3. Met la RAM en page 0 et y copie la banque SMS 0.
demarre:
        di
        ld   sp,PILE
        in   a,($A8)            ; RAM de la page 3 -> page 0
        rlca
        rlca
        and  3
        ld   c,a                ; son slot
        ld   b,0
        ld   hl,$FCC1
        add  hl,bc
        bit  7,(hl)
        jr   z,de_1
        ld   a,($FFFF)
        cpl
        rlca
        rlca
        and  3
        ld   b,a
        ld   a,($FFFF)
        cpl
        and  $FC
        or   b
        ld   ($FFFF),a          ; meme sous-slot en page 0
de_1:   in   a,($A8)
        and  $FC
        or   c
        out  ($A8),a
        in   a,($FF)            ; memory mapper : un segment libre en page 0
        and  3
        ld   b,a
        xor  a
        cp   b
        jr   nz,de_2
        inc  a
de_2:   out  ($FC),a
        ld   a,2                ; banque 1 du jeu
        ld   ($9000),a
        inc  a
        ld   ($B000),a
        ld   hl,$8000
        ld   de,0
        ld   bc,$4000
        ldir
        in   a,($FF)            ; second segment libre : memes 256 premiers octets
        and  3
        ld   b,a
        ld   a,2
        cp   b
        jr   nz,de_3
        inc  a
de_3:   ld   c,a
        ld   a,b
        cp   1
        sbc  a,a
        and  1
        ld   b,a                ; celui du code : 0, ou 1 si la page 3 a pris le 0
        push bc
        ld   hl,0
        ld   de,NOMS
        ld   bc,$100
        ldir
        pop  bc
        push bc
        ld   a,c
        out  ($FC),a
        ld   hl,NOMS
        ld   de,0
        ld   bc,$100
        ldir
        pop  bc
        push bc
        ld   a,b
        out  ($FC),a
        ld   hl,$C000           ; RAM du jeu, variables de liaison, moteur
        ld   de,$C001
        ld   bc,$1FFF
        ld   (hl),0
        ldir
        ld   hl,NOMS
        ld   de,NOMS+1
        ld   bc,$15FF
        ld   (hl),0
        ldir
        pop  bc
        ld   a,b
        ld   (SEG_JEU),a
        ld   (SEG),a
        ld   a,c
        ld   (SEG_DECOR),a
        jp   demarre_2
