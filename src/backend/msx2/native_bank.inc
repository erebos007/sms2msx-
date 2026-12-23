; A selects a 16K window on page 2. Caller provides current in RAM.
switch:
    ld (current),a
IFDEF SMALLBANK
    push af
    add a,a
    ld ($7000),a
    inc a
    ld ($7800),a
    pop af
ELSE
    ld ($7000),a
ENDIF
    ret
