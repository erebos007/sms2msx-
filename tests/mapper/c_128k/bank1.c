#include "banks.h"
#pragma bank 1
const unsigned char sms_bank1_return_data[2] = {0x37, 0x38};

unsigned char sms_bank1(unsigned char x)
{
    unsigned char nested = sms_bank2((unsigned char)(x + 0x11));
    unsigned char index = nested & 1;

    /* The nested call must restore bank 1 before this ROM read. */
    return (unsigned char)(nested + sms_bank1_return_data[index] - index - 0x36);
}
