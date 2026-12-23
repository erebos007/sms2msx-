; Cadence adaptative en couches. ASM Z80 pur, sans E/S ni appel BIOS.
; Complete adaptive.inc (tout ou rien), qui reste inchange pour ses utilisateurs.
;
; Principe : la logique ne saute jamais. Une image trop chere retarde d'abord la
; couche lourde (bitmap, decor anime), puis la couche de base (defilement, SAT).
;
; Avant inclusion, definir ALAY_BASE : ALAY_SIZE (20) octets de RAM exclusifs.
; Reglages facultatifs :
;   ALAY_CAP       presentations de base sautees de suite, au plus (3)
;   ALAY_DEBT      ticks en retard conserves, 1 a 8 (8)
;   ALAY_AGE       age en ticks a partir duquel la couche lourde est forcee (2)
;   ALAY_FORCE     dette a partir de laquelle le forcage s'arrete (2)
;   ALAY_DIRECT    a definir si la couche lourde est dessinee sur la page visible
;                  (decor anime) : pas de page a attendre apres alay_heavy_end
;
; Boucle type :
;   tick:  call alay_tick_wait      ; A = manette de CE tick
;          <logique d'origine, puis ses envois obligatoires (colonne, noms)>
;          call alay_base_go        ; NZ : presenter defilement et sprites
;          <si couche lourde inactive : figer son etat, call alay_heavy_begin>
;   lourd: call alay_heavy_go       ; NZ : executer UN pas court
;          jr z,tick
;          <un pas>
;          jr <pas restants>,lourd
;          <demander la bascule de page>
;          call alay_heavy_end      ; NZ : l'etat dessine est deja depasse
;          jr z,tick
;          <figer l'etat courant>, call alay_heavy_begin, jr lourd
; Le dernier saut est facultatif. Il recupere le temps restant du tick.
;
; Page cachee : apres alay_heavy_end, l'ancienne page visible ne redevient libre
; qu'a la bascule, au VBlank. alay_heavy_go repond Z jusque-la. L'IRQ doit donc
; basculer la page AVANT d'appeler alay_vblank.
; Demander la bascule AVANT alay_heavy_end : dans l'ordre inverse, un VBlank entre
; les deux libererait la page sans l'avoir changee.
;
; Les pas bornent le retard ajoute a la logique : viser 1 ms ou moins.
;
; Limites : si la logique seule depasse durablement une image, l'age de la couche
; lourde n'est plus borne. Lire alay_age avant de continuer et refiger l'etat s'il
; est trop vieux. Au-dela de ALAY_DEBT, des ticks sont perdus et comptes.

defc ALAY_SIZE    = 20
defc alay_display = ALAY_BASE       ; VBlanks par seconde
defc alay_game    = ALAY_BASE+1     ; ticks par seconde, <= 2 x alay_display
defc alay_phase   = ALAY_BASE+2
defc alay_due     = ALAY_BASE+3     ; ticks dus, non executes
defc alay_last    = ALAY_BASE+4     ; indice de la derniere manette rangee
defc alay_pads    = ALAY_BASE+5     ; 8 lectures de manette
defc alay_streak  = ALAY_BASE+13
defc alay_active  = ALAY_BASE+14    ; couche lourde en cours
defc alay_age     = ALAY_BASE+15    ; ticks depuis l'etat fige
defc alay_flip    = ALAY_BASE+16    ; bascule demandee, pas encore faite
defc alay_held    = ALAY_BASE+17    ; horloge suspendue
defc alay_lost    = ALAY_BASE+18    ; 16 bits : ticks abandonnes, doit rester a 0

IFNDEF ALAY_CAP
defc ALAY_CAP = 3
ENDIF
IFNDEF ALAY_DEBT
defc ALAY_DEBT = 8
ENDIF
IFNDEF ALAY_AGE
defc ALAY_AGE = 2
ENDIF
IFNDEF ALAY_FORCE
defc ALAY_FORCE = 2
ENDIF

; B = VBlanks/s, C = ticks/s. L'IRQ ne doit pas encore appeler alay_vblank.
; Detruit AF, HL, DE, BC.
alay_init:
    ld hl,ALAY_BASE
    ld (hl),b
    inc hl
    ld (hl),c
    inc hl
    ld d,h
    ld e,l
    inc de
    ld (hl),0
    ld bc,ALAY_SIZE-3
    ldir
    ret

