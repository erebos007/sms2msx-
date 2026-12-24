; Puce sonore de la Master System (SN76489) jouee sur le PSG du MSX (AY-3-8910). ASM Z80, rien de propre a un jeu.
;
;   sn_init              silence. Interruptions coupees
;   sn_tour              a appeler une fois par image, apres la musique du jeu : envoie a l'AY ce qui a change.
;                        Detruit AF, BC, DE et HL
;
; Les octets du jeu sont retenus par sn76489.inc, a inclure avant.
; Les hauteurs passent telles quelles : les deux puces divisent la meme horloge par le meme nombre.
; Volumes : 2 dB par pas sur SMS, environ 3 sur MSX, au plus proche.
; Le SN76489 a une voie de bruit en plus des trois notes : ici elle partage la voie C, au plus fort des deux volumes.
; Non rendu : le bruit periodique (joue comme du bruit blanc).

sn_init:
        ld   hl,SN_OCT
        ld   a,$80
        ld   b,4
sn_i1:  ld   (hl),a             ; note 0, volume 15 = muet
        inc  l
        add  a,$1F
        ld   (hl),a
        inc  l
        inc  a
        djnz sn_i1
        ld   b,8
sn_i2:  ld   (hl),0
        inc  l
        djnz sn_i2
        ld   b,8
sn_i3:  ld   (hl),1
        inc  l
        djnz sn_i3

sn_tour:
        ld   hl,SN_NEUF
        ld   c,0                ; registre AY : hauteur des notes 1 a 3
sn_t1:  ld   a,(hl)
        or   a
        jr   z,sn_t2
        call sn_note
        ld   a,c
        out  ($A0),a
        ld   a,e
        out  ($A1),a
        ld   a,c
        inc  a
        out  ($A0),a
        ld   a,d
        out  ($A1),a
sn_t2:  inc  l
        inc  l
        inc  c
        inc  c
        ld   a,c
        cp   6
        jr   c,sn_t1
        ld   bc,(SN_NEUF+4)     ; note 3, son volume, bruit, son volume : une seule voie
        ld   hl,(SN_NEUF+6)
        ld   a,b
        or   c
        or   h
        or   l
        call nz,sn_mix
        ld   a,(SN_NEUF+1)
        or   a
        ld   c,8
        ld   a,(SN_OCT+1)
        call nz,sn_vol
        ld   a,(SN_NEUF+3)
        or   a
        ld   c,9
        ld   a,(SN_OCT+3)
        call nz,sn_vol
sn_vu_tout:                     ; tout est envoye
        ld   hl,0
        ld   (SN_NEUF),hl
        ld   (SN_NEUF+2),hl
        ld   (SN_NEUF+4),hl
        ld   (SN_NEUF+6),hl
        ret
sn_vol: and  15
        call sn_niv
        ld   a,c

; Registre A de l'AY = L. Preserve tout.
sn_ay:
        push af
        out  ($A0),a
        ld   a,l
        out  ($A1),a
        pop  af
        ret

; HL = SN_NEUF + registre d'une note -> DE = sa hauteur, sur 10 bits
sn_note:
        push hl
        res  4,l
        ld   a,(hl)
        and  15
        ld   e,a
        set  3,l
        ld   a,(hl)
        rlca
        rlca
        rlca
        rlca
        ld   d,a
        and  $F0
        or   e
        ld   e,a
        ld   a,d
        and  3
        ld   d,a
        pop  hl
        ret

; Attenuation A -> L = volume AY. Detruit AF et DE.
sn_niv: ld   e,a
        ld   d,0
        ld   hl,sn_table
        add  hl,de
        ld   l,(hl)
        ret
sn_table:
        defb 15,14,14,13,12,12,11,10,10,9,8,8,7,6,6,0

; Voie C et melangeur : note 3 et bruit. Detruit AF, BC, DE et HL.
sn_mix:
        ld   a,(SN_OCT+5)
        and  15
        ld   b,a                ; note 3
        ld   a,(SN_OCT+7)
        and  15
        ld   c,a                ; bruit
        ld   d,$B8              ; notes A, B et C ouvertes, bruit ferme partout
        ld   a,c
        cp   15
        jr   z,sn_m2
        ld   a,b
        cp   15
        jr   nz,sn_m1
        set  2,d                ; bruit seul
sn_m1:  res  5,d
sn_m2:  ld   l,d
        ld   a,7
        call sn_ay
        ld   a,b                ; le plus fort des deux
        cp   c
        jr   c,sn_m3
        ld   a,c
sn_m3:  call sn_niv
        ld   a,10
        call sn_ay
        ld   a,(SN_OCT+6)
        and  3
        ld   l,16
        jr   z,sn_m5
        ld   l,31
        cp   3
        jr   nz,sn_m5
        ld   hl,SN_NEUF+4       ; hauteur de la note 3, 31 au plus
        call sn_note
        ld   l,31
        ld   a,d
        or   a
        jr   nz,sn_m5
        ld   a,e
        cp   31
        jr   nc,sn_m5
        ld   l,a
sn_m5:  ld   a,6
        jp   sn_ay
