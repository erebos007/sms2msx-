; Interruption : ligne du HUD ou changement de palette, VBlank, touche Echap, puis musique du jeu.
; Un tour de musique est du a chaque VBlank ; s'il deborde, le suivant est rattrape au lieu d'etre perdu : la musique et
; le jeu gardent la vitesse d'origine meme quand des images sautent.
; A definir : DUS (pas de jeu dus, 5 au plus), PRET et VU (numeros d'image, pour les mesures), RETARD_LIGNE,
; SON_BANQUE et SON_JEU (banque SMS et adresse de la routine de musique du jeu), son_envoi, msx_fin, SCENE.
; Sans mode4_pag.inc (M4PAG_RAM non defini), ses appels ne sont pas assembles.

; ---------------------------------------------------------------- interruption
msx_isr:
        push af
        push bc
        push de
        push hl
        ld   a,B_MOTEUR
        call page1_a
        ld   a,(SCENE)
        or   a
        jr   nz,isr_e
IFDEF M4PAG_RAM
        call m4pag_vite
        jp   z,isr_fin
ENDIF
        ld   b,RETARD_LIGNE-4   ; m4bg_line est regle sur le delai du BIOS
isr_1:  djnz isr_1
        call m4bg_line
        jr   isr_s
isr_e:  ld   a,B_SCENES         ; ecran fixe : peut-etre le changement de palette en cours d'image
        call page1_a
        call m4ec_isr
        ld   b,a
        ld   a,B_MOTEUR
        call page1_a
        ld   a,b
        jr   isr_v
isr_s:  in   a,($99)
isr_v:  rla
        jp   nc,isr_fin
        ld   hl,DUS
        ld   a,(hl)
        cp   5
        jr   nc,isr_2
        inc  (hl)
isr_2:  in   a,($AA)            ; Echap : retour au menu
        ld   b,a
        and  $F0
        or   7
        out  ($AA),a
        in   a,($A9)
        ld   c,a
        ld   a,b
        out  ($AA),a
        bit  2,c
        jp   z,msx_fin
        ex   af,af'
        push af
        exx
        push bc
        push de
        push hl
        push ix
        push iy
        ld   a,(SCENE)
        or   a
        jr   nz,vb_fin
        ld   a,(m4bg_dirty)
        push af
        call m4bg_vblank
        pop  af
        ld   hl,m4bg_dirty
        sub  (hl)               ; 1 si une image vient d'etre montree
        jr   z,vb_fin
        ld   hl,(PRET)
        ld   (VU),hl
vb_fin:
        ld   hl,son_du
        inc  (hl)
        ld   a,(hl)
        dec  a
        jr   nz,vb_sans         ; la musique de l'image d'avant n'est pas finie : elle fera ce tour ensuite
IFDEF CPU_RAPIDE
        inc  a                  ; 3,58 MHz pour la musique : la puce FM a ses delais (cpu_rapide.inc)
        out  ($41),a
ENDIF
        ld   a,(P1)
        ld   b,a
        ld   a,(P2)
        ld   c,a
        push bc
        ld   a,(BANQUE2)
        push af
        ld   a,(SEG)
        push af
        call seg_jeu
        ld   a,SON_BANQUE
        call msx_bank_a
vb_son: ld   a,B_SMS1
        call page1
        ei
        call SON_JEU              ; musique et bruitages
        ld   a,B_MOTEUR
        call page1
        call son_envoi
sn_fait:
        di
        ld   hl,son_du
        dec  (hl)
        jr   nz,vb_son
IFDEF M4PAG_RAM
        ld   a,(SCENE)
        or   a
        call z,m4pag_fin
ENDIF
        pop  af
        call seg_a
        pop  af
        ld   (BANQUE2),a
        pop  bc
        ld   a,c
        call m4_bank
        ld   a,b
        ld   (P1),a
IFDEF CPU_RAPIDE
        xor  a
        out  ($41),a
ENDIF
vb_sans:
        pop  iy
        pop  ix
        pop  hl
        pop  de
        pop  bc
        exx
        pop  af
        ex   af,af'
isr_fin:
        ld   a,(P1)
        call page1_a
        pop  hl
        pop  de
        pop  bc
        pop  af
        ei
        ret

son_du: defb 0                  ; tours de musique dus
        include "manette_sms.inc"
        include "sn76489.inc"
