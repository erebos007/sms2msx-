; Touche P = bouton Pause de la SMS. A definir : TOUCHE_P (1 octet), PAUSE (drapeau du jeu, inverse a chaque appui).

; ---------------------------------------------------------------- touche P : bouton Pause de la console
pause:
        in   a,($AA)
        and  $F0
        or   4
        out  ($AA),a
        in   a,($A9)
        and  $20
        ld   hl,TOUCHE_P
        cp   (hl)
        ret  z
        ld   (hl),a
        or   a
        ret  nz
        ld   hl,PAUSE
        ld   a,(hl)
        cpl
        ld   (hl),a
        ret
