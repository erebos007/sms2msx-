; Objets SMS en sprites du V9958 (mode 2, 16 x 16). ASM Z80 (z88dk-z80asm), sans appel BIOS, sans rien de propre a un jeu.
; S'utilise avec mode4_bg.inc : decor et objets changent au meme VBlank.
;
; Avant inclusion des deux fichiers, definir :
;   M4SPR_RAM            M4SPR_SIZE octets de RAM exclusifs (880 + M4SPR_PLANS), adresse multiple de 256
;   M4SPR_PLANS          nombre maximal de plans, multiple de 256 (512 par defaut : 1392 octets)
;   M4BG_MODE = $62      sprites 16 x 16
; et fournir m4_bank : place la banque de 16 Ko A en $8000 ; ne detruit que AF.
; Donnees : tools/mode4/convert.py --objets (format : tools/mode4/sprites.py).
;
;   m4spr_init   A       A = banque des poses, les plans suivent. Apres m4bg_load, interruptions coupees
; puis, a chaque pas du jeu, interruptions permises :
;   m4spr_begin  C       C = registre 9 SMS
;   m4spr_put    A,HL,DE pose A, en x = HL et y = DE (signes). Dans l'ordre de priorite : les premiers passent toujours
;   m4spr_pose   BC,HL,DE  la meme chose, BC = adresse de la fiche de la pose (plus de 256 poses : commun.py)
;   m4spr_again          facultatif, apres les m4spr_put. NZ : des blocs manquent, recommencer a m4spr_begin ; les objets
;                        passeront tous en version reduite, pour cette image et les M4SPR_LOW suivantes
;   m4spr_end
;   m4bg_scroll          rend l'ensemble visible au prochain VBlank ou les colonnes sont pretes
;
; Limite du V9958 : 8 plans par ligne. Un objet qui la depasse est pose en version reduite (3 couleurs par ligne), puis
; prive, pour cette image, des seuls blocs de 16 x 16 qui depassent encore. m4spr_cut et m4spr_lost comptent ces cas, modulo 65536.
; Pour que l'omission alterne, inverser l'ordre des objets secondaires quand m4spr_lost change.
;
; Toutes detruisent AF, BC, DE et HL ; m4spr_put aussi IX, DE' et HL'. Elles changent la banque en $8000.
; VRAM, page 1 : motifs $A000-$A7FF, table 0 $B000-$B27F, table 1 $B400-$B67F.

IFNDEF M4SPR_PLANS
defc M4SPR_PLANS = 512
ENDIF
defc M4SPR_SIZE  = M4SPR_PLANS+880

