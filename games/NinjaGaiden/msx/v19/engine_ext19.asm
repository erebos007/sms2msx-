; v19 : interface VDP du moteur. Le registre R#15 (selection du registre de statut) reste a 2 pendant toute une session du moteur (appel en $A000 ou $A003, interruptions coupees) :
; les lectures de statut S#2 ne coutent plus qu'un IN au lieu de cinq acces au port. R#15 est remis a 0 a la sortie de la session.
; Code en banque 51 a $AF90 (apres la table v18 de $AE00, qui finit en $AF80), appele depuis le moteur patche par apply_v19.py : entrees $A000 et $A003,
; appels de vdp_busy ($E9DD), eng_vdp_status et appel de la remap de palette ($EAC5).
; En-tete ajoute par apply_v19.py : ENG_LOOP.
ENG_PRESENT equ $A67B
    org $AF90
    jp enter0
    jp enter3
    jp busyf
    jp remapr

; remplace `jp eng_loop` de $A000
enter0:
    call r15_on
    call ENG_LOOP
    jr r15_off

; remplace le saut de $A003 vers la routine de presentation
enter3:
    call r15_on
    call ENG_PRESENT
r15_off:
    xor a
    out ($99),a
    ld a,$8F
    out ($99),a
    ret
r15_on:
    ld a,2
    out ($99),a
    ld a,$8F
    out ($99),a
    ret

; remplace `call $E9DD` : NZ si une commande VDP est en cours (R#15 vaut deja 2)
busyf:
    in a,($99)
    and 1
    ret

; remplace `call $EAC5` : la remap appelle vdp_busy, qui remet R#15 a 0 ; on le remet a 2 au retour
remapr:
    call $EAC5
    jr r15_on