; Depuis l'IRQ, une fois par VBlank, interruptions coupees.
; Entree : A = manette lue maintenant, format au choix du jeu.
; Sortie : A = ticks devenus dus (0, 1 ou 2) : servir le son autant de fois.
; Le compte est rendu meme horloge suspendue ou dette pleine. Detruit F, BC, DE, HL.
alay_vblank:
    ld c,a
    xor a
    ld (alay_flip),a
    ld d,a
    ld hl,alay_display
    ld e,(hl)
    inc hl
    ld a,(hl)
    inc hl
    add a,(hl)
alay_vblank_next:
    cp e
    jr c,alay_vblank_phase
    sub e
    inc d
    jr alay_vblank_next
alay_vblank_phase:
    ld (hl),a
    ld a,(alay_held)
    or a
    jr nz,alay_vblank_out
    ld b,d
    inc b
    jr alay_queue_test
alay_queue:
    ld hl,alay_due
    ld a,(hl)
    cp ALAY_DEBT
    jr nc,alay_drop
    inc (hl)
    inc hl
    ld a,(hl)
    inc a
    and 7
    ld (hl),a
    inc hl
    add a,l
    ld l,a
    jr nc,alay_queue_put
    inc h
alay_queue_put:
    ld (hl),c
alay_queue_test:
    djnz alay_queue
alay_vblank_out:
    ld a,d
    ret
alay_drop:
    ld hl,(alay_lost)
    inc hl
    ld (alay_lost),hl
    jr alay_queue_test

; Attend un tick du, le consomme. Sortie : A = manette memorisee pour ce tick.
; Retour immediat en rattrapage. Rend la main interruptions actives.
; Detruit F, HL. Ne pas appeler horloge suspendue.
alay_tick_sleep:
    ei
    halt
alay_tick_wait:
    di
    ld hl,alay_due
    ld a,(hl)
    or a
    jr z,alay_tick_sleep
    dec a
    ld (hl),a
    inc hl
    ; Plus ancienne lecture en attente : derniere - ticks encore dus.
    sub (hl)
    neg
    and 7
    inc hl
    add a,l
    ld l,a
    jr nc,alay_tick_pad
    inc h
alay_tick_pad:
    ld a,(hl)
    ei
    ld hl,alay_age
    inc (hl)
    ret nz
    dec (hl)
    ret

; Apres la logique. NZ (A=1) : presenter la couche de base. Z : la sauter.
; Detruit HL.
alay_base_go:
    ld hl,alay_streak
    ld a,(alay_due)
    or a
    jr z,alay_base_yes
    ld a,(hl)
    cp ALAY_CAP
    jr nc,alay_base_yes
    inc (hl)
    xor a
    ret
alay_base_yes:
    ld (hl),0
    ld a,1
    or a
    ret

; L'etat de la couche lourde vient d'etre fige. Detruit A.
alay_heavy_begin:
    xor a
    ld (alay_age),a
    inc a
    ld (alay_active),a
    ret

; NZ : un pas lourd peut partir. Z : rien a faire, ou un tick passe avant.
; Une couche trop agee avance malgre un tick du, tant que la dette reste faible.
; Z aussi tant que la page a dessiner est encore affichee (sauf ALAY_DIRECT).
alay_heavy_go:
    ld a,(alay_active)
    or a
    ret z
IFNDEF ALAY_DIRECT
    ld a,(alay_flip)
    or a
    jr nz,alay_heavy_no
ENDIF
    ld a,(alay_due)
    or a
    jr z,alay_heavy_yes
    cp ALAY_FORCE
    jr nc,alay_heavy_no
    ld a,(alay_age)
    cp ALAY_AGE
    jr nc,alay_heavy_yes
alay_heavy_no:
    xor a
    ret
alay_heavy_yes:
    ld a,1
    or a
    ret

; Couche lourde terminee, bascule demandee. Sortie : A = son retard en ticks sur
; la logique. NZ : la logique a avance depuis l'etat dessine. Detruit F.
alay_heavy_end:
    xor a
    ld (alay_active),a
IFNDEF ALAY_DIRECT
    inc a
    ld (alay_flip),a
ENDIF
    ld a,(alay_age)
    or a
    ret

; Chargement ou ecran eteint : le temps qui passe n'est plus une dette.
; Le son reste servi par la valeur rendue par alay_vblank. Detruit A.
alay_suspend:
    ld a,1
    ld (alay_held),a
    ret

; Fin de chargement : repart sans dette ni couche en cours. alay_lost est garde.
; Rend la main interruptions actives. Detruit AF.
alay_resume:
    di
    xor a
    ld (alay_due),a
    ld (alay_active),a
    ld (alay_streak),a
    ld (alay_flip),a
    ld (alay_held),a
    ei
    ret
