IFDEF SMS2MSX_MEGAROM
SECTION CODE_1
ELSE
SECTION code_compiler
ENDIF
PUBLIC demo_color
EXTERN demo_color_state
demo_color:
    ld a,(demo_color_state)
    or a
    ld l,15
    ret z
    ld l,6
    ret