IFNDEF M4SPR_MAP                 ; autre adresse, multiple de 256 : la RAM en M4SPR_RAM reste comptee avec M4SPR_PLANS = 0
defc M4SPR_MAP   = M4SPR_RAM
defc M4SPR_MAPN  = M4SPR_PLANS
ENDIF
defc m4spr_map   = M4SPR_MAP            ; plan -> case de motif, $FF = absent
IFNDEF M4SPR_LOW
defc M4SPR_LOW   = 25           ; images faites en versions reduites apres un manque
ENDIF
defc m4spr_age   = M4SPR_RAM+M4SPR_PLANS        ; case -> derniere image construite qui s'en sert
defc m4spr_idl   = M4SPR_RAM+M4SPR_PLANS+64        ; case -> plan
defc m4spr_idh   = M4SPR_RAM+M4SPR_PLANS+128
defc m4spr_own   = M4SPR_RAM+M4SPR_PLANS+256        ; par table, par sprite : plan dont les couleurs sont en VRAM
defc m4spr_sat   = M4SPR_RAM+M4SPR_PLANS+384        ; attributs en construction
defc m4spr_buf   = M4SPR_RAM+M4SPR_PLANS+512       ; blocs de l'objet : Y, X, EC, plans, numero (u16)
defc m4spr_front = M4SPR_RAM+M4SPR_PLANS+632       ; table affichee
defc m4spr_fid   = M4SPR_RAM+M4SPR_PLANS+633       ; image construite affichee
defc m4spr_cur   = M4SPR_RAM+M4SPR_PLANS+634       ; image en construction
defc m4spr_rdy   = M4SPR_RAM+M4SPR_PLANS+635
defc m4spr_n     = M4SPR_RAM+M4SPR_PLANS+636       ; plans poses
defc m4spr_y0    = M4SPR_RAM+M4SPR_PLANS+637
defc m4spr_next  = M4SPR_RAM+M4SPR_PLANS+638       ; derniere case attribuee
defc m4spr_bank  = M4SPR_RAM+M4SPR_PLANS+639
defc m4spr_x     = M4SPR_RAM+M4SPR_PLANS+640
defc m4spr_y     = M4SPR_RAM+M4SPR_PLANS+642
defc m4spr_blk   = M4SPR_RAM+M4SPR_PLANS+644       ; blocs retenus
defc m4spr_ptr   = M4SPR_RAM+M4SPR_PLANS+645       ; version en cours de lecture
defc m4spr_tot   = M4SPR_RAM+M4SPR_PLANS+647       ; m4spr_n, avec l'objet en cours
defc m4spr_cut   = M4SPR_RAM+M4SPR_PLANS+648
defc m4spr_lost  = M4SPR_RAM+M4SPR_PLANS+650
defc m4spr_try   = M4SPR_RAM+M4SPR_PLANS+652
defc m4spr_nl    = M4SPR_RAM+M4SPR_PLANS+653       ; blocs poses dans l'image
defc m4spr_nl0   = M4SPR_RAM+M4SPR_PLANS+654       ; idem avant l'objet en cours
defc m4spr_ec    = M4SPR_RAM+M4SPR_PLANS+655
defc m4spr_miss  = M4SPR_RAM+M4SPR_PLANS+656       ; 1 = bloc retire de l'objet en cours
defc m4spr_low   = M4SPR_RAM+M4SPR_PLANS+657       ; images restant a faire en versions reduites
defc m4spr_was   = M4SPR_RAM+M4SPR_PLANS+658       ; m4spr_lost au debut de l'image
defc m4spr_cbk   = M4SPR_RAM+M4SPR_PLANS+659       ; premiere banque des couleurs
defc m4spr_nc    = M4SPR_RAM+M4SPR_PLANS+660       ; couleurs a envoyer en fin d'image : nombre, puis sprites (2 x sprite + 64 x table)
defc m4spr_lc    = M4SPR_RAM+M4SPR_PLANS+661
defc m4spr_lst   = M4SPR_RAM+M4SPR_PLANS+768       ; par bloc pose : y + 16, plans, plans presents sur sa premiere ligne

m4spr_init:
        ld   (m4spr_bank),a
        ld   c,a
        call m4_bank
        ld   a,($BFFF)          ; nombre de banques de motifs
        add  a,c
        inc  a
        ld   (m4spr_cbk),a
        ld   hl,m4spr_map
        ld   de,m4spr_map+1
        ld   bc,M4SPR_MAPN-1
        ld   (hl),$FF
        ldir
        ld   hl,m4spr_age
        ld   de,m4spr_age+1
        ld   bc,m4spr_bank-m4spr_age-1
        ld   (hl),0
        ldir
        ld   hl,m4spr_idh
        ld   de,m4spr_idh+1
        ld   bc,m4spr_sat-m4spr_idh-1
        ld   (hl),$FF
        ldir
        ld   hl,0
        ld   (m4spr_cut),hl
        ld   (m4spr_lost),hl
        xor  a
        ld   (m4spr_miss),a
        ld   (m4spr_low),a
        ld   (m4spr_nc),a
        ld   a,1                ; differe de m4spr_age : toutes les cases sont libres
        ld   (m4spr_fid),a
        ld   de,$3200           ; deux tables vides
        call m4spr_stop
        ld   de,$3600
        call m4spr_stop
        ld   a,6
        ld   b,$14              ; motifs en $A000
        call m4bg_wreg
        ld   a,11
        ld   b,1
        call m4bg_wreg
        ld   a,5
        ld   b,$67
        call m4bg_wreg
        ld   a,8
        ld   b,$28              ; sprites actifs, couleur 0 pleine
        jp   m4bg_wreg

m4spr_stop:
        call m4spr_va
        ld   a,216
        out  ($98),a
        ret

