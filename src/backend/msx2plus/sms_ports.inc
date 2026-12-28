; Acces au VDP du code SMS : chaque instruction d'entree-sortie est devenue RST $00 + numero (tools/mode4/acces_vdp.py).
; Aucune VRAM n'est emulee : la table de noms et la palette vont en RAM, le moteur lit cette RAM. Drapeaux et registres
; rendus comme par l'instruction d'origine.
; A definir :
;   sauts, h_son        sms_sauts.inc ; sn76489 : son du jeu (sn76489.inc) ; manette (manette_sms.inc)
;   V_LATCH, V_LO, V_CODE, V_ADR (2)   a la suite, dans cet ordre : etat du port de controle
;   V_R1, V_R8, V_R9    registres que le jeu a ecrits : allumage ($40 ou 0), defilements ; V_R9 : 208 a 223 devient 240 a 255
;   NOMS                table de noms, 1 792 octets, multiple de 2 048 ; NOMS_NEUF <> 0 : elle a change
;   CRAM                32 couleurs, multiple de 256 ; PAL_NEUVE = 1 : elle a change
;   HUD_DE, HUD_A       a la suite : cases des rangees 0 et 1 ecrites, de ... a ; remettre 64, 0 apres lecture
;   SCENE               1 = ecran fixe (mode4_ecran.inc) : les motifs sont alors gardes en M4EC_TILES
;   M4EC_SALE           rangees a redessiner, voir mode4_ecran.inc
; Facultatif :
;   SMS_PORT_C          defini si le jeu ecrit au PSG ou a la puce FM par OUT (C),r ou OTIR : port lu dans C. Sinon, tout
;                       acces par C est pour le VDP
;   M4EC_NEUF           1 octet, mis a 1 quand un motif d'ecran fixe change
; Et fournir :
;   allume              appelee quand le jeu allume l'ecran (sms_attente.inc) ; seg_decor, seg_jeu (sms_banques.inc)
; Fournit aussi msx_outi32, qui remplace une suite de 32 OUTI.

msx_rst0:
        ex   (sp),hl
        push af
        ld   a,(hl)
        inc  hl
        cp   h_son-sauts        ; le son d'abord : dix fois par pas de jeu
        jr   z,rst_1
        push hl
        ld   l,a
        ld   h,sauts/256
        jp   (hl)
rst_1:  pop  af
        ex   (sp),hl
        jp   sn76489
rx:
        pop  hl
        pop  af
        ex   (sp),hl
        ret

; Pile dans une routine h_ : +0 retour, +2 F, +3 A, +4 L, +5 H
h_ctrl_a:
        ld   hl,3
        add  hl,sp
        ld   a,(hl)
        call vctrl
        jr   rx
h_data_a:
        ld   hl,3
        add  hl,sp
        ld   a,(hl)
        call vdata
        jr   rx
h_outc_a:
        ld   hl,3
        jr   outc_1
h_outc_h:
        ld   hl,5
        jr   outc_1
h_outc_l:
        ld   hl,4
outc_1: add  hl,sp
        ld   a,(hl)
outc_2: call outc
        jr   rx
h_outc_b:
        ld   a,b
        jr   outc_2
h_outc_d:
        ld   a,d
        jr   outc_2
h_outc_e:
        ld   a,e
        jr   outc_2
h_outi:
        push de
        call source
        inc  de
        jr   outi_1
h_outd:
        push de
        call source
        dec  de
outi_1: ld   (hl),d
        dec  hl
        ld   (hl),e
        call outc
        pop  de
        dec  b
outi_2: ld   hl,2               ; N mis, Z selon B, retenue intacte
        add  hl,sp
        ld   a,(hl)
        and  1
        or   2
        inc  b
        dec  b
        jr   nz,outi_3
        or   $40
outi_3: ld   (hl),a
        jr   rx
h_otir:
        push de
otir_1: call source
        inc  de
        ld   (hl),d
        dec  hl
        ld   (hl),e
        call outc
        djnz otir_1
        pop  de
        jr   outi_2
; DE = HL du jeu, A = (DE) ; HL = adresse de son octet haut. Appele avec DE empile en plus.
source: ld   hl,9
        add  hl,sp
        ld   d,(hl)
        dec  hl
        ld   e,(hl)
        inc  hl
        ld   a,(de)
        ret

h_in_stat:
        xor  a
        ld   (V_LATCH),a
in_1:   ld   hl,3
in_2:   add  hl,sp
        ld   (hl),a
        jp   rx
h_in_data:
        call vread
        jr   in_1
h_in_pad1:
        call manette
        jr   in_1
h_in_pad2:
        ld   a,$FF
        jr   in_1
h_inc_a:
        call inc_v
        jr   in_1
h_inc_l:
        call inc_v
        ld   hl,4
        jr   in_2
h_inc_c:
        call inc_v
        ld   c,a
        jp   rx
inc_v:  bit  0,c
        jp   z,vread
        xor  a
        ld   (V_LATCH),a
        ret

outc:
IFDEF SMS_PORT_C
        bit  7,c
        jp   z,sn76489          ; $7E, $7F : PSG
        bit  6,c
        ret  nz                 ; $C0 et plus : puce FM, clavier
