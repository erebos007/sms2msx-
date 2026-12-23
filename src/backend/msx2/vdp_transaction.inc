; Cooperative transaction for SCREEN5 page + R18 + sprite table publication.
; Requires vdp_command_queue.inc and VDPT_BASE (8 private RAM bytes).
; Exclusive VDP owner, S0 selected, no foreign command or CPU VRAM write
; to the transaction's regions until drain. Caller fills hidden SAT and
; streams descriptors into FIFO; explicitly seals when all are enqueued. No cancellation of in-flight CE.
; Input revision is an 8-bit epoch: caller must prevent wrap while active.
; R2/R5/R18 already encoded, R11=0 invariant; caller validates page/VRAM.
; begin: A=revision, B=R2, C=R5, D=R18. Return A=0 or 1 busy.
; seal: A=0 success, 1 not open. Producer must enqueue no more for this job.
; poll: A=0 idle, 1 composing, 2 ready (no writes to displayed registers).
; publish: ONLY during verified VBlank, A=current revision. A=0 not ready,
; 1 committed, 2 discarded stale revision. AF BC DE HL scratch.
; publish must complete before active scan; no IRQ may interleave ports.
; Caller tracks front and hidden ownership, never reuses live SAT/patterns.
defc vdpt_state=VDPT_BASE
defc vdpt_revision=VDPT_BASE+1
defc vdpt_r2=VDPT_BASE+2
defc vdpt_r5=VDPT_BASE+3
defc vdpt_r18=VDPT_BASE+4
defc vdpt_commits=VDPT_BASE+5
defc vdpt_discards=VDPT_BASE+6
defc vdpt_sealed=VDPT_BASE+7
vdpt_init:
    call vdpq_init
    ld (vdpt_state),a
    ld (vdpt_commits),a
    ld (vdpt_discards),a
    ld (vdpt_sealed),a
    ret
vdpt_begin:
    ld e,a
    ld a,(vdpt_state)
    or a
    jr z,vdpt_free
    ld a,1
    ret
vdpt_free:
    xor a
    ld (vdpt_sealed),a
    ld a,e
    ld (vdpt_revision),a
    ld a,b
    ld (vdpt_r2),a
    ld a,c
    ld (vdpt_r5),a
    ld a,d
    ld (vdpt_r18),a
    ld a,1
    ld (vdpt_state),a
    xor a
    ret
vdpt_seal:
    ld a,(vdpt_state)
    cp 1
    ld a,1
    ret nz
    ld (vdpt_sealed),a
    xor a
    ret
vdpt_poll:
    ld a,(vdpt_state)
    dec a
    jr z,vdpt_work
    inc a
    ret
vdpt_work:
    call vdpq_poll
    or a
    ld a,1
    ret nz
    ld a,(vdpt_sealed)
    or a
    ld a,1
    ret z
    ld a,2
    ld (vdpt_state),a
    ret
vdpt_publish:
    ld b,a
    ld a,(vdpt_state)
    cp 2
    jr z,vdpt_check
    xor a
    ret
vdpt_check:
    ld a,(vdpt_revision)
    cp b
    jr nz,vdpt_stale
    ; Queue drained and no foreign VDP owner: CE remains idle.
vdpt_commit_io:
    ld a,(vdpt_r2)
    out ($99),a
    ld a,$82
    out ($99),a
    ld a,(vdpt_r5)
    out ($99),a
    ld a,$85
    out ($99),a
    ld a,(vdpt_r18)
    out ($99),a
    ld a,$92
    out ($99),a
    xor a
    ld (vdpt_state),a
    ld hl,vdpt_commits
    inc (hl)
    ld a,1
    ret
vdpt_stale:
    xor a
    ld (vdpt_state),a
    ld hl,vdpt_discards
    inc (hl)
    ld a,2
    ret