; Ecriture en VRAM a $8000 + DE. Preserve BC, DE et HL.
m4spr_vram:
        di
        call m4spr_va
        ei
        ret
m4spr_va:
        ld   a,2
        out  ($99),a
        ld   a,$8E
        out  ($99),a
        ld   a,e
        out  ($99),a
        ld   a,d
        or   $40
        out  ($99),a
        ret

; ---------------------------------------------------------------- debut d'image
m4spr_begin:
        push bc
        call m4spr_couls        ; image recommencee : ses couleurs sont notees comme envoyees
        pop  bc
        di
        xor  a                  ; retire une image prete mais pas encore montree
        ld   (m4bg_dirty),a
        ld   (m4spr_rdy),a
        ei
        ld   (m4spr_n),a
        ld   (m4spr_nl),a
        ld   a,c
        sub  17
        ld   (m4spr_y0),a
        ld   a,(m4spr_lost)
        ld   (m4spr_was),a
        ld   hl,m4spr_low
        ld   a,(hl)
        or   a
        jr   z,m4spr_b2
        dec  (hl)
m4spr_b2:
        ld   a,(m4spr_fid)
        ld   c,a
        ld   hl,m4spr_cur
m4spr_b1:
        inc  (hl)
        jr   z,m4spr_b1
        ld   a,(hl)
        cp   c
        jr   z,m4spr_b1
        ret

; ---------------------------------------------------------------- un objet
m4spr_put:
        push hl
        ld   l,a
        ld   h,$40
        add  hl,hl              ; $8000 + 2 x pose
        ld   a,(m4spr_bank)
        call m4_bank
        ld   c,(hl)
        inc  hl
        ld   b,(hl)
        pop  hl
m4spr_pose:
IFDEF M4PAG_RAM
        ld   a,(m4pag_sn)       ; R#18 deplace aussi les sprites
        or   a
        jr   z,m4spr_o1
        push de
        ld   e,a
        rla
        sbc  a,a
        ld   d,a
        add  hl,de
        pop  de
m4spr_o1:
ENDIF
        ld   (m4spr_x),hl
        ld   hl,16
        add  hl,de
        ld   (m4spr_y),hl       ; y + 16
        ld   a,(m4spr_bank)
        call m4_bank
        ld   h,b
        ld   l,c
        ld   a,(m4spr_low)
        or   a
        jp   nz,m4spr_p2        ; image en versions reduites
        ld   a,2
m4spr_p1:
        ld   (m4spr_try),a
        ld   (m4spr_ptr),hl
        ld   a,(m4spr_nl)
        ld   (m4spr_nl0),a
        ld   a,(m4spr_n)
        ld   (m4spr_tot),a
        xor  a
        ld   (m4spr_blk),a
        ld   b,(hl)
        inc  hl
        ex   de,hl              ; DE = donnees des blocs, B = blocs restants
        ld   a,(m4spr_y0)
        ld   ixl,a
        ld   hl,m4spr_buf       ; aligne sur 256
        exx                     ; BC' = x, DE' = y + 16 de l'objet, pour tous ses blocs
        ld   bc,(m4spr_x)
        ld   de,(m4spr_y)
        exx
m4spr_r1:
        ld   a,(de)             ; dy
        inc  de
        exx
        ld   l,a
        rla
        sbc  a,a
        ld   h,a
        add  hl,de              ; 1 a 207 si visible
        ld   a,h
        or   a
        ld   a,l
        exx
        jp   nz,m4spr_r8
        dec  a
        cp   207
        jp   nc,m4spr_r8
        inc  a
        ld   c,a
        add  a,ixl              ; m4spr_y0, deja moins 17
        cp   216                ; 216 arreterait la table
        jr   nz,m4spr_r2
        inc  a
m4spr_r2:
        ld   (hl),a
        ld   a,(de)             ; dx
        exx
        ld   l,a
        rla
        sbc  a,a
        ld   h,a
        add  hl,bc
        ld   a,h
        or   a
        jr   z,m4spr_r3
        inc  a
        jp   nz,m4spr_r7
        ld   a,l                ; x negatif : bit EC, 32 pixels vers la gauche
        cp   $F1
        jp   c,m4spr_r7
        add  a,32
        ld   l,a
        ld   h,$80
