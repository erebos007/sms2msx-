#include "../z80core/z80.c"
static uint8_t M[65536];static uint8_t r(void*u,uint16_t a){return M[a];}static void w(void*u,uint16_t a,uint8_t v){M[a]=v;}
static uint8_t in(z80*z,uint8_t p){return 0;}static void out(z80*z,uint8_t p,uint8_t v){}
int main(){FILE*f=fopen("sat.bin","rb");fread(M+0x4000,1,0x1000,f);for(int k=0;k<2;k++){z80 z;z80_init(&z);z.read_byte=r;z.write_byte=w;z.port_in=in;z.port_out=out;z.pc=0x4000;z.sp=0xF000;unsigned long m=0;while(!z.halted){int o=M[z.pc];m+=1+(o==0xCB||o==0xED||o==0xDD||o==0xFD);z80_step(&z);}
printf("passage %d : %lu T + %lu attentes M1 = %.2f ms ; sat[4..7]=%d %d %d %d ; col %02x %02x %02x ; terminateur %d\n",k,z.cyc,m,(z.cyc+m)/3579.5,M[0xC104],M[0xC105],M[0xC106],M[0xC107],M[0xC200],M[0xC201],M[0xC202],M[0xC100+28*4]);}}
