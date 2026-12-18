; Banc d'essai VDP (v11 prototype 2) : defilement continu SCREEN 5 en bandes de 16 pixels + R#18, avec M sprites logiciels (LMMM TIMP) par image.
; Mesure sous openMSX si le lot de commandes d'une image tient dans l'image (drapeau F de S#0 deja leve a la fin du lot = debordement).
; Resultats en RAM a $C000 (par phase : debordements, tours d'attente CE) ; marque $C100 = 'DONE' en fin de test.
; Toutes les variables sont en RAM ($C0F0-$C0FA) : la ROM ($4000-$7FFF) est en lecture seule.
VDPD equ $98
VDPC equ $99
RES  equ $C000
SPIN equ $C0F0
OVR  equ $C0F2
FRM  equ $C0F4
VPG  equ $C0F6
PPX  equ $C0F7
nph  equ $C0F8
spd  equ $C0F9
msp  equ $C0FA
    org $4000
    db 'A','B'
    dw init
    dw 0,0,0,0,0,0
init:
    di
    ld sp,$F300
    ld hl,vdp_regs
    ld b,12
    ld c,0
ir_l:
    ld a,(hl)
    inc hl
    out (VDPC),a
    ld a,c
    or $80
    out (VDPC),a
    inc c
    djnz ir_l
    xor a
    out (VDPC),a
    ld a,$92
    out (VDPC),a
    xor a
    out (VDPC),a
    ld a,$97
    out (VDPC),a
    ld hl,fill_blocks
    ld b,@NFILL@
fl_l:
    push bc
    call vdp_cmd
    pop bc
    djnz fl_l
    call wait_ce
    ld hl,phases
    ld ix,RES
    ld a,@NPH@
    ld (nph),a
ph_l:
    ld a,(hl)
    ld (spd),a
    inc hl
    ld a,(hl)
    ld (msp),a
    inc hl
    ld e,(hl)
    inc hl
    ld d,0
    push hl
    ld (FRM),de
    ld hl,0
    ld (SPIN),hl
    ld (OVR),hl
    xor a
    ld (VPG),a
    ld (PPX),a
fr_l:
    call wait_vbl
    ; affichage : page visible et ajustement H = (p + 8) & 15
    ld a,(VPG)
    or a
    ld a,$1F
    jr z,pg_ok
    ld a,$3F
pg_ok:
    out (VDPC),a
    ld a,$82
    out (VDPC),a
    ld a,(PPX)
    add a,8
    and 15
    out (VDPC),a
    ld a,$92
    out (VDPC),a
    ; bandes : une par pixel de defilement
    ld a,(spd)
    ld b,a
st_l:
    push bc
    ld a,(VPG)
    add a,a
    add a,a
    add a,a
    add a,a
    ld c,a
    ld a,(PPX)
    add a,c
    ld l,a
    ld h,0
    ld d,h
    ld e,l
    add hl,hl
    add hl,hl
    add hl,hl
    add hl,hl
    or a
    sbc hl,de
    ld de,strip_blocks
    add hl,de
    call vdp_cmd
    ld a,(PPX)
    inc a
    cp 16
    jr nz,st_n
    xor a
    ld c,a
    ld a,(VPG)
    xor 1
    ld (VPG),a
    ld a,c
st_n:
    ld (PPX),a
    pop bc
    djnz st_l
    ; sprites logiciels
    ld a,(msp)
    or a
    jr z,sp_done
    ld b,a
    ld c,0
sp_l:
    push bc
    ld a,(VPG)
    add a,a
    add a,a
    add a,a
    add a,a
    add a,c
    ld l,a
    ld h,0
    ld d,h
    ld e,l
    add hl,hl
    add hl,hl
    add hl,hl
    add hl,hl
    or a
    sbc hl,de
    ld de,sprite_blocks
    add hl,de
    call vdp_cmd
    pop bc
    inc c
    djnz sp_l
sp_done:
    call wait_ce
    ; debordement ?
    xor a
    out (VDPC),a
    ld a,$8F
    out (VDPC),a
    in a,(VDPC)
    rlca
    jr nc,no_ovr
    ld hl,(OVR)
    inc hl
    ld (OVR),hl
no_ovr:
    ld hl,(FRM)
    dec hl
    ld (FRM),hl
    ld a,h
    or l
    jp nz,fr_l
    ; fin de phase : resultats
    ld hl,(OVR)
    ld (ix+0),l
    ld (ix+1),h
    ld hl,(SPIN)
    ld (ix+2),l
    ld (ix+3),h
    pop hl
    ld de,4
    add ix,de
    ld a,(nph)
    dec a
    ld (nph),a
    jp nz,ph_l
    ld a,'D'
    ld ($C100),a
    ld a,'O'
    ld ($C101),a
    ld a,'N'
    ld ($C102),a
    ld a,'E'
    ld ($C103),a
done:
    jr done
wait_vbl:
    xor a
    out (VDPC),a
    ld a,$8F
    out (VDPC),a
wv_l:
    in a,(VDPC)
    rlca
    jr nc,wv_l
    ret
vdp_cmd:
    push hl
    call wait_ce
    pop hl
    ld a,32
    out (VDPC),a
    ld a,$91
    out (VDPC),a
    ld bc,$0F9B
    otir
    ret
wait_ce:
    ld a,2
    out (VDPC),a
    ld a,$8F
    out (VDPC),a
    ld bc,0
wc_l:
    in a,(VDPC)
    rrca
    jr nc,wc_d
    inc bc
    jr wc_l
wc_d:
    xor a
    out (VDPC),a
    ld a,$8F
    out (VDPC),a
    ld hl,(SPIN)
    add hl,bc
    ld (SPIN),hl
    ret
vdp_regs:
    db $06,$40,$1F,$FF,$03,$FF,$0F,$00,$0A,$82,$00,$00
