; Touche P = bouton Pause de la SMS. A definir : TOUCHE_P (1 octet), PAUSE (drapeau du jeu, inverse a chaque appui ; avec
; PAUSE_UN defini, mis a 1 : le jeu l'efface lui-meme).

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
IFDEF PAUSE_UN
        ld   (hl),1
ELSE
        ld   a,(hl)
        cpl
        ld   (hl),a
ENDIF
        ret
