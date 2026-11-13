        org 08000h
start:  di
        ld a,042h
        ld (0c000h),a
        ei
        ret
