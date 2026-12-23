#include "../z80core/z80.c"
#include <stdlib.h>
#include <string.h>
static uint8_t rom[1<<19],ram[8192],vram[16384],cram[32],reg[16],mp[4]={0,0,1,2};
static int nb,latch,code,addr,rdbuf,st,line,lcnt,lirq,pad=0xFF,frame,rec;
static int w_pat,w_nt,w_ntchg,w_cram,w_sat,w_act,rd_v,regmid;static int scx[262+60],scy[330];
static uint8_t patd[512];static unsigned long hist[65536];static long dly,m1d,spr,idle,vdpT,m1,m1i,m1v;static int stg=-1,act;
static int ntvis;static int rr,rr9,tk;static int OPT;static unsigned long pp[6][65536];static int PC;static FILE*TR;static int nt_=0; static uint8_t fb[192][256][3];
static uint8_t mrb(void*u,uint16_t a){if(a<0x400)return rom[a];if(a<0xC000){int b=mp[1+(a>>14)]%nb;return rom[b*16384+(a&16383)];}return ram[a&8191];}
static void mwb(void*u,uint16_t a,uint8_t v){if(a>=0xC000){ram[a&8191]=v;if(a>=0xFFFC)mp[a&3]=v;}}
static uint8_t pin(z80*z,uint8_t p){pp[(p>=0xC0)?0:(p>=0x80)?((p&1)?1:2):(p>=0x40)?3:4][PC]++;if(p>=0xC0)return (p&1)?0xFF:pad; if(p>=0x80){if(p&1){uint8_t s=st;st=0;lirq=0;latch=0;return s;}latch=0;uint8_t v=rdbuf;rdbuf=vram[addr&16383];addr++;rd_v++;return v;}
 if(p>=0x40){if(!(p&1)){int l=line;return l>242?l-57:l;}return 0;}return 0xFF;}
static void pout(z80*z,uint8_t p,uint8_t v){if((OPT&2)&&p>=0x80&&p<0xC0&&!(p&1)&&code!=3&&(addr&16383)<0x3800){latch=0;rdbuf=v;addr++;return;}if(p<0x80||p>=0xC0)return; if(p&1){if(!latch){addr=(addr&0x3F00)|v;latch=1;}else{latch=0;code=v>>6;addr=(addr&255)|((v&63)<<8);if(code==0){rdbuf=vram[addr&16383];addr++;}if(code==2){int r=v&15;if(line<192&&r!=15&&reg[r]!=(addr&255))regmid|=1<<r;reg[r]=addr&255;code=1;}}}
 else{latch=0;rdbuf=v;int a=addr&16383;addr++;if(code==3){if(cram[a&31]!=v)w_cram++;cram[a&31]=v;return;}
  if(line<192)w_act++; if(a>=0x3F00)w_sat++;else if(a>=0x3800){w_nt++;if(vram[a]!=v)w_ntchg++;}else{if(vram[a]!=v){w_pat++;patd[a>>5]=1;}}
  vram[a]=v;}}
static void draw(int y){int l=(y<16&&(reg[0]&64))?0:reg[8];int yy=(y+reg[9])%224;uint8_t pr[256];
 for(int x=0;x<256;x++){int sx=(x-l)&255;uint8_t*n=vram+0x3800+((yy>>3)*64)+((sx>>3)*2);int e=n[0]|n[1]<<8;int t=e&511,py=yy&7,px=sx&7;if(e&1024)py=7-py;if(!(e&512))px=7-px;uint8_t*q=vram+t*32+py*4;int c=((q[0]>>px)&1)|((q[1]>>px)&1)<<1|((q[2]>>px)&1)<<2|((q[3]>>px)&1)<<3;pr[x]=(e&4096)&&c;int col=cram[c+((e&2048)?16:0)];if(x<8&&(reg[0]&32)){col=cram[16+(reg[7]&15)];pr[x]=1;}
 for(int k=0;k<3;k++)fb[y][x][k]=((col>>(2*k))&3)*85;}
 int cnt=0;uint8_t dn[256]={0};for(int i=0;i<64&&cnt<8;i++){int sy=vram[0x3F00+i];if(sy==0xD0)break;sy=(sy+1)&255;if(sy>240)sy-=256;int h=(reg[1]&2)?16:8;if(y<sy||y>=sy+h)continue;cnt++;int sx=vram[0x3F80+2*i]-((reg[0]&8)?8:0),t=vram[0x3F81+2*i]|((reg[6]&4)?256:0);if(h==16)t&=~1;uint8_t*q=vram+t*32+(y-sy)*4;for(int k=0;k<8;k++){int x=sx+k,b=7-k;if(x<0||x>255||dn[x])continue;int c=((q[0]>>b)&1)|((q[1]>>b)&1)<<1|((q[2]>>b)&1)<<2|((q[3]>>b)&1)<<3;if(!c)continue;dn[x]=1;if(pr[x])continue;int col=cram[16+c];for(int m=0;m<3;m++)fb[y][x][m]=((col>>(2*m))&3)*85;}}}
