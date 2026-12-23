; Cadence adaptative en couches. ASM Z80 pur, sans E/S ni appel BIOS.
; Complete adaptive.inc (tout ou rien), qui reste inchange pour ses utilisateurs.
;
; Principe : la logique ne saute jamais. Une image trop chere retarde d'abord la
; couche lourde (bitmap, decor anime), puis la couche de base (defilement, SAT).
;
; Avant inclusion, definir ALAY_BASE : ALAY_SIZE (21) octets de RAM exclusifs.
; Reglages facultatifs :
;   ALAY_CAP       presentations de base sautees de suite, au plus (3)
;   ALAY_DEBT      ticks en retard conserves, 1 a 8 (8)
;   ALAY_AGE       age en ticks a partir duquel la couche lourde est forcee (2)
;   ALAY_FORCE     dette a partir de laquelle le forcage s'arrete (2)
;
; Boucle type :
;   tick:  call alay_tick_wait      ; A = manette de CE tick
;          <logique d'origine, puis ses envois obligatoires (colonne, noms)>
;          call alay_base_go        ; NZ : presenter defilement et sprites
;          <si couche lourde inactive : figer son etat, call alay_heavy_begin>
;   lourd: call alay_heavy_go       ; NZ : executer UN pas court
;          jr z,tick
;          <un pas ; au dernier : publier, call alay_heavy_end>
;          jr lourd
; Sans pas a executer, retourner a alay_tick_wait, qui dort jusqu'au prochain tick.
;
; Les pas bornent le retard ajoute a la logique : viser 1 ms ou moins.
;
; Limites : si la logique seule depasse durablement une image, l'age de la couche
; lourde n'est plus borne. Lire alay_age avant de continuer et refiger l'etat s'il
; est trop vieux. Au-dela de ALAY_DEBT, des ticks sont perdus et comptes.

defc ALAY_SIZE    = 21
defc alay_display = ALAY_BASE       ; VBlanks par seconde
defc alay_game    = ALAY_BASE+1     ; ticks par seconde, <= 2 x alay_display
defc alay_phase   = ALAY_BASE+2
defc alay_due     = ALAY_BASE+3     ; ticks dus, non executes
defc alay_read    = ALAY_BASE+4
defc alay_write   = ALAY_BASE+5
defc alay_streak  = ALAY_BASE+6
defc alay_active  = ALAY_BASE+7     ; couche lourde en cours
defc alay_age     = ALAY_BASE+8     ; ticks depuis l'etat fige
defc alay_held    = ALAY_BASE+9     ; horloge suspendue
defc alay_lost    = ALAY_BASE+10    ; 16 bits : ticks abandonnes, doit rester a 0
defc alay_spare   = ALAY_BASE+12
defc alay_pads    = ALAY_BASE+13    ; 8 lectures de manette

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
    ld b,0
    ld hl,alay_phase
    ld a,(alay_game)
    add a,(hl)
    ld hl,alay_display
alay_vblank_next:
    cp (hl)
    jr c,alay_vblank_done
    sub (hl)
    inc b
    push af
    push hl
    call alay_queue
    pop hl
    pop af
    jr alay_vblank_next
alay_vblank_done:
    ld (alay_phase),a
    ld a,b
    ret

alay_queue:
    ld a,(alay_held)
    or a
    ret nz
    ld hl,alay_due
    ld a,(hl)
    cp ALAY_DEBT
    jr nc,alay_drop
    inc (hl)
    ld hl,alay_write
    ld a,(hl)
    ld e,a
    inc a
    and 7
    ld (hl),a
    ld d,0
    ld hl,alay_pads
    add hl,de
    ld (hl),c
    ret
alay_drop:
    ld hl,(alay_lost)
    inc hl
    ld (alay_lost),hl
    ret

; Attend un tick du, le consomme. Sortie : A = manette memorisee pour ce tick.
; Retour immediat en rattrapage. Rend la main interruptions actives.
; Detruit F, C, DE, HL. Ne pas appeler horloge suspendue.
alay_tick_wait:
    di
    ld hl,alay_due
    ld a,(hl)
    or a
    jr nz,alay_tick_ready
    ei
    halt
    jr alay_tick_wait
alay_tick_ready:
    dec (hl)
    ld hl,alay_read
    ld a,(hl)
    ld e,a
    inc a
    and 7
    ld (hl),a
    ld d,0
    ld hl,alay_pads
    add hl,de
    ld c,(hl)
    ei
    ld hl,alay_age
    inc (hl)
    jr nz,alay_tick_out
    dec (hl)
alay_tick_out:
    ld a,c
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
alay_heavy_go:
    ld a,(alay_active)
    or a
    ret z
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

; Couche lourde publiee. Sortie : A = son retard en ticks sur la logique.
alay_heavy_end:
    xor a
    ld (alay_active),a
    ld a,(alay_age)
    ret

; Chargement ou ecran eteint : le temps qui passe n'est plus une dette.
; Le son reste servi par la valeur rendue par alay_vblank. Detruit A.
alay_suspend:
    ld a,1
    ld (alay_held),a
    ret

; Fin de chargement : repart sans dette, sans ancienne manette. alay_lost est garde.
; Rend la main interruptions actives. Detruit AF, HL.
alay_resume:
    di
    xor a
    ld (alay_due),a
    ld (alay_active),a
    ld (alay_streak),a
    ld (alay_held),a
    ld hl,(alay_write)      ; L = write, H = streak (0)
    ld a,l
    ld (alay_read),a
    ei
    ret