m4spr_r3:
        ld   a,l
        exx
        inc  l
        ld   (hl),a             ; X
        exx
        ld   a,h
        exx
        inc  l
        ld   (hl),a             ; EC
        inc  l
        inc  de
        ld   a,(de)
        ld   (hl),a             ; plans
        ld   ixh,a
        inc  l
        inc  de
        ld   a,(de)
        ld   (hl),a
        inc  l
        inc  de
        ld   a,(de)
        ld   (hl),a
        inc  l
        inc  de
        push bc
        push de
        push hl
        ld   e,ixh
        ld   d,e                ; D = plans sur la premiere ligne du bloc ; bit 7 = depassement
        ld   a,(m4spr_tot)
        add  a,e
        ld   (m4spr_tot),a
        cp   33                 ; 32 plans par image
        jr   c,m4spr_r4
        set  7,d
m4spr_r4:
        ; Le maximum par ligne est toujours atteint sur la premiere ligne d'un bloc : il suffit de tenir celles-la.
        ld   hl,m4spr_lst
        ld   a,(m4spr_nl)
        or   a
        jr   z,m4spr_w6
        ld   b,a
m4spr_w1:
        ld   a,(hl)
        inc  l
        sub  c
        cp   16
        jr   c,m4spr_w2
        cp   241
        jr   c,m4spr_w4
        ld   a,d                ; bloc commence plus haut : present sur notre premiere ligne
        add  a,(hl)
        ld   d,a
m4spr_w4:
        inc  l
        inc  l
        djnz m4spr_w1
        jr   m4spr_w6
m4spr_w2:
        or   a
        jr   nz,m4spr_w3
        ld   a,d                ; meme ligne
        add  a,(hl)
        ld   d,a
m4spr_w3:
        inc  l
        ld   a,(hl)             ; nous sommes presents sur la sienne
        add  a,e
        ld   (hl),a
        inc  l
        cp   9
        jr   c,m4spr_w5
        set  7,d
m4spr_w5:
        djnz m4spr_w1
m4spr_w6:
        ld   (hl),c
        inc  l
        ld   (hl),e
        inc  l
        ld   (hl),d
        ld   hl,m4spr_nl
        inc  (hl)
        ld   a,d
        cp   9
        jr   nc,m4spr_over
        ld   hl,m4spr_blk
        inc  (hl)
        pop  hl
        pop  de
        pop  bc
        dec  b
        jp   nz,m4spr_r1
        jp   m4spr_emit
m4spr_r7:
        exx
m4spr_r8:                       ; bloc hors ecran : DE est sur dx
        inc  de
        inc  de
        inc  de
        inc  de
        dec  b
        jp   nz,m4spr_r1
        jp   m4spr_emit

m4spr_over:                     ; trop de plans : annule, puis version reduite
        ld   a,(m4spr_try)
        dec  a
        jp   nz,m4spr_u0
IFDEF M4MOB_RAM
        ld   a,(m4mob_sec)
        cp   2
        jr   nz,m4spr_v1
        pop  hl                 ; salle en secours : l'objet entier ira en bitmap
        pop  hl
        pop  hl
m4spr_v2:
        call m4spr_undo
        ld   a,(m4spr_nl0)
        ld   hl,m4spr_nl
        cp   (hl)
        jr   nz,m4spr_v2
        ld   a,1
        ld   (m4mob_ref),a
        ret
m4spr_v1:
ENDIF
        ; deja reduite : retire ce bloc seulement
        call m4spr_undo
        ld   a,(m4spr_tot)
        sub  e
        ld   (m4spr_tot),a
        ld   a,1
        ld   (m4spr_miss),a
        pop  hl
        ld   a,l
        sub  6                  ; sa place resservira
        ld   l,a
        pop  de
        pop  bc
        dec  b
        jp   nz,m4spr_r1
        jp   m4spr_emit
m4spr_u0:
        pop  hl
        pop  hl
        pop  hl
