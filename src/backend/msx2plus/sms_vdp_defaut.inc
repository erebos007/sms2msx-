; Rend le VDP au BIOS. A definir : SCENE, m4bg_init, m4bg_wreg (mode4_bg.inc) ; m4pag_38 (mode4_pag.inc) ou M4BG_FIXE.

; Avant de redemarrer pour le menu (il a besoin du BIOS) : interruptions du VDP et defilement a zero.
vdp_defaut:
IFDEF CPU_RAPIDE
        call cpu_lent
ENDIF
        ld   a,(SCENE)          ; m4pag_38 a pu etre efface
        or   a
        call nz,m4bg_init
        xor  a
        ld   b,a
        call m4bg_wreg
        ld   a,15               ; interruption de ligne en attente : la lire, sinon le BIOS y tourne sans fin
        ld   b,1
        call m4bg_wreg
        in   a,($99)
        ld   a,15
        ld   b,0
        call m4bg_wreg
IFDEF M4BG_FIXE
        ld   hl,vdp_zero+3       ; jamais touches
ELSE
        ld   hl,vdp_zero
        ld   a,(m4pag_38)
        or   a
        jr   z,vdef_1
        ld   hl,vdp_zero+3       ; pas de R#25 a R#27
ENDIF
vdef_1: ld   a,(hl)
        inc  a
        ret  z
        dec  a
        ld   b,0
        push hl
        call m4bg_wreg
        pop  hl
        inc  hl
        jr   vdef_1
vdp_zero:
        defb 25,26,27,0,1,23,18,19,255
