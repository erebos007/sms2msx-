; Charge synthetique pour adaptive_layers.inc. Aucun code ni actif de jeu.
; Marques lues par openMSX : $2C tick (A = manette), $2D couche de base,
; $2E couche lourde publiee (A = retard en ticks), $2F ticks dus dans l'IRQ,
; $2B debut d'un pas lourd.
defc ALAY_BASE = $c200
defc mode   = $c101     ; 1 = tout ou rien, 2 = couches, 3 = couches avec reprise
defc load   = $c102     ; 0 = table, 1 = pointe rattrapable, 2 = surcharge, 3 = chargement
defc heavy  = $c103     ; pas lourds de 1 ms par mise a jour, 0 = aucune
defc ticks  = $c104     ; 16 bits
defc vcount = $c106
defc left   = $c107
defc rate_d = $c108
defc rate_g = $c109
org $4000
start:
    defb 'A','B'
    defw entry
    defs 12
entry:
    ld sp,$f000
    ld a,$a5
    ld ($c100),a
ready:
    ld a,(mode)
    or a
    jr z,ready
    ld a,(rate_d)
    ld b,a
    ld a,(rate_g)
    ld c,a
    call alay_init
    xor a
    ld (vcount),a
    ld hl,0
    ld (ticks),hl
    di
    ld a,$c3
    ld ($fd9f),a
    ld hl,irq
    ld ($fda0),hl
    ei
measure_start:
    ld a,(heavy)
    ld (left),a
tick:
    call alay_tick_wait
    out ($2c),a
    call logic
    ld hl,(ticks)
    inc hl
    ld (ticks),hl
    call alay_base_go
    jr z,no_base
    ld a,25                 ; couche de base : 2,5 ms
    call busy
    ld a,(mode)
    dec a
    call z,whole_heavy
    out ($2d),a
no_base:
    ld a,(mode)
    dec a
    jr z,tick
    ld a,(heavy)
    or a
    jr z,tick
    ld a,(alay_active)
    or a
    call z,alay_heavy_begin
step:
    call alay_heavy_go
    jr z,tick
    out ($2b),a
    ld a,10
    call busy
    ld hl,left
    dec (hl)
    jr nz,step
    ld a,(heavy)
    ld (hl),a
    ld a,(alay_age)
    out ($2e),a             ; bascule demandee avant alay_heavy_end
    call alay_heavy_end
    jp z,tick
    ld a,(mode)
    cp 3
    jp nz,tick
    call alay_heavy_begin
    jr step

whole_heavy:
    ld a,(heavy)
    or a
    ret z
    ld b,a
whole_flip:
    ld a,(alay_flip)        ; meme contrainte de page que les couches
    or a
    jr nz,whole_flip
whole_step:
    ld a,10
    push bc
    call busy
    pop bc
    djnz whole_step
    ld a,1
    ld (alay_flip),a
    ret

logic:
    ld a,(load)
    or a
    jr nz,logic_peak
logic_table:
    ld hl,costs
    ld a,(ticks)
    ld e,a
    ld d,0
    add hl,de
    ld a,(hl)
    jp busy
logic_peak:
    ld hl,(ticks)
    ld de,100
    or a
    sbc hl,de
    jr c,logic_table
    ld a,h
    or a
    jr nz,logic_table
    ld a,(load)
    cp 3
    jr z,logic_load
    cp 2
    ld a,l
    jr z,logic_over
    cp 20                   ; 20 ticks de 24 ms
    jr nc,logic_table
    ld a,215
    call busy
    ld a,25
    jp busy
logic_over:
    cp 40                   ; 40 ticks de 30 ms
    jr nc,logic_table
    ld a,250
    call busy
    ld a,50
    jp busy
logic_load:
    ld a,l
    or a
    jr nz,logic_table
    call alay_suspend
    ld b,20                 ; 500 ms ecran eteint
logic_wait:
    push bc
    ld a,250
    call busy
    pop bc
    djnz logic_wait
    jp alay_resume

; A = dixiemes de milliseconde (360 T par tour, attentes M1 comprises).
busy:
    or a
    ret z
busy_unit:
    ld b,24
busy_loop:
    djnz busy_loop
    nop
    dec a
    jp nz,busy_unit
    ret

irq:
    ld hl,vcount
    ld a,(hl)
    inc (hl)
    call alay_vblank
    out ($2f),a
    ret

include "src/backend/msx2/adaptive_layers.inc"

; Couts de logique mesures sur 256 ticks consecutifs d'un jeu SMS a 50 Hz, en 0,1 ms.
costs:
    defb 131,100,78,62,140,77,81,65,144,87,77,62,131,94,76,62
    defb 128,84,67,54,74,65,63,52,63,71,62,52,62,70,61,52
    defb 76,68,70,70,133,83,75,55,128,80,74,55,136,78,72,60
    defb 136,76,74,60,127,87,77,64,140,103,80,64,132,106,80,64
    defb 147,81,73,71,150,77,77,64,133,97,78,64,143,74,29,28
    defb 17,17,18,18,23,18,19,23,32,73,64,96,148,82,72,91
    defb 139,94,67,92,138,88,64,97,149,82,64,88,76,70,62,75
    defb 73,69,62,74,81,68,61,73,76,69,64,89,115,78,64,88
    defb 142,78,64,87,133,81,65,89,135,76,62,86,78,70,62,80
    defb 80,75,64,77,80,72,64,94,83,84,104,96,87,85,103,97
    defb 87,84,103,97,93,84,102,96,32,20,17,17,18,18,23,27
    defb 17,22,30,76,73,78,138,105,86,64,140,110,93,64,139,103
    defb 88,67,142,99,80,64,87,82,73,61,83,76,70,61,80,83
    defb 71,61,76,85,72,61,91,114,77,64,92,130,80,65,93,137
    defb 93,65,93,131,78,63,86,72,69,61,79,83,75,63,79,76
    defb 74,61,89,78,77,64,135,99,83,64,133,92,82,65,140,103
    defs $8000-$