m4spr_u1:
        call m4spr_undo
        ld   a,(m4spr_nl0)
        ld   hl,m4spr_nl
        cp   (hl)
        jr   nz,m4spr_u1
        ld   hl,(m4spr_cut)
        inc  hl
        ld   (m4spr_cut),hl
        ld   hl,(m4spr_ptr)
m4spr_p2:
        ld   e,(hl)
        inc  hl
        ld   d,0
        add  hl,de
        add  hl,de
        add  hl,de
        add  hl,de
        add  hl,de
        ld   a,1
        jp   m4spr_p1

; Retire le dernier bloc compte. Rend E = ses plans.
m4spr_undo:
        ld   hl,m4spr_nl
        dec  (hl)
        ld   a,(hl)
        ld   b,a
        ld   e,a
        add  a,a
        add  a,e
        ld   l,a                ; m4spr_lst est aligne
        ld   h,m4spr_lst/256
        ld   c,(hl)
        inc  l
        ld   e,(hl)
        ld   a,b
        or   a
        jr   z,m4spr_u4
        ld   l,0
m4spr_u2:
        ld   a,(hl)
        inc  l
        inc  l
        sub  c
        cp   16
        jr   nc,m4spr_u3
        ld   a,(hl)
        sub  e
        ld   (hl),a
m4spr_u3:
        inc  l
        djnz m4spr_u2
m4spr_u4:
        ret

; ---------------------------------------------------------------- pose les blocs retenus
; C = 64 x table cachee + 2 x sprite ; HL' = attributs, D' = Y, E' = X
m4spr_emit:
        ld   hl,m4spr_miss
        ld   a,(hl)
        or   a
        jr   z,m4spr_e1
        ld   (hl),0
        ld   hl,(m4spr_lost)
        inc  hl
        ld   (m4spr_lost),hl
m4spr_e1:
        ld   a,(m4spr_blk)
        or   a
        ret  z
        ld   a,(m4spr_n)
        add  a,a
        ld   c,a
        add  a,a
        add  a,m4spr_sat & 255
        exx
        ld   l,a
        ld   h,m4spr_sat/256
        exx
        ld   a,(m4spr_front)
        xor  1
        rrca
        rrca
        or   c
        ld   c,a
        ld   a,(m4spr_tot)
        ld   (m4spr_n),a
        ld   ix,m4spr_buf
m4spr_e2:
        exx
        ld   d,(ix+0)
        ld   e,(ix+1)
        exx
        ld   a,(ix+2)
        ld   (m4spr_ec),a
        ld   b,(ix+3)
        ld   e,(ix+4)
        ld   d,(ix+5)           ; DE = plan
m4spr_e3:
        ld   hl,m4spr_map
        add  hl,de
        ld   a,(hl)
        cp   $FF
        jr   z,m4spr_e7
        ld   l,a
        ld   h,m4spr_age/256
        ld   a,(m4spr_cur)
        ld   (hl),a
        ld   a,l
m4spr_e4:
        add  a,a
        add  a,a
        exx
        ld   (hl),d
        inc  l
        ld   (hl),e
        inc  l
        ld   (hl),a
        inc  l
        inc  l
        exx
        ld   l,c                ; couleurs deja en place dans la table cachee ?
        ld   h,m4spr_own/256
        ld   a,(m4spr_ec)
        or   d
        cp   (hl)
        jr   nz,m4spr_e8
        inc  l
        ld   a,e
        cp   (hl)
        jr   nz,m4spr_e9
m4spr_e5:
        inc  c
        inc  c
        inc  de
        djnz m4spr_e3
        ld   de,6
        add  ix,de
        ld   a,(m4bg_qn)        ; le decor avance pendant ce temps, s'il a quelque chose a faire
IFDEF M4MOB_RAM
        ld   hl,m4mob_busy
        or   (hl)
ELSE
        or   a
ENDIF
IFDEF M4ANI_RAM
        jr   nz,m4spr_e6
        ld   a,(m4ani_late)
        cp   M4ANI_LATE
        jr   c,m4spr_ea
ELSE
        jr   z,m4spr_ea
ENDIF
m4spr_e6:
        push bc
        call m4bg_pump
        pop  bc
m4spr_ea:
        ld   hl,m4spr_blk
        dec  (hl)
        jr   nz,m4spr_e2
        ret
