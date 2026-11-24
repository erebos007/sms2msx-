#include <stdint.h>
#include <assert.h>
#include <stdio.h>
#include "egg13_vertical.h"
#include "egg13_contact.h"

static void check_contact(void)
{
    assert(pl_egg13_contact(114, 128, 0x20, 0)==PL_EGG13_LAND);
    assert(pl_egg13_contact(114, 104, 0x20, 0)==PL_EGG13_ROUND_OUTCOME);
    assert(pl_egg13_contact(136, 128, 0x20, 0)==PL_EGG13_LAND);
    assert(pl_egg13_contact(137, 128, 0x20, 0)==PL_EGG13_ROUND_OUTCOME);
    assert(pl_egg13_contact(114, 128, 0xe0, 0)==PL_EGG13_LAND);
    assert(pl_egg13_contact(114, 128, 0xe0, 1)==PL_EGG13_NO_CONTACT);
    assert(pl_egg13_contact(114, 128, 0x90, 0)==PL_EGG13_NO_CONTACT);
    assert(pl_egg13_contact(114, 128, 0x00, 0)==PL_EGG13_NO_CONTACT);
    assert(pl_egg13_contact(4, 0xfc, 0x20, 0)==PL_EGG13_LAND);
    assert(pl_egg13_contact(5, 0xfc, 0x20, 0)==PL_EGG13_ROUND_OUTCOME);
    assert(pl_egg13_contact(0xb7, 0xc0, 0, 0)==PL_EGG13_NO_CONTACT);
    assert(pl_egg13_contact(0xb8, 0xc0, 0, 0)==PL_EGG13_ROUND_OUTCOME);
}

int main(void){
 uint16_t vy=0; uint32_t y=80UL<<8;unsigned i;
 /* Pure ROM-model arithmetic: Y[1]=80, Y[5]=82.5, Y[10]=91.25. */
 for(i=1;i<=10;i++){
  y=pl_egg13_integrate_y(y,&vy);
  if(i==1){assert(y==(80UL<<8));assert(vy==0x0040);}
  if(i==5){assert(y==((82UL<<8)+0x80));assert(vy==0x0140);}
  if(i==10){assert(y==((91UL<<8)+0x40));assert(vy==0x0280);}
 }
 for(i=0;i<100;i++)y=pl_egg13_integrate_y(y,&vy);
 assert(vy==0x0700);
 vy=0x07f0;
 assert(pl_egg13_integrate_y(0,&vy)==0x07f0UL);
 assert(vy==0x0800);
 /* WORLD values beyond 255 must never wrap when converted to integer. */
 y=254UL<<8;vy=0x0600;
 y=pl_egg13_integrate_y(y,&vy);
 assert((y>>8)==260U);
 check_contact();
 puts("PASS egg13 integrator, WORLD range and center-contact routing");return 0;
}