int main(int c,char**v){FILE*f=fopen(v[1],"rb");int n=fread(rom,1,sizeof rom,f);nb=n/16384;stg=atoi(v[2]);act=atoi(v[3]);int NF=atoi(v[4]);if(c>7)OPT=atoi(v[7]);{char q[300];sprintf(q,"%s.trace",v[6]);TR=fopen(q,"wb");}int mode=atoi(v[5]);char*out=v[6];
 z80 z;z80_init(&z);z.read_byte=mrb;z.write_byte=mwb;z.port_in=pin;z.port_out=pout;z.sp=0xDFF0;int start=-1;FILE*o=NULL;char fn[300];sprintf(fn,"%s.csv",out);o=fopen(fn,"w");
 fprintf(o,"f,gf,mode,stage,act,r0,r1,r8,r9,regmid,idleT,pat,tiles,nt,ntchg,cram,sat,actw,rdv,nspr,vdpT,m1,m1i,m1v,bgtiles,bgcells,sptiles,r10,dly,m1d,spr\n");sprintf(fn,"%s.dump",out);FILE*d=fopen(fn,"wb");
 for(frame=0;frame<NF;frame++){w_pat=w_nt=w_ntchg=w_cram=w_sat=w_act=rd_v=regmid=0;idle=0;dly=m1d=spr=vdpT=m1=m1i=m1v=0;memset(patd,0,512);
  int gf=start<0?-1:frame-start; if(start<0){pad=0xFF;if((frame%20)<4)pad&=~0x10;}else if(0){if(mode>=1)pad&=~8; if(mode==2){if(gf%30<4)pad&=~0x10;if(gf%45<6)pad&=~0x20;} if(mode==3){if((gf%50)<20)pad&=~0x20;if(gf%16<4)pad&=~0x10;} }
  int r8a=0,r9a=0; 
  for(line=0;line<313;line++){if(line<192)draw(line); if(line==20){r8a=reg[8];r9a=reg[9];}
   if(line<=192){if(lcnt--==0){lcnt=reg[10];lirq=1;}}else lcnt=reg[10]; if(line==193)st|=0x80;
   unsigned long t=(unsigned long)(frame*313L+line+1)*228;while(z.cyc<t){int q=((st&0x80)&&(reg[1]&32))||(lirq&&(reg[0]&16));if(q&&z.iff1){z80_gen_int(&z,0xFF);}else z.int_pending=0;
    if(z.pc==0x1507&&start<0){start=frame;if(stg>=0){ram[0x1FD0]=stg;ram[0x1FD1]=act;}} PC=z.pc; if(start>=0&&(z.pc==0x0CA8)){rr++;if(!(OPT&16))z.r=(tk*37+rr)&127;} if(start>=0&&z.pc==0x9DCF&&mp[3]==9)rr9++;
 if((OPT&1)&&start>=0){ if(z.pc==0x0B3D||z.pc==0x035A-0x13){ if(z.pc==0x0B3D){z.pc=mrb(0,z.sp)|mrb(0,z.sp+1)<<8;z.sp+=2;} } }
 if((OPT&64)&&start>=0&&z.pc==0x0BF8&&(mrb(0,z.sp)|mrb(0,z.sp+1)<<8)==0x1A56){z.c=0x40;z.a=0x40;z.pc=mrb(0,z.sp)|mrb(0,z.sp+1)<<8;z.sp+=2;}
 if((OPT&4)&&start>=0&&z.pc==0x0347){z.pc=mrb(0,z.sp)|mrb(0,z.sp+1)<<8;z.sp+=2;}
 if(z.pc==0x00BD&&start>=0&&!nt_){fwrite(ram,1,8192,TR);nt_=1;tk++; ram[0x1FC8]=0x14;{int gf=tk;pad=0xFF;if(gf>150){pad&=~8;if(gf%30<4)pad&=~0x10;if(gf%45<6)pad&=~0x20;if((gf%200)<30)pad&=~0x20;}}} if(z.pc!=0x00BD&&z.pc!=0x00BE&&z.pc!=0x00BF&&z.pc<0x38)nt_=nt_; if(z.pc==0x00C1)nt_=0;
 unsigned long c0=z.cyc;uint16_t p=z.pc;int o1=mrb(0,p),o2=mrb(0,p+1);int m=1+(o1==0xCB||o1==0xED||o1==0xDD||o1==0xFD);z80_step(&z);if(OPT&8)z.cyc-=(z.cyc-c0)/2;m1+=m;if(p>=IDL0&&p<=IDL1)m1i+=m;if(p>=0x0B3D&&p<=0x0B5C){dly+=z.cyc-c0;m1d+=m;}if(p>=0x0BF8&&p<=0x0C8E)spr+=z.cyc-c0+m;if(p>=0x0312&&p<0x07FB){vdpT+=z.cyc-c0;m1v+=m;}if(start>=0&&gf>150)hist[p]+=z.cyc-c0; if(p>=IDL0&&p<=IDL1)idle+=z.cyc-c0;}
  }
  int nt=0;for(int i=0;i<448;i++)nt+=patd[i];int ns=0;for(int i=0;i<64;i++){int y=vram[0x3F00+i];if(y==0xD0)break;if(y<191||y>248)ns++;}
  int bt=0,bc=0,sp=0;for(int i=0;i<448;i++)if(patd[i]){int k=0;for(int e=64;e<768;e++)if((vram[0x3800+2*e]|(vram[0x3801+2*e]&1)<<8)==i)k++;if(k){bt++;bc+=k;}for(int j=0;j<64;j++){if(vram[0x3F00+j]==0xD0)break;if(i<256&&vram[0x3F81+2*j]==i&&vram[0x3F00+j]<192){sp++;break;}}}
  fprintf(o,"%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%ld,%d,%d,%d,%d,%d,%d,%d,%d,%d,%ld,%ld,%ld,%ld,%d,%d,%d,%d,%ld,%ld,%ld\n",frame,gf,0,ram[0x1FD0],ram[0x1FD1],reg[0],reg[1],r8a,r9a,regmid,idle,w_pat,nt,w_nt,w_ntchg,w_cram,w_sat,w_act,rd_v,ns,vdpT,m1,m1i,m1v,bt,bc,sp,reg[10],dly,m1d,spr);
  if(gf>=150&&gf%5==0){fwrite(&gf,4,1,d);fwrite(vram,1,16384,d);fwrite(cram,1,32,d);fwrite(reg,1,16,d);}
  if(gf>=0&&gf%400==200){sprintf(fn,"%s_%04d.ppm",out,gf);FILE*p=fopen(fn,"wb");fprintf(p,"P6 256 192 255\n");fwrite(fb,1,sizeof fb,p);fclose(p);}
 }
 fprintf(stderr,"start=%d R=%d %d\n",start,rr,rr9);{const char*nn[]={"pad","stat","vdata","vh","mem"};for(int q=0;q<5;q++){printf("%s:",nn[q]);for(int i=0;i<65536;i++)if(pp[q][i])printf(" %04X=%lu",i,pp[q][i]);printf("\n");}}for(int k=0;k<10;k++){int b=0;for(int i=0;i<65536;i++)if(hist[i]>hist[b])b=i;fprintf(stderr,"%04X:%lu ",b,hist[b]);hist[b]=0;}fprintf(stderr,"\n");}