m4spr_e7:
        call m4spr_slot
        jr   m4spr_e4
m4spr_e8:
        ld   (hl),a
        inc  l
m4spr_e9:
        ld   (hl),e
        ld   hl,m4spr_nc
        ld   a,(hl)
        inc  (hl)
        add  a,m4spr_lc & 255
        ld   l,a
        ld   (hl),c
        jr   m4spr_e5

; Plan DE -> HL = son motif, banque en place
m4spr_data:
        ld   a,d
        srl  a
        ld   hl,m4spr_bank
        add  a,(hl)
        inc  a
        call m4_bank
        ld   l,e
        ld   a,d
        and  1
        or   4                  ; ($400 + (DE & 511)) x 32
        ld   h,a
        add  hl,hl
        jr   m4spr_x16
; Plan DE -> HL = ses couleurs, banque en place
m4spr_datc:
        ld   a,d
        srl  a
        srl  a
        ld   hl,m4spr_cbk
        add  a,(hl)
        call m4_bank
        ld   l,e
        ld   a,d
        and  3
        or   8                  ; ($800 + (DE & 1023)) x 16
        ld   h,a
m4spr_x16:
        add  hl,hl
        add  hl,hl
        add  hl,hl
        add  hl,hl
        ret

; Envoie les couleurs notees par m4spr_emit. Deux sprites qui se suivent, avec deux plans qui se suivent, partent d'un trait :
; ni adresse, ni banque a refaire. HL' = m4spr_lc, B' = reste, C' = sprite attendu ; DE = plan attendu, bit 7 de D = EC.
m4spr_couls:
        ld   hl,m4spr_nc
        ld   a,(hl)
        or   a
        ret  z
        ld   (hl),0
IFDEF CPU_RAPIDE
        ld   b,a
        ld   a,1                ; 16 octets de suite : plus vite a 3,58 MHz (cpu_rapide.inc)
        out  ($41),a
        ld   a,b
ENDIF
        ld   de,$FFFF
        exx
        ld   b,a
        ld   c,$FF
        ld   hl,m4spr_lc
m4spr_k1:
        ld   a,(hl)             ; 2 x sprite + 64 x table
        inc  l
        cp   c
        ld   c,a
        jr   z,m4spr_k2
        rrca                    ; $3000 + $400 x table + 16 x sprite, bit 6 : ecriture
        rrca
        rrca
        rrca
        rrca
        ld   d,a
        and  $F8
        ld   e,a
        ld   a,d
        and  1
        bit  6,c
        jr   z,m4spr_k3
        or   4
m4spr_k3:
        or   $70
        ld   d,a
        ld   a,2
        di
        out  ($99),a
        ld   a,$8E
        out  ($99),a
        ld   a,e
        out  ($99),a
        ld   a,d
        out  ($99),a
        ei
m4spr_k2:
        ld   e,c
        ld   d,m4spr_own/256
        ld   a,(de)
        inc  e
        exx
        ld   b,a
        exx
        ld   a,(de)
        exx
        cp   e
        jr   nz,m4spr_k4
        ld   a,b
        cp   d
        jr   z,m4spr_k5
        ld   a,e
m4spr_k4:
        ld   e,a
        ld   d,b
        push de
        res  7,d
        call m4spr_datc
        pop  de
m4spr_k5:
        ld   bc,$0098
        bit  7,d
        jr   nz,m4spr_k6
        outi
        outi
        outi
        outi
        outi
        outi
        outi
        outi
        outi
        outi
        outi
        outi
        outi
        outi
        outi
        outi
m4spr_k7:
        inc  e
        jr   nz,m4spr_k8
        ld   d,$FF              ; autre banque peut-etre : refaire l'adresse
m4spr_k8:
        exx
        inc  c
        inc  c
        djnz m4spr_k1
IFDEF CPU_RAPIDE
        xor  a
        out  ($41),a
ENDIF
        ret
m4spr_k6:                       ; bit EC a ajouter a chaque ligne
        ld   b,16
m4spr_k9:
        ld   a,(hl)
        or   $80
        out  ($98),a
        inc  hl
        djnz m4spr_k9
        jr   m4spr_k7

