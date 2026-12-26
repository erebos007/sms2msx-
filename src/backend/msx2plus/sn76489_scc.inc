; Puce sonore de la Master System (SN76489) jouee sur une cartouche SCC : les trois notes et le bruit periodique sur la
; SCC, le bruit blanc seul sur la voie C du PSG. ASM Z80, rien de propre a un jeu. Complete sn76489_ay.inc.
;
; Avant inclusion, definir SN_SCC : 1 octet de RAM rempli par scc_cherche.inc, slot primaire de la SCC * 16, $FF sans SCC.
;
;   sn_scc_init          a appeler apres sn_init. Interruptions coupees
;   sn_scc_tour          remplace sn_tour. Detruit AF, BC, DE et HL
;   sn_scc_muet          coupe la SCC, avant de rendre la main au BIOS. Detruit AF, BC et HL
;
; Si le jeu est dans une cartouche au mapper Konami SCC, la SCC peut etre la sienne : definir alors SN_BANQUE, adresse de
; l'octet qui dit quelle banque de 16 Ko est en page 2 (sa premiere moitie est remise en $9000).
;
; La page 2 montre la SCC le temps des ecritures, puis reprend son slot. Le code, la pile, SN_OCT et ce que lit une
; interruption qui surviendrait pendant ce temps doivent donc etre hors de la page 2.
; SCC_RONDE, facultatif : timbres et volumes de scc_ronde.inc au lieu du carre de la SMS, et les voies 4 et 5 doublent les
; notes 1 et 2 une octave dessous. Seulement si le jeu ne se sert pas du bruit periodique : il devient muet.
;
; Meme horloge que sur SMS : hauteur SCC = hauteur SMS - 1, exact. Volumes : 2 dB par pas, au plus proche sur 16 niveaux.

sn_scc_init:
        call sn_scc_vue
        push af
IFDEF SCC_RONDE
        ld   hl,sc_ondes
        ld   de,$9800
        ld   bc,128
        ldir
        ex   de,hl
ELSE
        ld   hl,$9800           ; voies 1 a 3 : carre, comme la puce SMS
        ld   c,3
sc_i1:  ld   a,$7F
        ld   b,16
sc_i2:  ld   (hl),a
        inc  l
        djnz sc_i2
        ld   a,$80
        ld   b,16
sc_i3:  ld   (hl),a
        inc  l
        djnz sc_i3
        dec  c
        jr   nz,sc_i1
        ld   a,$7F              ; voie 4, bruit periodique : une impulsion d'un seizieme de la periode
        ld   (hl),a
        inc  l
        ld   (hl),a
        inc  l
        ld   b,30
        ld   a,$80
sc_i4:  ld   (hl),a
        inc  l
        djnz sc_i4
ENDIF
        xor  a
        ld   b,15               ; hauteurs et volumes a 0
sc_i5:  ld   (hl),a
        inc  l
        djnz sc_i5
IFDEF SCC_RONDE
        ld   (hl),31            ; $988F : les cinq voies ouvertes
ELSE
        ld   (hl),15            ; $988F : voies 1 a 4 ouvertes
ENDIF
        pop  af
        call sn_scc_rend
        ld   l,$9F              ; PSG : bruit sur la voie C, aucune note
        ld   a,7
        call sn_ay
        ld   hl,SN_NEUF
        ld   b,8
sc_i6:  ld   (hl),1
        inc  l
        djnz sc_i6

sn_scc_tour:
        ld   hl,(SN_NEUF)       ; rien de change : le cas courant
        ld   de,(SN_NEUF+2)
        ld   a,h
        or   l
        or   d
        or   e
        ld   hl,(SN_NEUF+4)
        ld   de,(SN_NEUF+6)
        or   h
        or   l
        or   d
        or   e
        ret  z
        call sn_scc_vue
        push af
        ld   hl,SN_NEUF
sc_t1:  ld   a,(hl)
        or   a
        jr   z,sc_t2
        call sn_note
        ld   a,d
        or   e
        jr   z,sc_t0
        dec  de
sc_t0:  ld   a,l
        and  7
        or   $80                ; $9880 + 2 * voie
        ld   c,l
        ld   b,h
        ld   l,a
        ld   h,$98
        ld   (hl),e
        inc  l
        ld   (hl),d
        ld   l,c
        ld   h,b
sc_t2:  inc  l
        ld   a,(hl)
        or   a
        jr   z,sc_t3
        ld   c,l
        ld   a,l
        and  7
        rrca                    ; $988A + voie
        and  3
        add  a,$8A
        ld   b,a
        res  4,l
        ld   a,(hl)
IFDEF SCC_RONDE
        and  15
        ld   d,a
        ld   a,b                ; une table de 16 volumes par voie
        sub  $8A
        rlca
        rlca
        rlca
        rlca
        or   d
        call sn_scc_nv
ELSE
        call sn_scc_niv
ENDIF
        ld   l,b
        ld   h,$98
        ld   (hl),a
        ld   l,c
        ld   h,SN_NEUF/256
sc_t3:  inc  l
        ld   a,l
        and  7
        cp   6
        jr   c,sc_t1
