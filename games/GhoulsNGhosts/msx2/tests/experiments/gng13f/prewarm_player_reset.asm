org $ffe0
    ld ($e791),a
    ld ($e7a3),a
    push af
    dec a
    ld ($e78d),a
IFDEF GNG_ZONE_CAP
    ; The first corridor's keyboard replay needs the shorter presentation
    ; cap. Keep the second corridor at six after the natural zone entry.
    ld a,($c06b)
    or a
    ld a,5
    jr z,select_cap
    ld a,6
select_cap:
    ld ($fa7e),a
ENDIF
    pop af
    ret
