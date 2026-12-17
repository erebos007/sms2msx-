; ============================================================================
; Tuiles pre-converties : banques miroir de la ROM (voir tools/preconv.py)
; Place dans l'espace libre apres le saut d'entree ($E003-$E0FF).
; ============================================================================
shadow_tab:
    include "shadow_tab.inc"     ; 16 octets : banque Konami miroir de chaque banque SMS (0 = aucune)

; sh_try : ecrit 8 lignes (B puis S) depuis la banque miroir si la source est alignee et dans une banque miroir.
; entree : (OB_SRC) = source SMS, CR_OFF = offset de la 1re ligne, interruptions coupees.
; sortie : Z = traite (OB_SRC avance de 32), NZ = non traite (rien modifie)
sh_try:
    ld hl,(OB_SRC)
    ld a,l
    and 3
    ret nz
    ld a,h
    cp $80
    jr c,sh_no
    cp $C0
    jr nc,sh_no
    ld a,(msx_bank_cur)
    ld e,a
    ld d,0
    ld hl,shadow_tab
    add hl,de
    ld a,(hl)
    or a
    jr z,sh_no
    ld ($7000),a
    inc a
    ld ($7800),a
    ld a,8
    ld (OB_N),a
sh_row:
    ld hl,(CR_OFF)
    ld a,6
    call vset_w
    ld hl,(OB_SRC)
    ld bc,$0498
    otir
    ld (OB_SRC),hl
    ld hl,(CR_OFF)
    ld a,7
    call vset_w
    ld hl,(OB_SRC)
    dec hl
    dec hl
    dec hl
    dec hl
    ld d,high LUT2
    ld e,(hl)
    ld a,(de)
    out ($98),a
    inc hl
    ld e,(hl)
    ld a,(de)
    out ($98),a
    inc hl
    ld e,(hl)
    ld a,(de)
    out ($98),a
    inc hl
    ld e,(hl)
    ld a,(de)
    out ($98),a
    ld hl,(CR_OFF)
    ld de,128
    add hl,de
    ld (CR_OFF),hl
    ld hl,OB_N
    dec (hl)
    jr nz,sh_row
    ld a,(msx_bank_cur)
    call msx_bank_a
    xor a
    ret
sh_no:
    or 1
    ret

; ---- msx_vclear : remplace la boucle d'effacement de 16128 octets de VRAM de Palette_Upload ($032D) ----
; entree : A = 0, BC = $003F, adresse VRAM courante = 0.  sortie : A = 0, BC = 0, Z.
; stocks B et S mis a zero par une commande HMMV (page 3), toutes tuiles sales, seules les cellules de noms
; non nulles sont modifiees (vram_store). Palette_Upload ecrit toujours depuis l'adresse 0 avec R#2 = $FF (noms en $3800).
msx_vclear:
    ld hl,vc_cmd
    ld de,CMD
    ld bc,15
    ldir
    call ld_iff
    push af
    di
    call vdp_cmd
vc_w:
    call vdp_busy
    jr nz,vc_w
    pop af
    jp po,vc_n0
    ei
vc_n0:
    ld hl,TDIRTY
    ld de,TDIRTY+1
    ld bc,63
    ld (hl),$FF
    ldir
    ld hl,V_FLAGS
    set 2,(hl)
    ld hl,NAMES
    ld bc,$0700
vc_nl:
    ld a,(hl)
    or a
    jr z,vc_nn
    push hl
    push bc
    ld de,NAMES
    or a
    sbc hl,de
    ld de,$3800
    add hl,de
    ld e,0
    call vram_store
    pop bc
    pop hl
vc_nn:
    inc hl
    dec bc
    ld a,b
    or c
    jr nz,vc_nl
    ld hl,$3F00
    ld (V_ADDR),hl
    xor a
    ld (V_RDBUF),a
    ld (V_LATCH),a
    ld b,a
    ld c,a
    ret
vc_cmd:
    db 0,0,0,0,0,0,0,3,0,1,0,1,0,0,$C0
