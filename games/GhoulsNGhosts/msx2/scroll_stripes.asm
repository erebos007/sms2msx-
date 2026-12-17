; Experimental cooperative scrolling, bank 33. Caller owns the VDP (DI).
; part=0 starts; $80+n means n stripes issued; 1 resumes edge streaming.
; All descriptors and progress live in the existing resident bitmap worker.
; Erase bitmap overlays before every stripe so they are not copied as terrain.
org $a800
IFDEF GNG_SCROLL_OVERLAP
    ; The original part counter remains 1..7: stream the edge concurrently.
    ; SY/DY low bytes encode the next stripe (192 means all issued).
    ld a,(part)
    or a
    jr nz,continue_copy
    ld (cached),a
    ld (command+2),a
    ld (command+6),a
    ld a,(front)
    ld (command+3),a
    xor 1
    ld (command+7),a
IFNDEF GNG_SCROLL_PROFILE
    ld a,STRIPE
    ld (command+10),a
ENDIF
    ld a,1
    ld (part),a
continue_copy:
    ld a,(command+2)
    cp 192
    ret nc
    call ce_status
    ret nz
    ; Do not let hud_scroll interpret part=7 as a final commit yet.
    ld a,(part)
    push af
    ld a,8
    ld (part),a
    call $e7d8
    pop af
    ld (part),a
    ; Publish the fine offset in the idle window before launching HMMM.
    call adjust
IFDEF GNG_SCROLL_PROFILE
    ; Table keyed by starting row; build validates a complete partition.
    ld a,(command+2)
    ld l,a
    ld h,0
    ld de,stripe_sizes
    add hl,de
    ld a,(hl)
    ld (command+10),a
    ld hl,command
    call issue
    ld a,(command+10)
    ld hl,command+2
    add a,(hl)
ELSE
    ld hl,command
    call issue
    ld a,(command+2)
    add a,STRIPE
ENDIF
    ld (command+2),a
    ld (command+6),a
    ret
ELSE
    call ce_status
    ret nz
    ld a,(part)
    cp $80+192/STRIPE
    jr z,complete
    or a
    jr nz,submit
    ld (cached),a
    ld (command+2),a
    ld (command+6),a
    ld a,(front)
    ld (command+3),a
    xor 1
    ld (command+7),a
    ld a,STRIPE
    ld (command+10),a
    ld a,$80
    ld (part),a
submit:
    call $e7d8
    ; Publish the fine offset in the idle window before launching HMMM.
    call adjust
    ld hl,command
    call issue
    ld a,(command+2)
    add a,STRIPE
    ld (command+2),a
    ld (command+6),a
    ld hl,part
    inc (hl)
    ret
complete:
    ld a,1
    ld (part),a
    ret
ENDIF
