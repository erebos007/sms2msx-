; ============================================================================
; Shim VDP / entrees SMS -> MSX2 (V9938 SCREEN 5).  Inclus par stage2.asm.
; Principe : les instructions d'E/S SMS (out/in sur $BE/$BF/$DC/$DD...) sont remplacees
; (meme taille) par RST $00 + 1 octet d'identifiant.  Le shim emule le VDP SMS en RAM :
;   - motifs de tuiles 4 plans -> pixels 4 bits (stock VRAM page 3)
;   - table de noms en RAM + terrain (page 2) redessine par HMMM sur les cellules modifiees
;   - presentation : copie du terrain avec scroll vers la page cachee, sprites par LMMM,
;     puis bascule de page (R#2) a la VBlank.
; ============================================================================

; ---- variables (RAM page 3) -------------------------------------------------
V_LATCH   equ $F000
V_LO      equ $F001
V_CODE    equ $F002
V_ADDR    equ $F003      ; 2
V_RDBUF   equ $F005
V_NTBASE  equ $F006      ; 2
V_SATBASE equ $F008      ; 2
V_FLAGS   equ $F00A      ; b0 palette, b1 noms, b2 motifs
FRAMECTR  equ $F00B
LASTCTR   equ $F00C
EPAGE     equ $F00D      ; page en construction (0/1)
ESTATE    equ $F00E
SPRIDX    equ $F00F
V_REGS    equ $F010      ; 16 registres VDP SMS
CRAM      equ $F020      ; 32 octets
TILEBUF   equ $F040      ; 4 plans en cours
ROWBUF    equ $F044      ; 4 octets pixels
LUTS      equ $F050      ; 16 : indice sprite -> indice CLUT
PALBUF    equ $F060      ; 32 : palette V9938
PALVALID  equ $F080
SN_SX     equ $F081
SN_SY     equ $F082
SN_R0     equ $F083
SN_R1     equ $F084
SN_R6     equ $F085
SN_R7     equ $F086
SPRN      equ $F087
CLIST_N   equ $F088      ; nombre de commandes de copie restantes
CLIST_P   equ $F089      ; 2 : pointeur
SCANPOS   equ $F08B      ; 2 : position de balayage des cellules sales
LUTCHG    equ $F08D
CMD       equ $F090      ; 15 octets R#32..R#46
NAMES     equ $F100      ; 1792 octets
SATIMG    equ $F800      ; 256 octets (image VRAM : Y 0-63, X/n 128-255)
DIRTY     equ $F900      ; 112 octets (896 cellules)
TDIRTY    equ $F980      ; 64 octets (512 tuiles)
SNAPSAT   equ $F9C0      ; 192 octets (hors zone : $F9C0-$FA7F)
CLIST     equ $FB00      ; 12 commandes * 15 octets
BITS      equ $FBC0      ; 8 masques
LUT2      equ $FC00      ; 256 : octet de pixels SMS -> octet mappe par LUTS (align 256)
USEDT     equ $FD00      ; 512 : compteur (sature a 255) de cellules par tuile (align 256)
PALOLD    equ $FFC0      ; 32 : CRAM au dernier calcul de palette (zone de pile du demarrage, sans importance ensuite)
LUT2_SRC  equ $FF00      ; 16 : copie de LUTS ayant servi a construire LUT2
OB_SRC    equ $F0F0      ; 2 : pointeur source du bloc en cours (msx_outi32)
OB_N      equ $F0F2      ; 1 : lignes restantes

; ---- point d'entree RST $00 ---------------------------------------------------
    org $E200
shim_rst0:
    ex (sp),hl
    push af
    ld a,(hl)
    inc hl
    push hl
    ld l,a
    ld h,$E3
    jp (hl)

rx:
    pop hl
    pop af
    ex (sp),hl
    ret

; ---- code d'initialisation et LUT2 : places dans l'espace libre avant la table de sauts ----
shim_init:
    ld hl,$F000
    ld de,$F001
    ld bc,$0BFF
    ld (hl),0
    ldir
    ld hl,$3800
    ld (V_NTBASE),hl
    ld hl,$3F00
    ld (V_SATBASE),hl
    ld hl,BITS
    ld a,1
    ld b,8
si_b:
    ld (hl),a
    inc hl
    add a,a
    djnz si_b
    ld hl,LUTS
    ld b,16
    xor a
si_lut:
    ld (hl),a
    inc hl
    inc a
    djnz si_lut
    ld hl,LUTS
    ld de,LUTS_S
    ld bc,16
    ldir
    ld hl,DIRTY
    ld de,DIRTY+1
    ld bc,111
    ld (hl),$FF
    ldir
    ld a,1
    ld (EPAGE),a
    ld hl,USEDT
    ld de,USEDT+1
    ld bc,511
    ld (hl),0
    ldir
    ld a,$FF
    ld (USEDT),a
    ld (LUT2_SRC),a
    ld (PALOLD),a
    jp lut2_check

; vram_clear : efface les 128 Kio de VRAM
vram_clear:
    xor a
    out ($99),a
    ld a,$8E
    out ($99),a
    xor a
    out ($99),a
    ld a,$40
    out ($99),a
    ld de,512
    xor a
vcl_o:
    ld b,0
vcl_i:
    out ($98),a
    djnz vcl_i
    dec de
    ld b,a
    ld a,d
    or e
    ld a,b
    jr nz,vcl_o
    ret

; ---- LUT2 : table 256 octets (octet de 2 pixels -> octet mappe par LUTS) --------------
; reconstruite seulement si LUTS a change depuis la derniere construction
lut2_check:
    ld hl,LUTS
    ld de,LUT2_SRC
    ld b,16
l2c_cmp:
    ld a,(de)
    cp (hl)
    jr nz,l2c_build
    inc hl
    inc de
    djnz l2c_cmp
    ret
l2c_build:
    ld hl,LUTS
    ld de,LUT2_SRC
    ld bc,16
    ldir
    ld c,0
l2c_l:
    ld a,c
    and $0F
    or low LUTS
    ld e,a
    ld d,high LUTS
    ld a,(de)
    ld b,a
    ld a,c
    rrca
    rrca
    rrca
    rrca
    and $0F
    or low LUTS
    ld e,a
    ld a,(de)
    add a,a
    add a,a
    add a,a
    add a,a
    or b
    ld h,high LUT2
    ld l,c
    ld (hl),a
    inc c
    jr nz,l2c_l
    ret


; ---- table de sauts des operations (4 octets par entree) -----------------------
    org $E300
    include "shim_jt.inc"

; ---- compteurs d'utilisation des tuiles (table de noms) ------------------------------
; used_upd : A = ancien octet, E = nouvel octet, HL = NAMES+offset (HL, E preserves)
used_upd:
    push hl
    push bc
    bit 0,l
    jr nz,uu_hi
    ld c,a
    inc hl
    ld a,(hl)
    and 1
    add a,high USEDT
    ld b,a
    ld h,b
    ld l,c
    call uu_dec
    ld h,b
    ld l,e
    call uu_inc
    jr uu_x
uu_hi:
    ld c,a
    ld a,e
    xor c
    and 1
    jr z,uu_x
    dec hl
    ld l,(hl)
    ld a,c
    and 1
    add a,high USEDT
    ld h,a
    call uu_dec
    ld a,e
    and 1
    add a,high USEDT
    ld h,a
    call uu_inc
uu_x:
    pop bc
    pop hl
    ret
uu_dec:
    ld a,(hl)
    inc a
    ret z
    sub 2
    ret c
    inc a
    ld (hl),a
    ret
uu_inc:
    ld a,(hl)
    inc a
    ret z
    ld (hl),a
    ret


; pal_new : recalcule palette et LUT seulement si CRAM a change depuis le dernier calcul
pal_new:
    ld hl,CRAM
    ld de,PALOLD
    ld b,32
pn_l:
    ld a,(de)
    cp (hl)
    jr nz,pn_d
    inc hl
    inc de
    djnz pn_l
    ret
pn_d:
    ld hl,CRAM
    ld de,PALOLD
    ld bc,32
    ldir
    jp pal_changed

; ---- msx_names20 : remplace les 20 lectures VRAM de loc_38BB (4 colonnes x 5 lignes) ----
; entree : HL = adresse de nom SMS, DE = ram_C8FC, A = 4.  sortie comme la boucle d'origine (A=0, BC=$0040, Z)
msx_names20:
    ld b,a
nm_col:
    push hl
    push de
    ld c,5
nm_row:
    inc de
    inc de
    inc de
    inc de
    push bc
    push de
    call vram_load
    pop de
    pop bc
    ld (de),a
    push de
    ld de,$40
    add hl,de
    pop de
    dec c
    jr nz,nm_row
    pop de
    inc de
    pop hl
    ld a,l
    add a,2
    and $3E
    ld c,a
    ld a,l
    and $C0
    or c
    ld l,a
    djnz nm_col
    xor a
    ld (V_LATCH),a
    ld bc,$0040
    ret


    org $E400
; ---- helpers -------------------------------------------------------------------
; do_outc : A = octet, C = port (vivant).  Preserve BC.
do_outc:
    ld e,a
    ld a,c
    cp $BF
    jr z,do_oc_ctrl
    cp $BE
    jr z,do_oc_data
    ld a,e
    out (c),a
    ret
do_oc_ctrl:
    ld a,e
    jp vctrl
do_oc_data:
    ld a,e
    jp vdata

; do_inc : C = port -> A
do_inc:
    ld a,c
    cp $BE
    jp z,vread
    cp $BF
    jr z,do_in_stat
    in a,(c)
    ret
do_in_stat:
    xor a
    ld (V_LATCH),a
    in a,($99)
    ret

; ---- gestionnaires ---------------------------------------------------------------
h_ctrl_a:
    push bc
    push de
    ld hl,7
    add hl,sp
    ld a,(hl)
    call vctrl
    pop de
    pop bc
    jp rx

h_data_a:
    push bc
    push de
    ld hl,7
    add hl,sp
    ld a,(hl)
    call vdata
    pop de
    pop bc
    jp rx

h_outc_a:
    push bc
    push de
    ld hl,7
    add hl,sp
    ld a,(hl)
    call do_outc
    pop de
    pop bc
    jp rx

h_outc_b:
    push bc
    push de
    ld a,b
    call do_outc
    pop de
    pop bc
    jp rx

h_outc_d:
    push bc
    push de
    ld a,d
    call do_outc
    pop de
    pop bc
    jp rx

h_outc_e:
    push bc
    push de
    ld a,e
    call do_outc
    pop de
    pop bc
    jp rx

h_outc_h:
    push bc
    push de
    ld hl,9
    add hl,sp
    ld a,(hl)
    call do_outc
    pop de
    pop bc
    jp rx

h_outc_l:
    push bc
    push de
    ld hl,8
    add hl,sp
    ld a,(hl)
    call do_outc
    pop de
    pop bc
    jp rx

; outi : (HL) -> port C, HL++, B--
h_outi:
    push bc
    push de
    ld hl,8
    add hl,sp
    ld e,(hl)
    inc hl
    ld d,(hl)
    ld a,(de)
    inc de
    ld (hl),d
    dec hl
    ld (hl),e
    call do_outc
    pop de
    pop bc
    dec b
    jp fix_flags_b

h_outd:
    push bc
    push de
    ld hl,8
    add hl,sp
    ld e,(hl)
    inc hl
    ld d,(hl)
    ld a,(de)
    dec de
    ld (hl),d
    dec hl
    ld (hl),e
    call do_outc
    pop de
    pop bc
    dec b
    jp fix_flags_b

; fix_flags_b : met a jour F sauvegarde (Z selon B, N=1, C conserve)
fix_flags_b:
    ld hl,2
    add hl,sp
    ld a,(hl)
    and 1
    or 2
    inc b
    dec b
    jr nz,ffb1
    or $40
ffb1:
    ld (hl),a
    jp rx

h_otir:
    push bc
    push de
    ld hl,8
    add hl,sp
    ld e,(hl)
    inc hl
    ld d,(hl)
    push hl
otir_l:
    ld a,(de)
    inc de
    push de
    push bc
    call do_outc
    pop bc
    pop de
    djnz otir_l
    pop hl
    ld (hl),d
    dec hl
    ld (hl),e
    pop de
    pop bc
    jp fix_flags_b

h_in_stat:
    xor a
    ld (V_LATCH),a
    in a,($99)
    ld hl,3
    add hl,sp
    ld (hl),a
    jp rx

h_in_data:
    push bc
    push de
    call vread
    pop de
    pop bc
    ld hl,3
    add hl,sp
    ld (hl),a
    jp rx

h_in_pad1:
    push bc
    call read_pad
    pop bc
    ld hl,3
    add hl,sp
    ld (hl),a
    jp rx

h_in_pad2:
    ld a,$FF
    ld hl,3
    add hl,sp
    ld (hl),a
    jp rx

h_inc_a:
    push bc
    push de
    call do_inc
    pop de
    pop bc
    ld hl,3
    add hl,sp
    ld (hl),a
    jp rx

h_inc_l:
    push bc
    push de
    call do_inc
    pop de
    pop bc
    ld hl,4
    add hl,sp
    ld (hl),a
    jp rx

h_inc_c:
    push bc
    push de
    call do_inc
    pop de
    pop bc
    ld c,a
    jp rx

h_nop:
    jp rx

; IRQ : premiere instruction de VBlank_Handler (A = statut)
h_irq:
    push bc
    push de
    in a,($99)
    ld hl,7
    add hl,sp
    ld (hl),a
    ld hl,FRAMECTR
    inc (hl)
    call irq_flip
    pop de
    pop bc
    jp rx

; ---- port manette : format SMS $DC (actif bas) ----------------------------------
read_pad:
    ld e,$FF
    ; clavier : ligne 8 (espace, curseurs)
    in a,($AA)
    and $F0
    or 8
    out ($AA),a
    in a,($A9)
    ld d,a
    bit 5,d
    jr nz,rp1
    res 0,e              ; haut
rp1:
    bit 6,d
    jr nz,rp2
    res 1,e              ; bas
rp2:
    bit 4,d
    jr nz,rp3
    res 2,e              ; gauche
rp3:
    bit 7,d
    jr nz,rp4
    res 3,e              ; droite
rp4:
    bit 0,d
    jr nz,rp5
    res 4,e              ; bouton 1 = espace
rp5:
    in a,($AA)
    and $F0
    or 4
    out ($AA),a
    in a,($A9)
    bit 3,a              ; N
    jr nz,rp6
    res 5,e              ; bouton 2 = N
rp6:
    ; manette 1 (PSG R#14)
    ld a,15
    out ($A0),a
    in a,($A2)
    and $BF              ; selection port 1 (bit 6 = 0)
    out ($A1),a
    ld a,14
    out ($A0),a
    in a,($A2)
    ld d,a
    bit 0,d
    jr nz,rp7
    res 0,e
rp7:
    bit 1,d
    jr nz,rp8
    res 1,e
rp8:
    bit 2,d
    jr nz,rp9
    res 2,e
rp9:
    bit 3,d
    jr nz,rp10
    res 3,e
rp10:
    bit 4,d
    jr nz,rp11
    res 4,e
rp11:
    bit 5,d
    jr nz,rp12
    res 5,e
rp12:
    ld a,e
    ret

; ============================================================================
; Emulation VDP SMS
; ============================================================================
; vctrl : A = octet ecrit sur le port de controle.  Preserve BC.
vctrl:
    ld hl,V_LATCH
    bit 0,(hl)
    jr nz,vc_second
    set 0,(hl)
    ld (V_LO),a
    ret
vc_second:
    res 0,(hl)
    ld e,a
    and $C0
    rlca
    rlca
    ld (V_CODE),a
    cp 2
    jr z,vc_reg
    ld a,e
    and $3F
    ld d,a
    ld a,(V_LO)
    ld e,a
    ld (V_ADDR),de
    ld a,(V_CODE)
    or a
    ret nz
    ; code 0 : lecture, pre-chargement
    jp vprefetch
vc_reg:
    ld a,e
    and $0F
    ld e,a
    ld d,0
    ld hl,V_REGS
    add hl,de
    ld a,(V_LO)
    ld (hl),a
    ld a,e
    cp 1
    jr z,vc_r1
    cp 2
    jr z,vc_r2
    cp 5
    jr z,vc_r5
    ret
vc_r1:
    ld a,(V_LO)
    and $60
    ld d,a
    call ld_iff
    push af
    di
    ld a,d
    out ($99),a
    ld a,$81
    out ($99),a
    pop af
    ret po
    ei
    ret
vc_r2:
    ld a,(V_LO)
    and $0E
    add a,a
    add a,a
    ld h,a
    ld l,0
    ld (V_NTBASE),hl
    ret
vc_r5:
    ld a,(V_LO)
    and $7E
    ld l,a
    ld h,0
    add hl,hl
    add hl,hl
    add hl,hl
    add hl,hl
    add hl,hl
    add hl,hl
    add hl,hl
    ld (V_SATBASE),hl
    ret

; vprefetch : charge le tampon de lecture depuis l'adresse courante (noms/SAT seulement)
vprefetch:
    ld hl,(V_ADDR)
    call vram_load
    ld (V_RDBUF),a
    ld hl,(V_ADDR)
    inc hl
    ld a,h
    and $3F
    ld h,a
    ld (V_ADDR),hl
    ret

; vread : -> A = octet lu (tampon), puis recharge
vread:
    xor a
    ld (V_LATCH),a
    ld a,(V_RDBUF)
    push af
    call vprefetch
    pop af
    ret

; vram_load : HL = adresse -> A (noms, SAT ; sinon 0)
vram_load:
    push hl
    ld bc,(V_NTBASE)
    or a
    sbc hl,bc
    jr c,vl_a
    ld a,h
    cp 7
    jr nc,vl_a
    ld bc,NAMES
    add hl,bc
    ld a,(hl)
    pop hl
    ret
vl_a:
    pop hl
    push hl
    ld bc,(V_SATBASE)
    or a
    sbc hl,bc
    jr c,vl_0
    ld a,h
    or a
    jr nz,vl_0
    ld h,$F8
    ld a,(hl)
    pop hl
    ret
vl_0:
    pop hl
    xor a
    ret

; vdata : A = octet ecrit sur le port de donnees.  Preserve BC.
vdata:
    ld e,a
    xor a
    ld (V_LATCH),a
    ld a,(V_CODE)
    cp 3
    jr z,vd_cram
    ld a,e
    ld (V_RDBUF),a
    ld hl,(V_ADDR)
    push hl
    call vram_store
    pop hl
    inc hl
    ld a,h
    and $3F
    ld h,a
    ld (V_ADDR),hl
    ret
vd_cram:
    ld hl,(V_ADDR)
    ld a,l
    and $1F
    ld l,a
    ld h,0
    ld bc,CRAM
    add hl,bc
    ld (hl),e
    ld hl,(V_ADDR)
    inc hl
    ld (V_ADDR),hl
    ld hl,V_FLAGS
    set 0,(hl)
    ret

; vram_store : HL = adresse SMS (0..$3FFF), E = octet
vram_store:
    push bc
    ld bc,(V_SATBASE)
    push hl
    or a
    sbc hl,bc
    jr c,vs_a
    ld a,h
    or a
    jr nz,vs_a
    ld h,$F8
    ld (hl),e
    pop hl
    pop bc
    ret
vs_a:
    pop hl
    ld bc,(V_NTBASE)
    push hl
    or a
    sbc hl,bc
    jr c,vs_pat
    ld a,h
    cp 7
    jr nc,vs_oth
    pop bc                 ; jette l'adresse
    push hl
    ld bc,NAMES
    add hl,bc
    ld a,(hl)
    cp e
    jr z,vs_same
    call used_upd
    ld (hl),e
    pop hl
    srl h
    rr l                   ; cellule
    call mark_cell
    ld hl,V_FLAGS
    set 1,(hl)
    pop bc
    ret
vs_same:
    pop hl
    pop bc
    ret
vs_oth:
    pop hl
    pop bc
    ret
vs_pat:
    pop hl
    ld a,l
    and 3
    ld c,a
    ld b,0
    push hl
    ld hl,TILEBUF
    add hl,bc
    ld (hl),e
    pop hl
    ld a,c
    cp 3
    call z,conv_row
    pop bc
    ret

; mark_cell : HL = cellule (0..895) -> bit DIRTY ; detruit A, DE, HL
mark_cell:
    ld a,l
    and 7
    ld e,a
    ld d,0
    push hl
    ld hl,BITS
    add hl,de
    ld e,(hl)
    pop hl
    srl h
    rr l
    srl h
    rr l
    srl h
    rr l
    ld h,high DIRTY
    ld a,(hl)
    or e
    ld (hl),a
    ret

CR_OFF  equ $F0A0
CR_ADDR equ $F0A2
CR_N    equ $F0A4
CR_T    equ $F0A5
CLIST_R equ $F0A6
EO_SX   equ $F0A8
EO_DX   equ $F0A9
EO_W    equ $F0AA
PL_BD   equ $F0AB
PL_BI   equ $F0AC
PL_CI   equ $F0AD
PL_CNT  equ $F0AE
EB_H    equ $F0B0
EB_N    equ $F0B1
EB_DY   equ $F0B2      ; 2
EB_SY   equ $F0B4      ; 2
EB_XS   equ $F0B6
EB_PG   equ $F0B7
ES_Y    equ $F0B8
ES_X    equ $F0B9
ES_T    equ $F0BA      ; 2
LUTS_S  equ $F0C0      ; 16 : LUT utilisee pour le stock S
SR_CH   equ $F0D0
SR_CNT  equ $F0D1
LUTP    equ $F0E0      ; 16 : LUT precedente (stabilite)
SRBUF   equ $FA80      ; 128

; vset_w : A = R#14, HL = offset -> adresse d'ecriture VRAM
vset_w:
    out ($99),a
    ld a,$8E
    out ($99),a
    ld a,l
    out ($99),a
    ld a,h
    or $40
    out ($99),a
    ret

; ---- conversion d'une ligne de motif (HL = adresse du 4e plan) ----------------------
conv_row:
    ld (CR_ADDR),hl
    call mark_tdirty
    ld hl,(CR_ADDR)
    call calc_off
    ld hl,TILEBUF
    ld d,(hl)
    inc hl
    ld e,(hl)
    inc hl
    ld b,(hl)
    inc hl
    ld c,(hl)
    call ld_iff
    push af
    di
    call emit_row
    pop af
    ret po
    ei
    ret

; mark_tdirty : HL = adresse -> TDIRTY[h] |= 1 << ((l >> 5) & 7), V_FLAGS bit 2
mark_tdirty:
    ld a,(SACT)
    or a
    call nz,wait_sact
    ld a,l
    rlca
    rlca
    rlca
    and 7
    ld e,a
    ld d,0
    push hl
    ld hl,BITS
    add hl,de
    ld a,(hl)
    pop hl
    ld l,h
    ld h,high TDIRTY
    or (hl)
    ld (hl),a
    ld hl,V_FLAGS
    set 2,(hl)
    ret

; calc_off : HL = adresse du 4e plan -> CR_OFF = offset VRAM de la ligne dans le stock
; offset = (addr & $3C00) | ((addr & $3E0) >> 3) | ((addr & $1C) << 5)
calc_off:
    ld b,h
    ld c,l
    ld a,c
    and $1C
    ld l,a
    ld h,0
    add hl,hl
    add hl,hl
    add hl,hl
    add hl,hl
    add hl,hl
    ld a,c
    and $E0
    ld e,a
    ld a,b
    and 3
    ld d,a
    srl d
    rr e
    srl d
    rr e
    srl d
    rr e
    add hl,de
    ld a,b
    and $3C
    ld d,a
    ld e,0
    add hl,de
    ld (CR_OFF),hl
    ret

; emit_row : plans D,E,B,C ; ecrit la ligne dans les stocks B puis S a CR_OFF (interruptions deja coupees)
emit_row:
    ld hl,(CR_OFF)
    ld a,6
    call vset_w
    call cr_byte
    out ($98),a
    ld (ROWBUF),a
    call cr_byte
    out ($98),a
    ld (ROWBUF+1),a
    call cr_byte
    out ($98),a
    ld (ROWBUF+2),a
    call cr_byte
    out ($98),a
    ld (ROWBUF+3),a
    ld hl,(CR_OFF)
    ld a,7
    call vset_w
    ld hl,ROWBUF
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
    ret

; cr_byte : plans C=p3,B=p2,E=p1,D=p0 -> A = 2 pixels (8 decalages)
cr_byte:
    rl c
    rla
    rl b
    rla
    rl e
    rla
    rl d
    rla
    rl c
    rla
    rl b
    rla
    rl e
    rla
    rl d
    rla
    ret

; ============================================================================
; Palette : CRAM -> PALBUF (V9938) + LUTS (indice sprite -> indice CLUT)
; ============================================================================

; ---- msx_outi32 : remplace la suite de 32 OUTI de sub_0648 ($0648) ------------------
; entree : HL = source, B = compteur, C = port.  sortie : HL += 32, B -= 32, Z si B = 0, N = 1, C inchange.
; A, DE, C preserves.  Chemin rapide : 8 lignes de motif alignees, sous la table de noms.
msx_outi32:
    push af
    push de
    push bc
    ld (OB_SRC),hl
    ld a,(V_CODE)
    cp 3
    jp z,ob_slow
    ld hl,(V_ADDR)
    ld a,l
    and 31
    jp nz,ob_slow
    ld de,32
    add hl,de
    ld de,(V_NTBASE)
    or a
    sbc hl,de
    jr c,ob_fast
    jp nz,ob_slow
ob_fast:
    ld hl,(V_ADDR)
    call mark_tdirty
    ld hl,(V_ADDR)
    inc hl
    inc hl
    inc hl
    call calc_off
    ld a,8
    ld (OB_N),a
    call ld_iff
    push af
    di
    call sh_try
    jp z,ob_end8
ob_row:
    ld hl,(OB_SRC)
    ld d,(hl)
    inc hl
    ld e,(hl)
    inc hl
    ld b,(hl)
    inc hl
    ld c,(hl)
    inc hl
    ld (OB_SRC),hl
    call emit_row
    ld hl,(CR_OFF)
    ld de,128
    add hl,de
    ld (CR_OFF),hl
    ld hl,OB_N
    dec (hl)
    jr nz,ob_row
ob_end8:
    pop af
    jp po,ob_noei
    ei
ob_noei:
    ld hl,(V_ADDR)
    ld de,32
    add hl,de
    ld (V_ADDR),hl
    xor a
    ld (V_LATCH),a
    ld hl,(OB_SRC)
    dec hl
    ld a,(hl)
    ld (V_RDBUF),a
    jp ob_end
ob_slow:
    ld hl,(OB_SRC)
    ld b,32
ob_sl:
    ld a,(hl)
    inc hl
    push hl
    push bc
    call vdata
    pop bc
    pop hl
    djnz ob_sl
    ld (OB_SRC),hl
ob_end:
    pop bc
    ld a,b
    sub 32
    ld b,a
    pop de
    ld hl,0
    add hl,sp
    ld a,(hl)
    and 1
    or 2
    inc b
    dec b
    jr nz,ob_nz
    or $40
ob_nz:
    ld (hl),a
    ld hl,(OB_SRC)
    pop af
    ret

pal_stretch: db 0,2,5,7

pc_str:                      ; A (0..3) -> A etire ; detruit DE, HL
    ld e,a
    ld d,0
    ld hl,pal_stretch
    add hl,de
    ld a,(hl)
    ret

pal_convert:
    ld hl,CRAM
    ld iy,PALBUF
    ld b,16
pc_l:
    ld c,(hl)
    inc hl
    push hl
    ld a,c
    and 3
    call pc_str
    add a,a
    add a,a
    add a,a
    add a,a
    ld (iy+0),a
    ld a,c
    rrca
    rrca
    rrca
    rrca
    and 3
    call pc_str
    or (iy+0)
    ld (iy+0),a
    ld a,c
    rrca
    rrca
    and 3
    call pc_str
    ld (iy+1),a
    inc iy
    inc iy
    pop hl
    djnz pc_l
    ret

; pal_changed : recalcul CLUT et LUT sprites
pal_changed:
    call pal_convert
    ld a,1
    ld (PALVALID),a
    xor a
    ld (LUTS),a
    ld ix,CRAM+17
    ld iy,LUTS+1
    ld a,15
    ld (PL_CNT),a
pl_j:
    ld b,(ix+0)            ; couleur sprite
    ld a,$FF
    ld (PL_BD),a
    ld a,1
    ld (PL_BI),a
    ld (PL_CI),a
    ld hl,CRAM+1
pl_i:
    ld c,(hl)
    push hl
    call pl_dist
    pop hl
    ld e,a
    ld a,(PL_BD)
    cp e
    jr c,pl_n              ; bd < dist
    jr z,pl_n
    ld a,e
    ld (PL_BD),a
    ld a,(PL_CI)
    ld (PL_BI),a
pl_n:
    inc hl
    ld a,(PL_CI)
    inc a
    ld (PL_CI),a
    cp 16
    jr nz,pl_i
    ld a,(PL_BI)
    ld (iy+0),a
    inc ix
    inc iy
    ld hl,PL_CNT
    dec (hl)
    jr nz,pl_j
    jp lut2_check

; pl_dist : B, C = couleurs 00BBGGRR -> A = somme des ecarts
pl_dist:
    ld a,b
    and 3
    ld d,a
    ld a,c
    and 3
    sub d
    jr nc,pd1
    neg
pd1:
    ld e,a
    ld a,b
    rrca
    rrca
    and 3
    ld d,a
    ld a,c
    rrca
    rrca
    and 3
    sub d
    jr nc,pd2
    neg
pd2:
    add a,e
    ld e,a
    ld a,b
    rrca
    rrca
    rrca
    rrca
    and 3
    ld d,a
    ld a,c
    rrca
    rrca
    rrca
    rrca
    and 3
    sub d
    jr nc,pd3
    neg
pd3:
    add a,e
    ret

; ============================================================================
; VDP : commandes
; ============================================================================
; vdp_busy : NZ si commande en cours (interruptions deja coupees)
vdp_busy:
    ld a,2
    out ($99),a
    ld a,$8F
    out ($99),a
    in a,($99)
    ld b,a
    xor a
    out ($99),a
    ld a,$8F
    out ($99),a
    ld a,b
    and 1
    ret

; vdp_cmd : envoie CMD (15 octets) vers R#32..46
vdp_cmd:
    ld a,32
    out ($99),a
    ld a,$91
    out ($99),a
    ld hl,CMD
    ld bc,$0F9B
    otir
    ret

; ============================================================================
; Moteur de presentation (appele depuis les attentes d'image)
; ============================================================================
msx_wfc:
    ld a,(hl)
    or a
    ret z
    call engine_poll
    jr msx_wfc

engine_poll:
    push af
    call ld_iff
    push af
    push bc
    push de
    push hl
    push ix
    push iy
    di
    ld a,(ESTATE)
    or a
    jr z,ep_idle
    cp 1
    jp z,ep_dirty
    cp 2
    jp z,ep_copy
    cp 3
    jp z,ep_spr
    cp 5
    jp z,ep_snap
ep_end:
    pop iy
    pop ix
    pop hl
    pop de
    pop bc
    pop af
    jp po,ep_di
    ei
    pop af
    ret
ep_di:
    pop af
    ret

; ---- etat 0 : attente d'une nouvelle image ----
ep_idle:
    ld a,(FRAMECTR)
    ld b,a
    ld a,(LASTCTR)
    cp b
    jr z,ep_end
    ld a,b
    ld (LASTCTR),a
    ld a,(V_REGS+8)
    ld (SN_SX),a
    ld a,(V_REGS+9)
    ld (SN_SY),a
    ld a,(V_REGS+0)
    ld (SN_R0),a
    ld a,(V_REGS+1)
    ld (SN_R1),a
    ld a,(V_REGS+6)
    ld (SN_R6),a
    ld a,(V_REGS+7)
    ld (SN_R7),a
    ld a,(V_FLAGS)
    bit 0,a
    jr z,ep_nopal
    res 0,a
    ld (V_FLAGS),a
    call pal_new
ep_nopal:
    ld a,(V_FLAGS)
    bit 2,a
    jr z,ep_nopat
    res 2,a
    ld (V_FLAGS),a
    call pat_to_cells
ep_nopat:
    call s_check
    ld hl,SATIMG
    ld de,SNAPSAT
    ld bc,64
    ldir
    ld hl,SATIMG+128
    ld bc,128
    ldir
    ld hl,0
    ld (SCANPOS),hl
    call spr_init
    ld a,1
    ld (SACT),a
    ld a,5
    ld (ESTATE),a
    jp ep_end

; motifs modifies : marque toutes les cellules qui utilisent une tuile sale
pat_to_cells:
    ; aucune tuile sale utilisee dans la table de noms : rien a marquer
    ld hl,TDIRTY
    ld de,USEDT
    ld b,64
ptb_l:
    ld a,(hl)
    inc hl
    or a
    jr z,ptb_n
    ld c,8
ptb_t:
    rrca
    jr nc,ptb_s
    push af
    ld a,(de)
    or a
    jr nz,ptb_hit
    pop af
ptb_s:
    inc de
    dec c
    jr nz,ptb_t
    jr ptb_e
ptb_n:
    ld a,e
    add a,8
    ld e,a
    jr nc,ptb_e
    inc d
ptb_e:
    djnz ptb_l
    jr ptc_clr
ptb_hit:
    pop af
    ld hl,NAMES
    ld bc,0                ; cellule
ptc_l:
    ld e,(hl)
    inc hl
    ld a,(hl)
    inc hl
    and 1
    ld d,a                 ; DE = tuile (9 bits)
    push hl
    push bc
    ld a,e
    and 7
    ld c,a
    ld b,0
    ld hl,BITS
    add hl,bc
    ld b,(hl)              ; masque
    ld a,e
    rrca
    rrca
    rrca
    and $1F
    ld c,a
    ld a,d
    rrca
    rrca
    rrca
    and $20
    or c                   ; tuile >> 3
    ld l,a
    ld h,high TDIRTY
    ld a,(hl)
    and b
    pop bc
    pop hl
    jr z,ptc_n
    push hl
    push bc
    ld h,b
    ld l,c
    call mark_cell
    pop bc
    pop hl
ptc_n:
    inc bc
    ld a,b
    cp 3
    jr nz,ptc_l
    ld a,c
    cp $80
    jr nz,ptc_l
ptc_clr:
    ld hl,TDIRTY
    ld de,TDIRTY+1
    ld bc,63
    ld (hl),0
    ldir
    ret

; s_check : reconstruit le stock S si la LUT sprites a change et reste stable
s_check:
    ld hl,LUTS
    ld de,LUTS_S
    ld b,16
sk_l:
    ld a,(de)
    cp (hl)
    jr nz,sk_diff
    inc hl
    inc de
    djnz sk_l
    xor a
    ld (SR_CNT),a
    ret
sk_diff:
    ; la LUT doit rester identique 3 controles de suite (pas de reconstruction pendant un fondu)
    ld hl,LUTS
    ld de,LUTP
    ld b,16
sk_p:
    ld a,(de)
    cp (hl)
    jr nz,sk_np
    inc hl
    inc de
    djnz sk_p
    ld a,(SR_CNT)
    inc a
    ld (SR_CNT),a
    cp 3
    ret c
    jr sk_go
sk_np:
    ld hl,LUTS
    ld de,LUTP
    ld bc,16
    ldir
    xor a
    ld (SR_CNT),a
    ret
sk_go:
    call vdp_busy
    ret nz
    xor a
    ld (SR_CNT),a
    ld hl,LUTS
    ld de,LUTS_S
    ld bc,16
    ldir
    ; reconstruction : B (R#14=6) -> S (R#14=7), par blocs de 128 octets
    xor a
    ld (SR_CH),a
sr_l:
    ld a,(SR_CH)
    ld l,a
    ld h,0
    add hl,hl
    add hl,hl
    add hl,hl
    add hl,hl
    add hl,hl
    add hl,hl
    add hl,hl
    push hl
    ld a,6
    out ($99),a
    ld a,$8E
    out ($99),a
    ld a,l
    out ($99),a
    ld a,h
    out ($99),a
    ld hl,SRBUF
    ld bc,$8098
    inir
    ld hl,SRBUF
    ld b,128
    ld d,high LUT2
sr_c:
    ld e,(hl)
    ld a,(de)
    ld (hl),a
    inc hl
    djnz sr_c
    pop hl
    ld a,7
    call vset_w
    ld hl,SRBUF
    ld bc,$8098
    otir
    ld hl,SR_CH
    inc (hl)
    ld a,(hl)
    cp 128
    jr nz,sr_l
    ; cellules a attribut palette sprite : a redessiner
    ld hl,NAMES+1
    ld bc,0
rpc_l:
    ld a,(hl)
    bit 3,a
    jr z,rpc_n
    push hl
    push bc
    ld h,b
    ld l,c
    call mark_cell
    pop bc
    pop hl
rpc_n:
    inc hl
    inc hl
    inc bc
    ld a,b
    cp 3
    jr nz,rpc_l
    ld a,c
    cp $80
    jr nz,rpc_l
    ret

; ---- etat 1 : redessin des cellules sales dans le terrain ----
ep_dirty:
    call vdp_busy
    jp nz,ep_end
ed_loop:
    ld hl,(SCANPOS)
    ld a,h
    cp 3
    jr c,ed_in
    ld a,l
    cp $80
    jr c,ed_in
    call build_copy
    ld a,2
    ld (ESTATE),a
    jp ep_end
ed_in:
    ld d,h
    ld e,l
    srl d
    rr e
    srl d
    rr e
    srl d
    rr e
    ld hl,DIRTY
    add hl,de
    ld a,(hl)
    or a
    jr z,ed_skip
    ld a,(SCANPOS)
    and 7
    ld c,a
    ld b,0
    push hl
    ld hl,BITS
    add hl,bc
    ld c,(hl)
    pop hl
    ld a,(hl)
    and c
    jr nz,ed_hit
    ld hl,(SCANPOS)
    inc hl
    ld (SCANPOS),hl
    jr ed_loop
ed_skip:
    ld hl,(SCANPOS)
    ld a,l
    and $F8
    add a,8
    ld l,a
    jr nc,ed_s1
    inc h
ed_s1:
    ld (SCANPOS),hl
    jr ed_loop
ed_hit:
    ld a,c
    cpl
    and (hl)
    ld (hl),a
    ld hl,(SCANPOS)
    push hl
    inc hl
    ld (SCANPOS),hl
    pop hl
    call draw_cell
    jp ep_end

; draw_cell : HL = cellule (0..895) -> HMMM tuile dans le terrain (page 2)
draw_cell:
    push hl
    ld a,l
    and 31
    add a,a
    add a,a
    add a,a
    ld (CMD+4),a           ; DX
    xor a
    ld (CMD+5),a
    pop hl
    push hl
    ld a,l
    rlca
    rlca
    rlca
    and 7
    ld b,a
    ld a,h
    add a,a
    add a,a
    add a,a
    or b                   ; A = ligne de cellules
    ld l,a
    ld h,0
    add hl,hl
    add hl,hl
    add hl,hl
    ld de,512
    add hl,de
    ld (CMD+6),hl          ; DY
    pop hl
    add hl,hl
    ld de,NAMES
    add hl,de
    ld e,(hl)
    inc hl
    ld a,(hl)
    ld d,a                 ; octet haut des attributs
    and 1
    ld h,a
    ld l,e                 ; HL = tuile
    ld bc,768
    bit 3,d
    jr z,dc_b
    ld bc,896
dc_b:
    ld a,l
    and 31
    add a,a
    add a,a
    add a,a
    ld (CMD+0),a           ; SX
    xor a
    ld (CMD+1),a
    ld a,l                 ; tuile >> 5
    rrca
    rrca
    rrca
    rrca
    rrca
    and 7
    ld l,a
    ld a,h
    rlca
    rlca
    rlca
    and 8
    or l
    ld l,a
    ld h,0
    add hl,hl
    add hl,hl
    add hl,hl
    add hl,bc
    ld (CMD+2),hl          ; SY
    ld hl,8
    ld (CMD+8),hl
    ld (CMD+10),hl
    xor a
    ld (CMD+12),a
    ld (CMD+13),a
    ld a,$D0
    ld (CMD+14),a
    jp vdp_cmd

; ---- construit la liste de commandes de copie (terrain -> page cachee) ----
build_copy:
    xor a
    ld (CLIST_N),a
    ld hl,CLIST
    ld (CLIST_P),hl
    ld (CLIST_R),hl
    ld a,(EPAGE)
    ld (EB_PG),a
    ld a,(SN_SX)
    neg
    and $FE
    ld b,a                 ; xs
    ld a,(SN_R0)
    bit 6,a
    jr z,bc_all
    ; bande HUD : 16 lignes, sans scroll horizontal
    ld a,16
    ld (EB_H),a
    ld hl,0
    ld (EB_DY),hl
    ld a,(SN_SY)
    call bc_sy
    xor a
    ld (EB_XS),a
    call emit_band
    ; bande principale : 176 lignes
    ld a,176
    ld (EB_H),a
    ld hl,16
    ld (EB_DY),hl
    ld a,(SN_SY)
    add a,16
    jr nc,bc_m1
    ; (sy+16 >= 256 impossible : sy < 224)
bc_m1:
    call bc_sy
    ld a,(SN_SX)
    neg
    and $FE
    ld (EB_XS),a
    jp emit_band
bc_all:
    ld a,192
    ld (EB_H),a
    ld hl,0
    ld (EB_DY),hl
    ld a,(SN_SY)
    call bc_sy
    ld a,(SN_SX)
    neg
    and $FE
    ld (EB_XS),a
    jp emit_band

; bc_sy : A = sy brut -> EB_SY = A mod 224
bc_sy:
    cp 224
    jr c,bs1
    sub 224
bs1:
    ld l,a
    ld h,0
    ld (EB_SY),hl
    ret

; emit_band : parametres EB_H, EB_DY, EB_SY, EB_XS, EB_PG
emit_band:
eb_loop:
    ld a,(EB_H)
    or a
    ret z
    ld hl,(EB_SY)
    ld a,224
    sub l
    ld b,a                 ; lignes disponibles avant le retour
    ld a,(EB_H)
    cp b
    jr c,eb_n
    ld a,b
eb_n:
    ld (EB_N),a
    call emit_h
    ld a,(EB_N)
    ld b,a
    ld a,(EB_H)
    sub b
    ld (EB_H),a
    ld hl,(EB_DY)
    ld c,b
    ld b,0
    add hl,bc
    ld (EB_DY),hl
    ld hl,0
    ld (EB_SY),hl
    jr eb_loop

; emit_h : coupe horizontalement selon xs (1 ou 2 segments)
emit_h:
    ld a,(EB_XS)
    or a
    jr nz,eh_two
    ld d,0                 ; sx
    ld c,0                 ; dx
    ld e,0                 ; largeur 256
    jp emit_one
eh_two:
    ld d,a                 ; sx = xs
    ld c,0
    neg
    ld e,a                 ; largeur = 256 - xs
    call emit_one
    ld a,(EB_XS)
    ld e,a                 ; largeur = xs
    neg
    ld c,a                 ; dx = 256 - xs
    ld d,0
    jp emit_one

; emit_one : D = sx, C = dx, E = largeur (0 = 256)
emit_one:
    ld a,d
    ld (EO_SX),a
    ld a,c
    ld (EO_DX),a
    ld a,e
    ld (EO_W),a
    ld ix,(CLIST_P)
    ld a,(EO_SX)
    ld (ix+0),a
    ld (ix+1),0
    ld hl,(EB_SY)
    ld de,512
    add hl,de
    ld (ix+2),l
    ld (ix+3),h
    ld a,(EO_DX)
    ld (ix+4),a
    ld (ix+5),0
    ld a,(EB_PG)
    ld d,a
    ld e,10
    ld hl,(EB_DY)
    add hl,de
    ld (ix+6),l
    ld (ix+7),h
    ld a,(EO_W)
    ld (ix+8),a
    or a
    ld a,0
    jr nz,eo_nx
    ld a,1
eo_nx:
    ld (ix+9),a
    ld a,(EB_N)
    ld (ix+10),a
    ld (ix+11),0
    ld (ix+12),0
    ld (ix+13),0
    ld (ix+14),$D0
    ld de,15
    add ix,de
    ld (CLIST_P),ix
    ld hl,CLIST_N
    inc (hl)
    ret

; ---- etat 2 : copie du terrain ----
ep_copy:
    ld a,(CLIST_N)
    or a
    jr nz,ec_go
    call spr_init
    ld a,3
    ld (ESTATE),a
    jp ep_end
ec_go:
    call vdp_busy
    jp nz,ep_end
    ld hl,(CLIST_R)
    ld de,CMD
    ld bc,15
    ldir
    ld (CLIST_R),hl
    ld hl,CLIST_N
    dec (hl)
    call vdp_cmd
    jp ep_end

; ---- sprites ----
spr_init:
    ld hl,SNAPSAT
    ld b,0
si_l:
    ld a,(hl)
    cp $D0
    jr z,si_e
    inc hl
    inc b
    ld a,b
    cp 64
    jr nz,si_l
si_e:
    ld a,b
    ld (SPRIDX),a
    ret

ep_spr:
    ld a,(SPRIDX)
    or a
    jr nz,es_go
    ld a,4
    ld (ESTATE),a
    jp ep_end
es_go:
    call vdp_busy
    jp nz,ep_end
    ld a,(SPRIDX)
    dec a
    ld (SPRIDX),a
    ld c,a
    ld b,0
    ld hl,SNAPSAT
    add hl,bc
    ld a,(hl)              ; Y
    inc a
    cp 192
    jp nc,ep_end
    ld (ES_Y),a
    ld hl,SNAPSAT+64
    add hl,bc
    add hl,bc
    ld a,(hl)
    ld (ES_X),a
    inc hl
    ld e,(hl)              ; numero de tuile
    ld a,(SN_R0)
    bit 3,a
    jr z,es_nosh
    ld a,(ES_X)
    sub 8
    ld (ES_X),a
es_nosh:
    ld a,c
    and 31
    add a,a
    add a,a
    add a,a
    ld (CMD+0),a
    xor a
    ld (CMD+1),a
    ld a,c
    rrca
    rrca
    and 8
    ld l,a
    ld h,0
    ld de,736
    add hl,de
    ld (CMD+2),hl
    ; destination
    ld a,(ES_X)
    ld (CMD+4),a
    xor a
    ld (CMD+5),a
    ld a,(EPAGE)
    ld d,a
    ld a,(ES_Y)
    add a,10
    ld e,a
    jr nc,es_dy
    inc d
es_dy:
    ld (CMD+6),de
    ; largeur
    ld a,(ES_X)
    cp 249
    ld a,8
    jr c,es_w
    ld a,(ES_X)
    neg
es_w:
    ld l,a
    ld h,0
    ld (CMD+8),hl
    ; hauteur
    ld a,(ES_Y)
    ld b,a
    ld a,192
    sub b
    cp 8
    jr c,es_h
    ld a,8
es_h:
    ld l,a
    ld h,0
    ld (CMD+10),hl
    xor a
    ld (CMD+12),a
    ld (CMD+13),a
    ld a,$98               ; LMMM, TIMP
    ld (CMD+14),a
    call vdp_cmd
    jp ep_end

; ---- bascule de page a la VBlank (appelee par h_irq, interruptions coupees) ----
irq_flip:
    ld a,(ESTATE)
    cp 4
    ret nz
    call vdp_busy
    ret nz
    ld a,(PALVALID)
    or a
    jr z,if_nopal
    xor a
    out ($99),a
    ld a,$90
    out ($99),a
    ld hl,PALBUF
    ld bc,$209A
    otir
if_nopal:
    ld a,(SN_R7)
    and $0F
    ld l,a
    ld h,0
    ld de,LUTS
    add hl,de
    ld a,(hl)
    out ($99),a
    ld a,$87
    out ($99),a
    ld a,(EPAGE)
    ld b,a
    rrca
    rrca
    rrca
    or $1F
    out ($99),a
    ld a,$82
    out ($99),a
    ld a,b
    xor 1
    ld (EPAGE),a
    xor a
    ld (ESTATE),a
    ret

; ---- stub SAT_Upload (remplace la routine SMS) ----
msx_sat_upload:
    ld hl,ram_FrameParity
    inc (hl)
    bit 0,(hl)
    jr z,su_fwd
    ld hl,ram_C33F
    ld de,SATIMG
    ld b,64
su_r1:
    ld a,(hl)
    ld (de),a
    dec hl
    inc de
    djnz su_r1
    ld hl,ram_C3BE
    ld de,SATIMG+128
    ld b,64
su_r2:
    ld a,(hl)
    ld (de),a
    inc hl
    inc de
    ld a,(hl)
    ld (de),a
    inc de
    dec hl
    dec hl
    dec hl
    djnz su_r2
    ret
su_fwd:
    ld hl,ram_C300
    ld de,SATIMG
    ld bc,64
    ldir
    ld hl,ram_C340
    ld de,SATIMG+128
    ld bc,128
    ldir
    ret

; ---- initialisation du shim ----
