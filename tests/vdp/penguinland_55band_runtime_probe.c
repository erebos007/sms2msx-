#include <stdint.h>
#include <arch/z80.h>
#include "penguinland_level01_assets.h"
#include "../../src/backend/msx2/vdp.h"

#define RESULT ((volatile uint8_t *)0xC000)
#define PATTERNS 90
#define COLS 32
#define BANDS 55

static uint8_t wait_ce(void) {
    uint16_t t=0xffff;
    while ((z80_inp(0x99)&1) && --t) {}
    return t!=0;
}
static void upload_atlas(void) {
    uint16_t p;
    uint8_t y,b;
    for(p=0;p<PATTERNS;++p) {
        uint16_t ax=(p&15)*4, ay=(p>>4)*8;
        for(y=0;y<8;++y) {
            sms2msx_vdp_set_vram_write_address(0x8000UL+(uint32_t)(ay+y)*128UL+ax);
            for(b=0;b<4;++b)
                sms2msx_vdp_write_vram_byte(penguin_patterns[p*32+y*4+b]);
        }
    }
}
static uint8_t hmmm(uint16_t sx,uint16_t sy,uint16_t dx,uint16_t dy) {
    sms2msx_vdp_write_register(32,(uint8_t)sx);
    sms2msx_vdp_write_register(33,(uint8_t)(sx>>8));
    sms2msx_vdp_write_register(34,(uint8_t)sy);
    sms2msx_vdp_write_register(35,(uint8_t)(sy>>8));
    sms2msx_vdp_write_register(36,(uint8_t)dx);
    sms2msx_vdp_write_register(37,(uint8_t)(dx>>8));
    sms2msx_vdp_write_register(38,(uint8_t)dy);
    sms2msx_vdp_write_register(39,(uint8_t)(dy>>8));
    sms2msx_vdp_write_register(40,8);
    sms2msx_vdp_write_register(41,0);
    sms2msx_vdp_write_register(42,8);
    sms2msx_vdp_write_register(43,0);
    sms2msx_vdp_write_register(44,0);
    sms2msx_vdp_write_register(45,0);
    sms2msx_vdp_write_register(46,0xd0);
    return wait_ce();
}
void runtime_main(void) {
    uint8_t band,row,x,sy,j;
    uint16_t count=0,errors=0,first_tile=0xffff;
    uint8_t first_band=0xff;
    RESULT[0]=(uint8_t)0xa5;
    RESULT[1]=0;
    RESULT[2]=0; RESULT[3]=0; RESULT[4]=0; RESULT[5]=0;
    RESULT[6]=(uint8_t)0xff;
    RESULT[7]=(uint8_t)0xff;
    RESULT[8]=(uint8_t)0xff;
    RESULT[9]=(uint8_t)0xff;
    sms2msx_vdp_set_screen5();
    RESULT[1]=0x10;
    sms2msx_vdp_blank();
    RESULT[1]=0x11;
    upload_atlas();
    RESULT[1]=0x20;
    /* Select S#2 once; poll CE directly as in the validated V9938 path. */
    sms2msx_vdp_write_register(15,2);
    RESULT[1]=0x30;
    for(band=0;band<BANDS;++band) {
        RESULT[1]=(uint8_t)(0x40+band);
        uint16_t mi=(uint16_t)band*2U*COLS, ti=0;
        for(row=0;row<2;++row) {
            for(x=0;x<COLS;++x) {
                uint16_t e=(uint16_t)penguin_tilemap[mi] |
                    ((uint16_t)penguin_tilemap[mi+1]<<8);
                uint16_t p=e&0x0fff;
                uint16_t sx,source_y,dx,dy;
                uint32_t dst;
                mi+=2;
                if(p>=PATTERNS) { RESULT[1]=0xe1; RESULT[6]=band; for(;;){} }
                sx=(p&15)*8; source_y=256+(p>>4)*8;
                dx=(uint16_t)x*8; dy=(uint16_t)(band&15)*16+(uint16_t)row*8;
                dst=(uint32_t)dy*128UL+dx/2;
                if(!hmmm(sx,source_y,dx,dy)) {
                    RESULT[1]=0xe2; RESULT[6]=band;
                    RESULT[7]=(uint8_t)ti; RESULT[8]=(uint8_t)(ti>>8);
                    for(;;){}
                }
                ++count;
                RESULT[2]=(uint8_t)count;
                RESULT[3]=(uint8_t)(count>>8);
                for(sy=0;sy<8;++sy) {
                    sms2msx_vdp_set_vram_read_address(dst+(uint32_t)sy*128UL);
                    for(j=0;j<4;++j) {
                        uint8_t got=sms2msx_vdp_read_vram_byte();
                        uint8_t want=penguin_patterns[p*32+sy*4+j];
                        if(got!=want) {
                            if(first_band==0xff) { first_band=band; first_tile=ti; }
                            if(errors!=0xffff) ++errors;
                        }
                    }
                }
                ++ti;
            }
        }
    }
    RESULT[2]=(uint8_t)count; RESULT[3]=(uint8_t)(count>>8);
    RESULT[4]=(uint8_t)errors; RESULT[5]=(uint8_t)(errors>>8);
    RESULT[6]=first_band; RESULT[7]=(uint8_t)first_tile;
    RESULT[8]=(uint8_t)(first_tile>>8);
    RESULT[1]=errors?0xe3:0x5a;
    sms2msx_vdp_unblank();
    for(;;) {}
}

void main(void) __naked {
#asm
    di
    ; Decode page-3's BIOS-selected slot ID (primary + optional secondary).
    call    0138h
    and     0C0h
    rrca
    rrca
    rrca
    rrca
    rrca
    rrca
    ld      c,a
    ld      hl,0FCC1h
    ld      e,c
    ld      d,0
    add     hl,de
    ld      a,(hl)
    bit     7,a
    jr      z,penguin_page3_unexpanded
    ld      hl,0FCC5h
    ld      e,c
    ld      d,0
    add     hl,de
    ld      a,(hl)
    rrca
    rrca
    rrca
    rrca
    and     0Ch
    or      080h
    or      c
    jr      penguin_page3_slot_ready
penguin_page3_unexpanded:
    ld      a,c
penguin_page3_slot_ready:
    ld      (0C030h),a

    ; Decode the currently selected page-2 slot.
    call    0138h
    and     030h
    rrca
    rrca
    rrca
    rrca
    ld      c,a
    ld      hl,0FCC1h
    ld      e,c
    ld      d,0
    add     hl,de
    ld      a,(hl)
    bit     7,a
    jr      z,penguin_page2_unexpanded
    ld      hl,0FCC5h
    ld      e,c
    ld      d,0
    add     hl,de
    ld      a,(hl)
    rrca
    rrca
    and     0Ch
    or      080h
    or      c
    jr      penguin_page2_slot_ready
penguin_page2_unexpanded:
    ld      a,c
penguin_page2_slot_ready:
    ld      (0C031h),a
    ld      a,(0C030h)
    ld      b,a
    ld      a,(0C031h)
    cp      b
    jr      z,penguin_page2_ready
    ld      a,b
    ld      hl,08000h
    call    0024h
penguin_page2_ready:
    ; Keep the C runtime stack in the verified page-2 RAM slot.
    ld      sp,0BFF0h
    call    _runtime_main
penguin_main_halt:
    di
    halt
    jr      penguin_main_halt
#endasm
}
