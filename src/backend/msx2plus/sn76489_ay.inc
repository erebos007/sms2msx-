; Puce sonore de la Master System (SN76489) jouee sur le PSG du MSX (AY-3-8910). ASM Z80, rien de propre a un jeu.
;
; Avant inclusion, definir SN_RAM : 13 octets de RAM.
;
;   sn_init              silence. Interruptions coupees
;   sn76489  A           octet que le jeu SMS ecrit sur le port $7F. Detruit AF et HL
;
; Les hauteurs passent telles quelles : les deux puces divisent la meme horloge par le meme nombre.
; Volumes : 2 dB par pas sur SMS, environ 3 sur MSX, au plus proche.
; Le SN76489 a une voie de bruit en plus des trois notes : ici elle partage la voie C, au plus fort des deux volumes.
; Non rendu : le bruit periodique (joue comme du bruit blanc).

defc SN_REG   = SN_RAM          ; registre vise
defc SN_VOL   = SN_RAM+1        ; 4 attenuations, 15 = muet
defc SN_BRUIT = SN_RAM+5
defc SN_TON   = SN_RAM+6        ; 3 x 16 bits

sn_init:
        ld   hl,SN_RAM
        ld   (hl),0
        inc  hl
        ld   a,15
        ld   b,4
sn_i1:  ld   (hl),a
        inc  hl
        djnz sn_i1
        ld   b,7
sn_i2:  ld   (hl),0
        inc  hl
        djnz sn_i2
        ld   a,8
        ld   b,3
sn_i3:  ld   l,0
        call sn_ay
        inc  a
        djnz sn_i3
        jp   sn_mix

; Registre A de l'AY = L. Preserve tout.
sn_ay:
        push af
        out  ($A0),a
        ld   a,l
        out  ($A1),a
        pop  af
        ret

sn76489:
        push bc
        push de
        ld   c,a
        bit  7,a
        jr   z,sn_1
        rrca
        rrca
        rrca
        rrca
        and  7
        ld   (SN_REG),a
sn_1:   ld   a,(SN_REG)
        ld   b,a
        rrca
        ld   e,a
        jr   c,sn_vol
        cp   3
        jr   z,sn_bruit
        ; hauteur de la voie E : 4 bits bas, puis 6 bits hauts
        ld   a,e
        add  a,a
        ld   e,a
        ld   d,0
        ld   hl,SN_TON
        add  hl,de
        bit  7,c
        jr   z,sn_2
        ld   a,(hl)
        xor  c
        and  $0F
        jr   z,sn_fin           ; rien ne change
        xor  (hl)
        ld   (hl),a
        ld   l,a
        ld   a,e
        call sn_ay
        jr   sn_3
sn_2:   ld   a,c                ; bits 4 a 9
        rlca
        rlca
        rlca
        rlca
        ld   c,a
        xor  (hl)
        and  $F0
        ld   b,a
        xor  (hl)
        ld   (hl),a
        inc  hl
        ld   d,a
        ld   a,c
        and  3
        ld   c,a
        xor  (hl)
        or   b
        jr   z,sn_fin
        ld   (hl),c
        ld   l,d
        ld   a,e
        call sn_ay
        inc  a
        ld   l,c
        call sn_ay
        dec  a
sn_3:   cp   4                  ; la voie 3 peut donner sa hauteur au bruit
        jr   nz,sn_fin
        jr   sn_4
sn_bruit:
        ld   a,c
        and  7
        ld   hl,SN_BRUIT
        cp   (hl)
        jr   z,sn_fin
        ld   (hl),a
sn_4:   call sn_mix
sn_fin: pop  de
        pop  bc
        ret
sn_vol: and  3                  ; la rotation a mis la retenue au bit 7
        ld   e,a
        ld   d,0
        ld   hl,SN_VOL
        add  hl,de
        ld   a,c
        and  15
        cp   (hl)
        jr   z,sn_fin
        ld   (hl),a
        ld   a,e
        cp   2
        jr   nc,sn_4
        add  a,8
        ld   c,a
        ld   a,(hl)
        call sn_niv
        ld   a,c
        call sn_ay
        jr   sn_fin

; Attenuation A -> L = volume AY. Detruit AF et DE.
sn_niv: ld   e,a
        ld   d,0
        ld   hl,sn_table
        add  hl,de
        ld   l,(hl)
        ret
sn_table:
        defb 15,14,14,13,12,12,11,10,10,9,8,8,7,6,6,0

; Voie C et melangeur : note 3 et bruit. Detruit AF, DE et HL.
sn_mix:
        push bc
        ld   hl,(SN_VOL+2)      ; L = note 3, H = bruit
        ld   b,l
        ld   c,h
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
        ld   a,(SN_BRUIT)
        and  3
        ld   l,16
        jr   z,sn_m5
        ld   l,31
        cp   3
        jr   nz,sn_m5
        ld   de,(SN_TON+4)      ; hauteur de la note 3, 31 au plus
        ld   a,d
        or   a
        jr   nz,sn_m5
        ld   a,e
        cp   31
        jr   nc,sn_m5
        ld   l,a
sn_m5:  ld   a,6
        call sn_ay
        pop  bc
        ret
