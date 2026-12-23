; Place le slot de la cartouche en page 2 ($8000-$BFFF). Rend les interruptions coupees.
defc RSLREG  = $0138
defc ENASLT  = $0024
defc EXPTBL  = $FCC1

page2:
        call RSLREG             ; page 2 = slot de la cartouche
        rrca
        rrca
        and  3
        ld   c,a
        ld   b,0
        ld   hl,EXPTBL
        add  hl,bc
        or   (hl)
        ld   c,a
        inc  hl
        inc  hl
        inc  hl
        inc  hl
        ld   a,(hl)
        and  $0C
        or   c
        ld   h,$80
        call ENASLT
        di
        ret