IFDEF SCC_RONDE
        ld   hl,(SN_NEUF)
        ld   a,h
        or   l
        ld   hl,SN_NEUF
        ld   bc,$3086           ; volumes de la quatrieme table, voie 4
        call nz,sn_scc_octave
        ld   hl,(SN_NEUF+2)
        ld   a,h
        or   l
        ld   hl,SN_NEUF+2
        ld   bc,$4088
        call nz,sn_scc_octave
        ld   hl,SN_NEUF+6
ENDIF
        ld   a,(SN_NEUF+4)      ; le bruit peut suivre la hauteur de la note 3
        or   (hl)
        inc  l
        or   (hl)
        call nz,sn_scc_bruit
        pop  af
        call sn_scc_rend
        jp   sn_vu_tout

; Bruit : blanc sur le PSG, periodique sur la voie 4. Une seule des deux sorties sonne.
sn_scc_bruit:
        ld   a,(SN_OCT+6)
        and  3
        cp   3
        jr   nz,sc_b1
        ld   hl,SN_NEUF+4
        call sn_note            ; DE = hauteur de la note 3
        jr   sc_b3
sc_b1:  ld   b,a                ; 16, 32 ou 64
        inc  b
        ld   de,8
        ld   a,e
sc_b2:  add  a,a
        djnz sc_b2
        ld   e,a
sc_b3:  ld   a,(SN_OCT+6)
        and  4
        jr   z,sc_b5
        ld   a,d                ; blanc : hauteur du PSG, 31 au plus
        or   a
        jr   nz,sc_b4
        ld   a,e
        cp   31
        jr   c,sc_b6
sc_b4:  ld   e,31
sc_b6:  ld   l,e
        ld   a,6
        call sn_ay
IFNDEF SCC_RONDE
        xor  a
        ld   ($988D),a
ENDIF
        ld   a,(SN_OCT+7)
        and  15
        call sn_niv
        ld   a,10
        jp   sn_ay
IFDEF SCC_RONDE
sc_b5:  ld   l,0
        ld   a,10
        jp   sn_ay

; Double une note une octave dessous. HL = SN_NEUF + son registre, C = $80 + registre de hauteur, B = 16 x table.
sn_scc_octave:
        call sn_note
        ld   a,d                ; sous 10, la voie de la note se tait elle aussi
        or   a
        jr   nz,sc_o1
        ld   a,e
        cp   10
        ld   a,15
        jr   c,sc_o2
sc_o1:  res  4,l
        inc  l
        ld   a,(hl)
        and  15
        ex   de,hl
        add  hl,hl              ; periode double : 2 x hauteur - 1
        dec  hl
        ex   de,hl
        ld   l,c
        ld   h,$98
        ld   (hl),e
        inc  l
        ld   (hl),d
sc_o2:  or   b
        call sn_scc_nv
        ld   l,$8D              ; volume : $988D ou $988E
        bit  3,c
        jr   z,sc_o3
        inc  l
sc_o3:  ld   h,$98
        ld   (hl),a
        ret
ELSE
sc_b5:  ld   a,d                ; periodique : 16 fois plus grave que la note, 4095 au plus
        or   a
        jr   z,sc_b7
        ld   e,255
sc_b7:  ex   de,hl
        ld   h,0
        add  hl,hl
        add  hl,hl
        add  hl,hl
        add  hl,hl
        ld   a,h
        or   l
        jr   z,sc_b8
        dec  hl
sc_b8:  ld   ($9886),hl
        ld   a,(SN_OCT+7)
        call sn_scc_niv
        ld   ($988D),a
        ld   l,0
        ld   a,10
        jp   sn_ay
ENDIF

sn_scc_muet:
        ld   a,(SN_SCC)
        inc  a
        ret  z
        call sn_scc_vue
        ld   c,a
        xor  a
        ld   ($988F),a
        ld   a,c

; Remet la page 2, A = valeur du port $A8 rendue par sn_scc_vue. Detruit AF.
sn_scc_rend:
        out  ($A8),a
IFDEF SN_BANQUE
        ld   a,(SN_BANQUE)
        add  a,a
        ld   ($9000),a
ENDIF
        ret

; Montre la SCC en page 2. A = ancienne valeur du port $A8. Detruit B.
sn_scc_vue:
        ld   a,(SN_SCC)
        ld   b,a
        in   a,($A8)
        push af
        and  $CF
        or   b
        out  ($A8),a
        ld   a,$3F
        ld   ($9000),a
        pop  af
        ret

; Attenuation A -> A = volume SCC. Detruit DE et HL.
sn_scc_niv:
        and  15
sn_scc_nv:                      ; SCC_RONDE : A = 16 x voie + attenuation
        ld   e,a
        ld   d,0
        ld   hl,sn_scc_table
        add  hl,de
        ld   a,(hl)
        ret
IFDEF SCC_RONDE
        include "scc_ronde.inc"
ELSE
sn_scc_table:
        defb 15,12,9,8,6,5,4,3,2,2,2,1,1,1,1,0
ENDIF
