#include "banks.h"
#pragma bank 1
unsigned char sms_bank1(unsigned char x) { return (unsigned char)(sms_bank2((unsigned char)(x+0x11))+1); }
