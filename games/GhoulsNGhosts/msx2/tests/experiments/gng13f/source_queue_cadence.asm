; Fixed bank 1, unused tail after the original game data.
; E774 is a general-renderer scratch byte, clear at initialisation.
org $7fab

stamp_tick:
    push af
    ld a,($c141)
    ld ($e774),a
    pop af
    jp $766f

service_skip:
    push af
    push bc
    ; Only the general SCREEN5 renderer has been qualified for this.
    ld a,($e74b)
    cp 2
    jr c,finish_service
    ld a,($c141)
    ld b,a
    ld a,($e774)
    cp b
    jr nz,finish_service
    ; No physical IRQ has serviced the source queues during this tick.
    ; Reuse the original priority, skipping the already deferred pose.
    ld a,($cd3a)
    or a
    jr nz,service_source
    ld a,($ca20)
    or a
    jr z,finish_service
service_source:
    push de
    push hl
    push ix
    push iy
    call $0692
    pop iy
    pop ix
    pop hl
    pop de
finish_service:
    pop bc
    pop af
    ; Keep the existing independent C800 service.
    jp $06a0