ENDIF
        bit  0,c
        jr   z,vdata
; Port de controle. Ne detruit que AF et HL.
vctrl:
        ld   hl,V_LATCH
        bit  0,(hl)
        jr   nz,vc_1
        inc  (hl)
        inc  hl
        ld   (hl),a
        ret
vc_1:   ld   (hl),0
        ld   h,a
        rlca
        rlca
        and  3
        ld   (V_CODE),a
        cp   2
        ld   a,h
        jr   z,vc_2
        and  $3F
        ld   h,a
        ld   a,(V_LO)
        ld   l,a
        ld   (V_ADR),hl
        ret
vc_9:   ld   a,(V_LO)           ; ligne du haut, 0 a 223 : les lignes 208 a 223 sont en 240 a 255
        cp   208
        jr   c,vc_10
        add  a,32
vc_10:  ld   (V_R9),a
        ret
vc_8:   ld   a,(V_LO)
        ld   (V_R8),a
        ret
vc_2:   and  15                 ; registre : seuls l'allumage et la ligne du haut comptent, le reste vient de la RAM du jeu
        cp   9
        jr   z,vc_9
        cp   8
        jr   z,vc_8
        dec  a
        ret  nz
        ld   hl,V_R1
        ld   a,(V_LO)
        and  $40
        cp   (hl)
        ret  z
        ld   (hl),a
        or   a
        jp   nz,allume
        ld   a,i                ; relu si P/V = 0 : une interruption prise pendant LD A,I le met a 0 a tort (Z80 NMOS)
        jp   pe,ldai_0
        ld   a,i
ldai_0:
        push af
        di
        ld   a,$20
        out  ($99),a
        ld   a,$81
        out  ($99),a
        pop  af
        ret  po
        ei
        ret

; Port de donnees : table de noms et palette ; les tuiles sont deja converties, on les ignore.
vdata:
        push de
        ld   e,a
        xor  a
        ld   (V_LATCH),a
        ld   hl,(V_ADR)
        ld   a,(V_CODE)
        cp   3
        jr   z,vd_3
        ld   a,h
        sub  $38
        cp   7
        jr   nc,vd_t
        ld   d,h
        or   a
        jr   nz,vd_1
        bit  7,l
        jr   nz,vd_1
        ld   a,l                ; rangees 0 et 1 : HUD
        rrca
        and  $3F
        push hl
        ld   hl,HUD_DE
        cp   (hl)
        jr   nc,vd_4
        ld   (hl),a
vd_4:   inc  hl
        cp   (hl)
        jr   c,vd_5
        ld   (hl),a
vd_5:   pop  hl
vd_1:   ld   a,h
        add  a,NOMS/256-$38
        ld   h,a
        ld   (hl),e
        ld   (NOMS_NEUF),a      ; A <> 0
        ld   e,l
        sub  NOMS/256-(M4EC_SALE&255)
        ld   l,a
        ld   h,M4EC_SALE/256
        ld   (hl),h
        ld   l,e
        ld   h,d
vd_2:   inc  hl
        ld   (V_ADR),hl
        pop  de
        ret
vd_t:   ld   a,(SCENE)           ; motif : garde pour les ecrans fixes seulement
        or   a
        jr   z,vd_2
IFDEF M4EC_NEUF
        ld   (M4EC_NEUF),a
ENDIF
        call seg_decor
        ld   a,h
        inc  h                  ; M4EC_TILES
        cp   $38
        jr   nc,vd_6
        ld   (hl),e
vd_6:   ld   h,a
        call seg_jeu
        jr   vd_2
vd_3:   ld   a,l
        and  31
        push hl
        ld   l,a
        ld   h,CRAM/256
        ld   (hl),e
        pop  hl
        ld   a,1
        ld   (PAL_NEUVE),a
        jr   vd_2

vread:  xor  a
        ld   (V_LATCH),a
        ld   hl,(V_ADR)
        call lit_nom
        inc  hl
        ld   (V_ADR),hl
        ret
; A = octet de VRAM a l'adresse HL. Ne detruit que AF.
lit_nom:
        ld   a,h
        and  $3F
        sub  $38
        cp   7
        jr   nc,ln_1
        push hl
        add  a,NOMS/256
        ld   h,a
        ld   a,(hl)
        pop  hl
        ret
ln_1:   xor  a
        ret

; ---------------------------------------------------------------- routines SMS remplacees
msx_outi32:                     ; 32 OUTI
        push af
        ld   a,(V_CODE)
        cp   3
        jr   z,o32_1
        ld   a,(V_ADR+1)
        cp   $37
        jr   nc,o32_1
        ld   a,(SCENE)
        or   a
        jr   nz,o32_1
        push de
        ld   de,32
        add  hl,de
        push hl
        ld   hl,(V_ADR)
        add  hl,de
        ld   (V_ADR),hl
        pop  hl
        pop  de
        ld   a,b
        sub  32
        ld   b,a
        pop  af
        ret
o32_1:  push de
        ld   e,32
o32_2:  ld   a,(hl)
        inc  hl
        push hl
        call vdata
        pop  hl
        dec  b
        dec  e
        jr   nz,o32_2
        pop  de
        pop  af
        ret
