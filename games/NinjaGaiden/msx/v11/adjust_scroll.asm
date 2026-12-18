; v11 prototype 1 : defilement materiel par le registre d'ajustement R#18 (V9938).
; Entre deux presentations du moteur (environ 8 images), le decor affiche reste fige alors que le defilement SMS avance.
; Ce code rattrape l'ecart en decalant l'affichage de 0 a 7 pixels vers la gauche (H = n) ou de 1 a 8 vers la droite (H = 16 - m).
; Regles (cf. https://map.grauw.nl/articles/scrolling.php) :
;  - R#18 ne doit jamais changer pendant qu'une commande VDP s'execute (corruption de la copie) : on ne l'ecrit que si vdp_busy est au repos ;
;  - les bords gauche/droit suivent le registre : ils prennent la couleur de fond (R#7) ;
;  - ecart au-dela de 24 pixels = discontinuite (changement de scene) : pas de rattrapage (H = 0).
; Points d'accroche (bascule de page, banque 51) : A003 (jp) passe par adj_irq a chaque VBlank, A01B (call eng_dispatch) par adj_disp.
; DISPX = defilement SMS de la page actuellement visible, mis a jour juste avant la bascule (ESTATE = 4 et VDP au repos).
ESTATE   equ $F00E
SN_SX    equ $F081
SMS_SX   equ $F018
DISPX    equ $F0F7
LASTADJ  equ $F0F6
vdp_busy equ $E9DD
FLIP     equ $A67B
ENG_DISP equ $A065
    org $A940
adj_irq:
    ld a,(ESTATE)
    cp $04
    jr nz,ai_c
    call vdp_busy
    jr nz,ai_c
    ld a,(SN_SX)
    ld (DISPX),a
ai_c:
    call adj_core
    jp FLIP
adj_disp:
    call adj_core
    jp ENG_DISP
adj_core:
    call vdp_busy
    ret nz
    ld a,(DISPX)
    neg
    and $FE
    ld b,a
    ld a,(SMS_SX)
    neg
    sub b
    jp m,ac_neg
    cp $19
    jr nc,ac_zero
    cp $08
    jr c,ac_set
    ld a,$07
    jr ac_set
ac_neg:
    neg
    cp $19
    jr nc,ac_zero
    cp $09
    jr c,ac_m
    ld a,$08
ac_m:
    ld b,a
    ld a,$10
    sub b
    and $0F
    jr ac_set
ac_zero:
    xor a
ac_set:
    ld hl,LASTADJ
    cp (hl)
    ret z
    ld (hl),a
    out ($99),a
    ld a,$92
    out ($99),a
    ret
