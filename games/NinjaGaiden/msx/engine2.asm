; ============================================================================
; Moteur : copie des tuiles de sprites (coherence SAT / motifs) - place en $FF30
; ============================================================================
SACT: db 0                       ; 1 : copie des tuiles de sprites en cours (les envois de motifs attendent)

; wait_sact : attend (en faisant tourner le moteur) la fin de la copie des tuiles
wait_sact:
    ld a,(SACT)
    or a
    ret z
    call engine_poll
    jr wait_sact

; ---- etat 5 : tuile de chaque sprite du SAT instantane -> reserve VRAM (y = 736..751), HMMM 8x8 ----
ep_snap:
    ld a,(SPRIDX)
    or a
    jr nz,sn_go
    xor a
    ld (SACT),a
    inc a
    ld (ESTATE),a
    jp ep_end
sn_go:
    call vdp_busy
    jp nz,ep_end
    ld a,(SPRIDX)
    dec a
    ld (SPRIDX),a
    ld c,a
    ld b,0
    ld hl,SNAPSAT
    add hl,bc
    ld a,(hl)
    inc a
    cp 192
    jp nc,ep_end
    ld hl,SNAPSAT+64
    add hl,bc
    add hl,bc
    inc hl
    ld e,(hl)
    ld d,0
    ld a,(SN_R6)
    bit 2,a
    jr z,sn_t
    inc d
sn_t:
    ld a,e
    and 31
    add a,a
    add a,a
    add a,a
    ld (CMD+0),a
    xor a
    ld (CMD+1),a
    ld a,e
    rrca
    rrca
    rrca
    rrca
    rrca
    and 7
    ld l,a
    ld a,d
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
    ld de,896
    add hl,de
    ld (CMD+2),hl
    ld a,c
    and 31
    add a,a
    add a,a
    add a,a
    ld (CMD+4),a
    xor a
    ld (CMD+5),a
    ld a,c
    rrca
    rrca
    and 8
    ld l,a
    ld h,0
    ld de,736
    add hl,de
    ld (CMD+6),hl
    ld hl,8
    ld (CMD+8),hl
    ld (CMD+10),hl
    xor a
    ld (CMD+12),a
    ld (CMD+13),a
    ld a,$D0
    ld (CMD+14),a
    call vdp_cmd
    jp ep_end

; ld_iff : A = etat de IFF2 (PE = interruptions autorisees) ; sans effet de bord sur les registres
ld_iff:
    ld a,i
    ret pe
    ld a,i
    ret
