#include <stdint.h>
#include <arch/z80.h>
#include "penguinland_level01_assets.h"
#include "../../src/backend/msx2/vdp.h"
#include "../../games/PenguinLand/runtime/level01_stream.h"

#define RESULT ((volatile uint8_t *)0xE000)
#define PATTERNS 90
#define COLS 32
#define BANDS 55
#define COMMAND_BUDGET 8

static uint16_t errors;
static uint16_t first_tile;
static uint8_t first_band;
static uint16_t frames;
static uint8_t max_commands_per_frame;
static uint8_t vblank_overruns;

static void upload_atlas(void)
{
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

/* S#1 bit 0 is the VDP vertical-interrupt flag; reading it clears the flag. */
static void wait_vblank(void)
{
    uint8_t status;
    sms2msx_vdp_write_register(15,1);
    /* Clear any flag left by the previous diagnostic readback. */
    status=z80_inp(SMS2MSX_VDP_PORT_CONTROL);
    do {
        status=z80_inp(SMS2MSX_VDP_PORT_CONTROL);
    } while(!(status&1));
    sms2msx_vdp_write_register(15,2);
}

static void verify_band(uint8_t band)
{
    uint8_t row,x,y,j;
    uint16_t tile=0;
    uint16_t map_index=(uint16_t)band*2U*COLS;
    for(row=0;row<2;++row) {
        for(x=0;x<COLS;++x) {
            uint16_t entry=(uint16_t)penguin_tilemap[map_index] |
                ((uint16_t)penguin_tilemap[map_index+1]<<8);
            uint16_t p=entry&0x0fff;
            uint16_t dy=(uint16_t)(band&15)*16U+(uint16_t)row*8U;
            uint16_t dx=(uint16_t)x*8U;
            uint32_t dst=(uint32_t)dy*128UL+dx/2;
            map_index+=2;
            if(p>=PATTERNS) {
                if(first_band==0xff) { first_band=band; first_tile=tile; }
                if(errors!=0xffff) ++errors;
                ++tile;
                continue;
            }
            for(y=0;y<8;++y) {
                sms2msx_vdp_set_vram_read_address(dst+(uint32_t)y*128UL);
                for(j=0;j<4;++j) {
                    uint8_t got=sms2msx_vdp_read_vram_byte();
                    uint8_t want=penguin_patterns[p*32+y*4+j];
                    if(got!=want) {
                        if(first_band==0xff) { first_band=band; first_tile=tile; }
                        if(errors!=0xffff) ++errors;
                    }
                }
            }
            ++tile;
        }
    }
}

static void pump_one_frame(void)
{
    uint8_t executed;
    wait_vblank();
    executed=penguinland_level01_stream_pump(COMMAND_BUDGET);
    ++frames;
    if(executed>max_commands_per_frame)
        max_commands_per_frame=executed;
    if(executed>COMMAND_BUDGET)
        RESULT[1]=0xe5;
    /* Check the HMMM batch deadline before the intentionally expensive readback. */
    sms2msx_vdp_write_register(15,1);
    if(z80_inp(SMS2MSX_VDP_PORT_CONTROL)&1)
        ++vblank_overruns;
    {
        uint8_t completed;
        if(penguinland_level01_stream_take_completed_band(&completed))
            verify_band(completed);
    }
}

void runtime_main(void)
{
    uint8_t step;
    RESULT[0]=0xa5;
    RESULT[1]=0;
    RESULT[2]=RESULT[3]=RESULT[4]=RESULT[5]=0;
    RESULT[6]=0xff;
    RESULT[7]=RESULT[8]=0xff;
    RESULT[9]=0;
    RESULT[10]=RESULT[11]=RESULT[12]=RESULT[13]=0;
    errors=0;
    first_band=0xff;
    first_tile=0xffff;
    frames=0;
    max_commands_per_frame=0;
    vblank_overruns=0;

    sms2msx_vdp_set_screen5();
    sms2msx_vdp_blank();
    upload_atlas();
    penguinland_level01_stream_init(penguin_tilemap);
    if(!penguinland_level01_stream_request_preload()) {
        RESULT[1]=0xe4;
        for(;;) {}
    }

    /* Preload all 16 physical ring slots before allowing scrolling. */
    while(!penguinland_level01_stream_preload_complete()) {
        pump_one_frame();
        if(penguinland_level01_stream_fault()) {
            RESULT[1]=0xe2;
            for(;;) {}
        }
    }
    RESULT[9]=16;

    /* Each 16-pixel scroll step requests exactly the next world band. */
    for(step=1;step<=39;++step) {
        if(!penguinland_level01_stream_request_scroll_step(step)) {
            RESULT[1]=0xe4;
            for(;;) {}
        }
        while(penguinland_level01_stream_busy()) {
            pump_one_frame();
            if(penguinland_level01_stream_fault()) {
                RESULT[1]=0xe2;
                for(;;) {}
            }
        }
    }

    RESULT[2]=(uint8_t)penguinland_level01_stream_command_count();
    RESULT[3]=(uint8_t)(penguinland_level01_stream_command_count()>>8);
    RESULT[4]=(uint8_t)errors;
    RESULT[5]=(uint8_t)(errors>>8);
    RESULT[6]=first_band;
    RESULT[7]=(uint8_t)first_tile;
    RESULT[8]=(uint8_t)(first_tile>>8);
    RESULT[10]=(uint8_t)frames;
    RESULT[11]=(uint8_t)(frames>>8);
    RESULT[12]=max_commands_per_frame;
    RESULT[13]=vblank_overruns;
    RESULT[1]=(errors || max_commands_per_frame>COMMAND_BUDGET || vblank_overruns ||
               !penguinland_level01_stream_all_complete())?0xe3:0x5a;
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
    ld      (0E030h),a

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
    ld      (0E031h),a
    ld      a,(0E030h)
    ld      b,a
    ld      a,(0E031h)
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
