#include "banks.h"
extern unsigned int sms_level01_crc(void) __banked;
int main(void) {
volatile unsigned char * const p=(volatile unsigned char *)0xC000;
unsigned char fail=0;
p[0]=0;
p[3]=sms_bank1(18);
if(p[3]!=42)++fail;
p[4]=sms_bank2(32);
if(p[4]!=38)++fail;
p[5]=sms_bank3(32);
if(p[5]!=41)++fail;
p[6]=sms_bank4(32);
if(p[6]!=44)++fail;
p[7]=sms_bank5(32);
if(p[7]!=47)++fail;
p[8]=sms_bank6(32);
if(p[8]!=50)++fail;
p[9]=sms_bank7(32);
if(p[9]!=53)++fail;
p[10]=sms_bank1(1);
if(p[10]!=25)++fail;
 { unsigned int crc=sms_level01_crc();p[12]=(unsigned char)crc;p[13]=(unsigned char)(crc>>8);}
    p[2]=fail;
p[0]=0xA5;p[1]=0x5A;
for(;;) {}
return 0;
}