; Plan DE absent de la VRAM (HL = m4spr_map + DE) -> A = case attribuee, motif envoye. Preserve BC et DE.
m4spr_slot:
        push bc
        push hl
        ld   a,(m4spr_cur)
        ld   b,a
        ld   a,(m4spr_fid)
        ld   c,a
        ld   a,(m4spr_next)
        ld   h,m4spr_age/256
m4spr_s2:                       ; case ni affichee ni deja prise : 64 cases pour 2 x 32 plans, il y en a toujours une
        inc  a
        and  63
        ld   l,a                ; m4spr_age est aligne
        ld   a,(hl)
        cp   b
        jr   z,m4spr_s3
        cp   c
        jr   nz,m4spr_s4
m4spr_s3:
        ld   a,l
        jr   m4spr_s2
m4spr_s4:
        ld   (hl),b
        ld   a,l
        ld   (m4spr_next),a
        ld   c,a
        add  a,m4spr_idl & 255
        ld   l,a
        ld   a,(hl)             ; oublie l'ancien plan
        ld   (hl),e
        ld   b,a
        ld   a,l
        add  a,64
        ld   l,a
        ld   a,(hl)
        ld   (hl),d
        cp   $FF
        jr   z,m4spr_s5
        add  a,m4spr_map/256
        ld   h,a
        ld   l,b
        ld   (hl),$FF
m4spr_s5:
        pop  hl
        ld   (hl),c
        push bc
        push de
        call m4spr_data
        ld   a,c                ; VRAM $A000 + 32 x case
        rrca
        rrca
        rrca
        ld   d,a
        and  $E0
        ld   e,a
        ld   a,d
        and  $07
        or   $20
        ld   d,a
        call m4spr_vram
        ld   c,$98
IFDEF CPU_RAPIDE
        ld   a,1                ; 32 octets de suite : plus vite a 3,58 MHz (cpu_rapide.inc)
        out  ($41),a
ENDIF
        call m4spr_o16
        call m4spr_o16
IFDEF CPU_RAPIDE
        xor  a
        out  ($41),a
ENDIF
        pop  de
        pop  bc
        ld   a,c
        pop  bc
        ret

m4spr_o16:
        outi
        outi
        outi
        outi
        outi
        outi
        outi
        outi
        outi
        outi
        outi
        outi
        outi
        outi
        outi
        outi
        ret

; ---------------------------------------------------------------- fin d'image : attributs vers la table cachee
; Rend NZ s'il manque un bloc a cette image et que des versions reduites partout peuvent l'eviter
m4spr_again:
        ld   a,(m4spr_lost)
        ld   hl,m4spr_was
        sub  (hl)
        ret  z
        ld   hl,m4spr_low
        ld   a,(hl)
        ld   (hl),M4SPR_LOW+1
        or   a
        jr   z,m4spr_a1
        xor  a                  ; elles y etaient deja
        ret
m4spr_a1:
        inc  a
        ret

m4spr_end:
        call m4spr_couls
        ld   de,$3200
        ld   a,(m4spr_front)
        or   a
        jr   nz,m4spr_f1
        ld   d,$36
m4spr_f1:
        call m4spr_vram
        ld   a,(m4spr_n)
        ld   hl,m4spr_sat
        ld   c,$98
        or   a
        jr   z,m4spr_f3
        ld   e,a
m4spr_f2:
        outi
        outi
        outi
        outi
        dec  e
        jr   nz,m4spr_f2
        cp   32
        jr   z,m4spr_f4
m4spr_f3:
        ld   a,216
        out  ($98),a
m4spr_f4:
        ld   a,1
        ld   (m4spr_rdy),a
        ret

; Appele par m4bg_vblank quand le defilement demande est montre
m4spr_flip:
        ld   a,(m4spr_rdy)
        or   a
        ret  z
        xor  a
        ld   (m4spr_rdy),a
        ld   a,(m4spr_cur)
        ld   (m4spr_fid),a
        ld   a,(m4spr_front)
        xor  1
        ld   (m4spr_front),a
        add  a,a
        add  a,a
        add  a,a
        or   $67
        ld   b,a
        ld   a,5
        jp   m4bg_wreg
