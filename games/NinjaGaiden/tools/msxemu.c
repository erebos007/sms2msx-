
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
typedef uint8_t u8; typedef uint16_t u16; typedef uint32_t u32; typedef uint64_t u64; typedef int8_t s8;
/* ---- machine ---- */
static u8 ram[65536]; static u8 *rom; static int romsz; static int win[4]={0,1,2,3}; static int mapper_ascii8=0; static int bk2=0, bk3=0; static u32 w4000_n=0; static u16 w4000_pc[32];
static u8 vram[131072]; static u8 vreg[64]; static u8 vstat[10]; static int pal[16]; static int pal_lat=-1, pal_idx=0;
static u8 vlatch; static int vhave=0; static u32 vaddr; static u8 vrbuf; static int vwrite_mode=0;
static u64 cyc=0; static u64 cmd_busy_until=0; static u64 frame_len=71591; static u64 next_frame=71591; static int int_line=0;
static u8 kbd[16]; static u8 ppiC=0, ppiA=0xFF; static u8 psgsel=0, psgreg[16];
static u64 cmd_cycles_total=0; static int cmd_count[16]; static u64 cmd_cycles[16]; static u64 vram_wr=0, vram_rd=0, io_cnt=0;
static u32 *cntbuf=0; static int logpc=-1; static u32 calllog[262144]; static u32 calllog2[262144]; static u16 calllog3[262144]; static int logn=0; static u64 *hist; static u8 mem_wr_watch=0; static u64 *hist_sms; static u32 last_sms=0;
/* z80 */
static u8 A,F,B,C,D,E,H,L,A2,F2,B2,C2,D2,E2,H2,L2; static u16 IX,IY,SP,PC; static u8 I_,R_; static int IFF1,IFF2,IM,HALT,EIDELAY;
static int pfx=0; /* 0,0xDD,0xFD */
static u8 parity_t[256];
static u16 pcring[65536]; static int pcring_n=0; static int regw_n=0; static u16 regw_pc[32],regw_a[32]; static u8 regw_v[32]; static int nmos_bug=0; static int watch_addr=-1; static u16 cur_pc=0; static u16 watch_pcs[16]; static u8 watch_vals[16]; static int watch_n=0;
static inline u8 rd(u16 a){
  if(mapper_ascii8){ if(a>=0x4000&&a<0xC000){ u32 o=(u32)win[(a-0x4000)>>13]*0x2000+(a&0x1FFF); return o<(u32)romsz?rom[o]:0xFF; } return ram[a]; }
  if(a>=0x8000&&a<0xC000){ int b=(a<0xA000)?bk2:bk3; u32 o=(u32)b*0x2000+(a&0x1FFF); return o<(u32)romsz?rom[o]:0xFF; }
  return ram[a]; }
static inline void wr(u16 a,u8 v){
  if((int)a==watch_addr){ watch_pcs[watch_n&15]=cur_pc; watch_vals[watch_n&15]=v; watch_n++; }
  if(mapper_ascii8){
    if(a>=0x6000&&a<0x8000){ if(cur_pc<0xE000 && regw_n<32){ regw_pc[regw_n]=cur_pc; regw_a[regw_n]=a; regw_v[regw_n]=v; regw_n++; } win[(a-0x6000)>>11]=v&0x3F; return; }
    if(a>=0x4000&&a<0xC000){ if(w4000_n<32) w4000_pc[w4000_n]=cur_pc; w4000_n++; return; }
    ram[a]=v; return; }
  if(a>=0x8000&&a<0xC000){ if(a<0xA000) bk2=v&0x3F; else bk3=v&0x3F; return; }
  ram[a]=v; }

static inline u16 rd16(u16 a){return rd(a)|(rd(a+1)<<8);} static inline void wr16(u16 a,u16 v){wr(a,v&255);wr(a+1,v>>8);}
/* ---- VDP ---- */
static u32 vpix_get(int x,int y){ u32 a=(u32)y*128+(x>>1); a&=0x1FFFF; u8 v=vram[a]; return (x&1)?(v&15):(v>>4); }
static void vpix_set(int x,int y,u32 c,int op){ u32 a=(u32)y*128+(x>>1); a&=0x1FFFF; u8 v=vram[a]; u32 d=(x&1)?(v&15):(v>>4); u32 s=c&15;
  switch(op&7){case 0:d=s;break;case 1:d&=s;break;case 2:d|=s;break;case 3:d^=s;break;case 4:d=(~s)&15;break;default:d=s;}
  if(x&1) v=(v&0xF0)|d; else v=(v&0x0F)|(d<<4); vram[a]=v; }
static int g16(int r){return vreg[r]|(vreg[r+1]<<8);}
static void run_cmd(void){
  int code=vreg[46]>>4, op=vreg[46]&15; int sx=g16(32)&511, sy=g16(34)&1023, dx=g16(36)&511, dy=g16(38)&1023, nx=g16(40)&511, ny=g16(42)&1023; int arg=vreg[45];
  int dix=(arg&4)?-1:1, diy=(arg&8)?-1:1; u32 clr=vreg[44]; u64 cost=0; if(nx==0)nx=512; if(ny==0)ny=1024;
  cmd_count[code]++;
  switch(code){
   case 0xD: { /* HMMM */ int nb=(nx+1)/2; for(int j=0;j<ny;j++){ for(int i=0;i<nb;i++){ int s=((sx&~1)>>1)+i*dix, d=((dx&~1)>>1)+i*dix; u32 sa=((u32)(sy+j*diy)*128+(s&127))&0x1FFFF, da=((u32)(dy+j*diy)*128+(d&127))&0x1FFFF; vram[da]=vram[sa]; } } cost=(u64)nb*ny*64 + (u64)ny*40; break; }
   case 0xC: { /* HMMV */ int nb=(nx+1)/2; u8 v=(u8)clr; for(int j=0;j<ny;j++) for(int i=0;i<nb;i++){ int d=((dx&~1)>>1)+i*dix; vram[((u32)(dy+j*diy)*128+(d&127))&0x1FFFF]=v; } cost=(u64)nb*ny*48+(u64)ny*40; break; }
   case 0xE: { /* YMMM */ int x0=dx; int nb= dix>0 ? (256-x0)/2 : (x0+2)/2; for(int j=0;j<ny;j++) for(int i=0;i<nb;i++){ int d=((x0&~1)>>1)+i*dix; u32 sa=((u32)(sy+j*diy)*128+(d&127))&0x1FFFF, da=((u32)(dy+j*diy)*128+(d&127))&0x1FFFF; vram[da]=vram[sa]; } cost=(u64)nb*ny*48+(u64)ny*40; break; }
   case 9: { /* LMMM */ for(int j=0;j<ny;j++) for(int i=0;i<nx;i++){ u32 c=vpix_get((sx+i*dix)&255,(sy+j*diy)&1023); if((op&8)&&c==0) continue; vpix_set((dx+i*dix)&255,(dy+j*diy)&1023,c,op&7);} cost=(u64)nx*ny*64+(u64)ny*40; break; }
   case 8: { /* LMMV */ for(int j=0;j<ny;j++) for(int i=0;i<nx;i++){ if((op&8)&&(clr&15)==0) continue; vpix_set((dx+i*dix)&255,(dy+j*diy)&1023,clr,op&7);} cost=(u64)nx*ny*72+(u64)ny*40; break; }
   case 0: break;
   default: cost=1000; break; }
  cost = cost/6 + 10; cmd_busy_until=cyc+cost; cmd_cycles[code]+=cost; cmd_cycles_total+=cost; }
static void vdp_setreg(int r,u8 v){ r&=63; vreg[r]=v; if(r==46) run_cmd(); }
static void vdp_update_int(void){ int_line = ((vstat[0]&0x80) && (vreg[1]&0x20)) ? 1 : 0; }
static u8 vdp_status(void){ int s=vreg[15]&15; u8 v=0; vhave=0;
  if(s==0){ v=vstat[0]; vstat[0]&=0x3F; vdp_update_int(); return v; }
  if(s==2){ u64 ph=cyc-(next_frame-frame_len); v=0x8C; if(ph<frame_len*32/100) v|=0x40; if(cyc<cmd_busy_until) v|=1; return v; }
  return vstat[s]; }
static void vdp_out99(u8 v){ if(!vhave){ vlatch=v; vhave=1; return; } vhave=0;
  if(v&0x80){ vdp_setreg(v&0x3F, vlatch); if((v&0x3F)==1) vdp_update_int(); }
  else { vaddr=((u32)(vreg[14]&7)<<14)|((v&0x3F)<<8)|vlatch; vwrite_mode=(v&0x40)!=0; if(!vwrite_mode){ vrbuf=vram[vaddr&0x1FFFF]; vaddr++; } } }
static void inc_vaddr(void){ vaddr++; vreg[14]=(vreg[14]&0xF8)|((vaddr>>14)&7); }
static void vdp_out98(u8 v){ vram[vaddr&0x1FFFF]=v; vram_wr++; inc_vaddr(); }
static u8 vdp_in98(void){ u8 r=vrbuf; vrbuf=vram[vaddr&0x1FFFF]; vram_rd++; inc_vaddr(); return r; }
static void vdp_out9a(u8 v){ if(pal_lat<0){ pal_lat=v; } else { int r=pal_lat&7, b=v&7, g=(v>>4)&7; (void)r; pal[pal_idx&15]=((pal_lat&0x70)>>4)<<6 | (v&7)<<0 | ((v>>4)&7)<<3; pal[pal_idx&15]=(((pal_lat>>4)&7)<<6)|(((v)&7)<<3)|(pal_lat&7); /* RGB 3-3-3 : R=pal_lat>>4, B=pal_lat&7, G=v&7 */ pal_idx=(pal_idx+1)&15; pal_lat=-1; } }
static void vdp_out9b(u8 v){ int r=vreg[17]&63; if(r!=17) vdp_setreg(r,v); if(!(vreg[17]&0x80)) vreg[17]=(vreg[17]&0x80)|((r+1)&63); }
/* ports */
static u8 io_in(u8 p){ io_cnt++; switch(p){ case 0x98: return vdp_in98(); case 0x99: return vdp_status(); case 0xA8: return ppiA; case 0xA9: return kbd[ppiC&15]; case 0xA2: return psgsel==14?0xFF:psgreg[psgsel&15]; case 0xAA: return ppiC; case 0xFF: case 0xFE: case 0xFD: case 0xFC: return 0xFF; } return 0xFF; }
static void io_out(u8 p,u8 v){ io_cnt++; switch(p){ case 0x98: vdp_out98(v); break; case 0x99: vdp_out99(v); break; case 0x9A: vdp_out9a(v); break; case 0x9B: vdp_out9b(v); break; case 0xA8: ppiA=v; break; case 0xAA: ppiC=v; break; case 0xA0: psgsel=v&15; break; case 0xA1: psgreg[psgsel]=v; break; } }
/* ---- Z80 core ---- */
#define SF 0x80
#define ZF 0x40
#define YF 0x20
#define HF 0x10
#define XF 0x08
#define PF 0x04
#define NF 0x02
#define CF 0x01
static inline u16 BCr(){return (B<<8)|C;} static inline u16 DEr(){return (D<<8)|E;} static inline u16 HLr(){return (H<<8)|L;}
static inline void setBC(u16 v){B=v>>8;C=v;} static inline void setDE(u16 v){D=v>>8;E=v;} static inline void setHL(u16 v){H=v>>8;L=v;}
static inline u8 fetch(void){ u8 v=rd(PC++); return v; }
static inline u16 fetch16(void){ u16 v=rd16(PC); PC+=2; return v; }
static inline void push(u16 v){ SP-=2; wr16(SP,v); } static inline u16 pop(void){ u16 v=rd16(SP); SP+=2; return v; }
static u16 xyreg(void){ return pfx==0xDD?IX:IY; }
static u16 HLx(void){ return pfx?xyreg():HLr(); }
static void setHLx(u16 v){ if(pfx==0xDD) IX=v; else if(pfx==0xFD) IY=v; else setHL(v); }
static u8 getr(int i){ switch(i){case 0:return B;case 1:return C;case 2:return D;case 3:return E;case 4:return pfx?(xyreg()>>8):H;case 5:return pfx?(xyreg()&255):L;case 7:return A;} return 0; }
static void setr(int i,u8 v){ switch(i){case 0:B=v;break;case 1:C=v;break;case 2:D=v;break;case 3:E=v;break;case 4:if(pfx){u16 x=xyreg();x=(x&255)|(v<<8); if(pfx==0xDD)IX=x;else IY=x;}else H=v;break;case 5:if(pfx){u16 x=xyreg();x=(x&0xFF00)|v; if(pfx==0xDD)IX=x;else IY=x;}else L=v;break;case 7:A=v;break;} }
static u8 getr_plain(int i){ int sv=pfx; pfx=0; u8 v=getr(i); pfx=sv; return v; }
static void setr_plain(int i,u8 v){ int sv=pfx; pfx=0; setr(i,v); pfx=sv; }
static void alu(int op,u8 v){ u16 r; u8 a=A;
  switch(op){
   case 0: r=a+v; F=(r&0xA8)|((r&255)?0:ZF)|(((a^v^r)&HF))|((((a^r)&(v^r))&0x80)?PF:0)|((r>>8)&1); A=r; break;
   case 1: { int c=F&1; r=a+v+c; F=(r&0xA8)|((r&255)?0:ZF)|(((a^v^r)&HF))|((((a^r)&(v^r))&0x80)?PF:0)|((r>>8)&1); A=r; } break;
   case 2: r=a-v; F=(r&0xA8)|((r&255)?0:ZF)|(((a^v^r)&HF))|((((a^v)&(a^r))&0x80)?PF:0)|NF|((r>>8)&1); A=r; break;
   case 3: { int c=F&1; r=a-v-c; F=(r&0xA8)|((r&255)?0:ZF)|(((a^v^r)&HF))|((((a^v)&(a^r))&0x80)?PF:0)|NF|((r>>8)&1); A=r; } break;
   case 4: A=a&v; F=(A&0xA8)|(A?0:ZF)|HF|(parity_t[A]?PF:0); break;
   case 5: A=a^v; F=(A&0xA8)|(A?0:ZF)|(parity_t[A]?PF:0); break;
   case 6: A=a|v; F=(A&0xA8)|(A?0:ZF)|(parity_t[A]?PF:0); break;
   case 7: r=a-v; F=(v&0x28)|(r&SF)|((r&255)?0:ZF)|(((a^v^r)&HF))|((((a^v)&(a^r))&0x80)?PF:0)|NF|((r>>8)&1); break; } }
static u8 inc8(u8 v){ u8 r=v+1; F=(F&CF)|(r&0xA8)|(r?0:ZF)|(((v&15)==15)?HF:0)|((v==0x7F)?PF:0); return r; }
static u8 dec8(u8 v){ u8 r=v-1; F=(F&CF)|(r&0xA8)|(r?0:ZF)|(((v&15)==0)?HF:0)|((v==0x80)?PF:0)|NF; return r; }
static u16 add16(u16 a,u16 b){ u32 r=a+b; F=(F&(SF|ZF|PF))|((r>>8)&0x28)|((((a^b^r)>>8)&HF))|((r>>16)&1); return r; }
static u16 adc16(u16 a,u16 b){ u32 r=a+b+(F&1); F=((r>>8)&0xA8)|((r&0xFFFF)?0:ZF)|((((a^b^r)>>8)&HF))|((((a^r)&(b^r))&0x8000)?PF:0)|((r>>16)&1); return r; }
static u16 sbc16(u16 a,u16 b){ u32 r=a-b-(F&1); F=((r>>8)&0xA8)|((r&0xFFFF)?0:ZF)|((((a^b^r)>>8)&HF))|((((a^b)&(a^r))&0x8000)?PF:0)|NF|((r>>16)&1); return r; }
static int cc(int c){ switch(c){case 0:return !(F&ZF);case 1:return F&ZF;case 2:return !(F&CF);case 3:return F&CF;case 4:return !(F&PF);case 5:return F&PF;case 6:return !(F&SF);default:return F&SF;} }
static u16 rp(int p){ switch(p){case 0:return BCr();case 1:return DEr();case 2:return HLx();default:return SP;} }
static void setrp(int p,u16 v){ switch(p){case 0:setBC(v);break;case 1:setDE(v);break;case 2:setHLx(v);break;default:SP=v;} }
static u8 rot(int op,u8 v){ u8 r,c; switch(op){
  case 0: c=v>>7; r=(v<<1)|c; break; case 1: c=v&1; r=(v>>1)|(c<<7); break;
  case 2: c=v>>7; r=(v<<1)|(F&1); break; case 3: c=v&1; r=(v>>1)|((F&1)<<7); break;
  case 4: c=v>>7; r=v<<1; break; case 5: c=v&1; r=(v>>1)|(v&0x80); break; case 6: c=v>>7; r=(v<<1)|1; break; default: c=v&1; r=v>>1; }
  F=(r&0xA8)|(r?0:ZF)|(parity_t[r]?PF:0)|c; return r; }
static int cb_op(u16 addr,int mem,int idx){ /* returns cycles; if mem: operate on addr */
  u8 op=mem?rd(PC-1):0; (void)op; return 0; }
static void do_cb(void){ int cyc_add=0; u16 addr=0; int indexed=(pfx!=0); s8 d=0; u8 op;
  if(indexed){ d=(s8)fetch(); addr=xyreg()+d; op=fetch(); } else { op=fetch(); R_++; }
  int x=op>>6,y=(op>>3)&7,z=op&7; u8 v; int ismem=(z==6)||indexed;
  if(indexed) v=rd(addr); else if(z==6) v=rd(HLr()), addr=HLr(); else v=getr_plain(z);
  if(x==0){ v=rot(y,v); } else if(x==1){ u8 t=v&(1<<y); F=(F&CF)|HF|(t?0:(ZF|PF))|(t&SF)|(v&0x28); if(ismem) F=(F&~0x28)|((addr>>8)&0x28); cyc+= indexed?20:(z==6?12:8); return; }
  else if(x==2) v&=~(1<<y); else v|=(1<<y);
  if(ismem){ wr(addr,v); if(indexed&&z!=6) setr_plain(z,v); cyc+= indexed?23:15; } else { setr_plain(z,v); cyc+=8; } (void)cyc_add; }
static void block_io_cycles(void){}
static void do_ed(void){ u8 op=fetch(); R_++; int x=op>>6,y=(op>>3)&7,z=op&7,p=y>>1,q=y&1;
  if(x==1){ switch(z){
    case 0: { u8 v=io_in(C); if(y!=6) setr_plain(y,v); F=(F&CF)|(v&0xA8)|(v?0:ZF)|(parity_t[v]?PF:0); cyc+=12; } break;
    case 1: io_out(C, y==6?0:getr_plain(y)); cyc+=12; break;
    case 2: if(q==0) setHL(sbc16(HLr(), p==0?BCr():p==1?DEr():p==2?HLr():SP)); else setHL(adc16(HLr(), p==0?BCr():p==1?DEr():p==2?HLr():SP)); cyc+=15; break;
    case 3: { u16 a=fetch16(); if(q==0){ u16 v= p==0?BCr():p==1?DEr():p==2?HLr():SP; wr16(a,v);} else { u16 v=rd16(a); if(p==0)setBC(v);else if(p==1)setDE(v);else if(p==2)setHL(v);else SP=v; } cyc+=20; } break;
    case 4: { u8 a=A; A=0; alu(2,a); cyc+=8; } break;
    case 5: IFF1=IFF2; PC=pop(); cyc+=14; break;
    case 6: IM = (y&3)==0?0:((y&3)==2?1:2); cyc+=8; break;
    case 7: switch(y){ case 0: I_=A; cyc+=9; break; case 1: R_=A; cyc+=9; break; case 2: A=I_; F=(F&CF)|(A&0xA8)|(A?0:ZF)|((IFF2&&!(nmos_bug&&IFF1&&(vreg[1]&0x20)&&(cyc+9>=next_frame)))?PF:0); cyc+=9; break; case 3: A=R_; F=(F&CF)|(A&0xA8)|(A?0:ZF)|((IFF2&&!(nmos_bug&&IFF1&&(vreg[1]&0x20)&&(cyc+9>=next_frame)))?PF:0); cyc+=9; break;
       case 4: { u8 m=rd(HLr()); u8 t=A&15; A=(A&0xF0)|(m&15); wr(HLr(),(t<<4)|(m>>4)); F=(F&CF)|(A&0xA8)|(A?0:ZF)|(parity_t[A]?PF:0); cyc+=18; } break;
       case 5: { u8 m=rd(HLr()); u8 t=A&15; A=(A&0xF0)|(m>>4); wr(HLr(),(m<<4)|t); F=(F&CF)|(A&0xA8)|(A?0:ZF)|(parity_t[A]?PF:0); cyc+=18; } break; default: cyc+=8; } break; } }
  else if(x==2 && z<=3 && y>=4){ int inc=(y&1)==0; int rep=(y&2)!=0; switch(z){
    case 0: { wr(DEr(),rd(HLr())); u16 bc=BCr()-1; setBC(bc); if(inc){setHL(HLr()+1);setDE(DEr()+1);}else{setHL(HLr()-1);setDE(DEr()-1);} F=(F&(SF|ZF|CF))|(bc?PF:0); if(rep&&bc){PC-=2;cyc+=21;}else cyc+=16; } break;
    case 1: { u8 m=rd(HLr()); u8 r=A-m; u16 bc=BCr()-1; setBC(bc); setHL(inc?HLr()+1:HLr()-1); F=(F&CF)|NF|(r&SF)|(r?0:ZF)|(((A^m^r)&HF))|(bc?PF:0); if(rep&&bc&&r){PC-=2;cyc+=21;}else cyc+=16; } break;
    case 2: { u8 v=io_in(C); wr(HLr(),v); B--; setHL(inc?HLr()+1:HLr()-1); F=(B?0:ZF)|NF|(B&0xA8); if(rep&&B){PC-=2;cyc+=21;}else cyc+=16; } break;
    case 3: { u8 v=rd(HLr()); B--; io_out(C,v); setHL(inc?HLr()+1:HLr()-1); F=(B?0:ZF)|NF|(B&0xA8); if(rep&&B){PC-=2;cyc+=21;}else cyc+=16; } break; } }
  else cyc+=8; }
static void do_int(void){ HALT=0; IFF1=IFF2=0; push(PC); PC=0x38; cyc+=13; }
static void daa(void){ u8 a=A,c=0; u8 add=0; if((F&HF)||((a&15)>9)) add|=6; if((F&CF)||a>0x99){add|=0x60;c=1;}
  if(F&NF){ u8 h=((F&HF)&&((a&15)<6))?HF:0; a-=add; F=(a&0xA8)|(a?0:ZF)|NF|(parity_t[a]?PF:0)|c|(((F&HF)&&((A&15)<6))?HF:0); (void)h; }
  else { u8 hf=((A&15)>9)?HF:0; a+=add; F=(a&0xA8)|(a?0:ZF)|(parity_t[a]?PF:0)|c|hf; } A=a; }
static void step(void){
  if(EIDELAY){ EIDELAY=0; } else if(int_line && IFF1){ do_int(); return; }
  if(HALT){ cyc+=4; return; }
  u16 pc0=PC; cur_pc=pc0; pcring[pcring_n++&65535]=pc0; u64 c0=cyc; pfx=0; u8 op=fetch(); R_++; cyc+=1; /* MSX M1 wait */
  while(op==0xDD||op==0xFD){ pfx=op; cyc+=4; op=fetch(); R_++; cyc+=1; }
  int x=op>>6,y=(op>>3)&7,z=op&7,p=y>>1,q=y&1;
  switch(x){
  case 0: switch(z){
    case 0: switch(y){ case 0: cyc+=4; break; case 1: { u8 t; t=A;A=A2;A2=t; t=F;F=F2;F2=t; cyc+=4; } break;
       case 2: { s8 d=(s8)fetch(); B--; if(B){PC+=d;cyc+=13;}else cyc+=8; } break;
       case 3: { s8 d=(s8)fetch(); PC+=d; cyc+=12; } break;
       default: { s8 d=(s8)fetch(); if(cc(y-4)){PC+=d;cyc+=12;}else cyc+=7; } } break;
    case 1: if(q==0){ u16 v=fetch16(); setrp(p,v); cyc+=10; } else { u16 r=add16(HLx(),rp(p)); setHLx(r); cyc+=11; } break;
    case 2: switch(y){ case 0: wr(BCr(),A); cyc+=7; break; case 1: A=rd(BCr()); cyc+=7; break; case 2: wr(DEr(),A); cyc+=7; break; case 3: A=rd(DEr()); cyc+=7; break;
       case 4: { u16 a=fetch16(); wr16(a,HLx()); cyc+=16; } break; case 5: { u16 a=fetch16(); setHLx(rd16(a)); cyc+=16; } break;
       case 6: { u16 a=fetch16(); wr(a,A); cyc+=13; } break; default: { u16 a=fetch16(); A=rd(a); cyc+=13; } } break;
    case 3: if(q==0) setrp(p,rp(p)+1); else setrp(p,rp(p)-1); cyc+=6; break;
    case 4: case 5: { u8 v; if(y==6){ u16 a; if(pfx){ a=xyreg()+(s8)fetch(); cyc+=8; } else a=HLr(); v=rd(a); v= z==4?inc8(v):dec8(v); wr(a,v); cyc+=11; } else { v=getr(y); v= z==4?inc8(v):dec8(v); setr(y,v); cyc+=4; } } break;
    case 6: if(y==6){ u16 a; if(pfx){ a=xyreg()+(s8)fetch(); cyc+=5; } else a=HLr(); u8 v=fetch(); wr(a,v); cyc+=10; } else { u8 v=fetch(); setr(y,v); cyc+=7; } break;
    case 7: switch(y){ case 0: { u8 c=A>>7; A=(A<<1)|c; F=(F&(SF|ZF|PF))|(A&0x28)|c; } break; case 1: { u8 c=A&1; A=(A>>1)|(c<<7); F=(F&(SF|ZF|PF))|(A&0x28)|c; } break;
       case 2: { u8 c=A>>7; A=(A<<1)|(F&1); F=(F&(SF|ZF|PF))|(A&0x28)|c; } break; case 3: { u8 c=A&1; A=(A>>1)|((F&1)<<7); F=(F&(SF|ZF|PF))|(A&0x28)|c; } break;
       case 4: daa(); break; case 5: A=~A; F=(F&(SF|ZF|PF|CF))|HF|NF|(A&0x28); break; case 6: F=(F&(SF|ZF|PF))|(A&0x28)|CF; break; default: { u8 c=F&1; F=(F&(SF|ZF|PF))|(A&0x28)|(c?HF:0)|(c?0:CF); } } cyc+=4; break; } break;
  case 1: if(y==6&&z==6){ HALT=1; cyc+=4; } else if(y==6){ u16 a; if(pfx){ a=xyreg()+(s8)fetch(); cyc+=8; } else a=HLr(); wr(a,getr_plain(z)); cyc+=7; }
          else if(z==6){ u16 a; if(pfx){ a=xyreg()+(s8)fetch(); cyc+=8; } else a=HLr(); setr_plain(y,rd(a)); cyc+=7; } else { setr(y,getr(z)); cyc+=4; } break;
  case 2: { u8 v; if(z==6){ u16 a; if(pfx){ a=xyreg()+(s8)fetch(); cyc+=8; } else a=HLr(); v=rd(a); cyc+=7; } else { v=getr(z); cyc+=4; } alu(y,v); } break;
  case 3: switch(z){
    case 0: if(cc(y)){ PC=pop(); cyc+=11; } else cyc+=5; break;
    case 1: if(q==0){ u16 v=pop(); switch(p){case 0:setBC(v);break;case 1:setDE(v);break;case 2:setHLx(v);break;default:A=v>>8;F=v;} cyc+=10; }
            else switch(p){ case 0: PC=pop(); cyc+=10; break; case 1: { u8 t; t=B;B=B2;B2=t; t=C;C=C2;C2=t; t=D;D=D2;D2=t; t=E;E=E2;E2=t; t=H;H=H2;H2=t; t=L;L=L2;L2=t; cyc+=4; } break;
               case 2: PC=HLx(); cyc+=4; break; default: SP=HLx(); cyc+=6; } break;
    case 2: { u16 a=fetch16(); if(cc(y)) PC=a; cyc+=10; } break;
    case 3: switch(y){ case 0: PC=fetch16(); cyc+=10; break; case 1: do_cb(); break; case 2: { u8 n=fetch(); io_out(n,A); cyc+=11; } break; case 3: { u8 n=fetch(); A=io_in(n); cyc+=11; } break;
       case 4: { u16 t=rd16(SP); wr16(SP,HLx()); setHLx(t); cyc+=19; } break; case 5: { u16 t=DEr(); setDE(HLr()); setHL(t); cyc+=4; } break; case 6: IFF1=IFF2=0; cyc+=4; break; default: IFF1=IFF2=1; EIDELAY=1; cyc+=4; } break;
    case 4: { u16 a=fetch16(); if(cc(y)){ push(PC); PC=a; cyc+=17; } else cyc+=10; } break;
    case 5: if(q==0){ u16 v; switch(p){case 0:v=BCr();break;case 1:v=DEr();break;case 2:v=HLx();break;default:v=(A<<8)|F;} push(v); cyc+=11; }
            else { if(p==0){ u16 a=fetch16(); push(PC); PC=a; cyc+=17; } else if(p==2){ do_ed(); } else { cyc+=4; } } break;
    case 6: { u8 v=fetch(); alu(y,v); cyc+=7; } break;
    case 7: push(PC); PC=y*8; cyc+=11; break; } break; }
  if(hist) hist[(mapper_ascii8&&win[3]==51&&pc0>=0xA000&&pc0<0xC000)?(u16)(pc0+0x2000):pc0]+= (cyc-c0);
  if(cntbuf) cntbuf[pc0]++;
  if((int)pc0==logpc && logn<262144){ calllog2[logn]=(BCr()<<16)|(A<<8); calllog3[logn]=SP; calllog[logn++]=(((u32)ram[0xDFFF]&15)<<16)|HLr(); }
  if(hist_sms){ if(pc0<0xE000 && pc0>3){ last_sms=pc0|((pc0>=0x8000&&pc0<0xC000)?((u32)ram[0xDFFF]&15)<<16:0); hist_sms[last_sms]+=0; hist_sms[(1<<20)+last_sms]+=(cyc-c0); } else hist_sms[last_sms]+=(cyc-c0); }
}
/* ---- API ---- */
void reset_stats(void);
void sys_init(const u8 *romdata,int size,const u8 *stage2,int s2len,u64 *histbuf){
  for(int i=0;i<256;i++){ int n=0; for(int b=0;b<8;b++) if(i&(1<<b)) n++; parity_t[i]=!(n&1); }
  rom=(u8*)malloc(size); memcpy(rom,romdata,size); romsz=size; memset(ram,0,65536); win[0]=0;win[1]=1;win[2]=2;win[3]=3; w4000_n=0; memset(vram,0,sizeof vram); memset(vreg,0,sizeof vreg);
  memcpy(ram+0xE000,stage2,s2len); ram[0xFCC1]=0; ram[0xFFE1]=0; PC=0xE000; SP=0xFFE0; IFF1=IFF2=0; IM=1; bk2=1; bk3=2; memset(kbd,0xFF,16); hist=histbuf; cyc=0; next_frame=frame_len; cmd_busy_until=0; int_line=0; vhave=0; vaddr=0; vrbuf=0; EIDELAY=0; HALT=0; memset(vstat,0,sizeof vstat); memset(pal,0,sizeof pal); pal_lat=-1; pal_idx=0; A=F=B=C=D=E=H=L=A2=F2=B2=C2=D2=E2=H2=L2=0; IX=IY=0; I_=R_=0; ppiC=0; ppiA=0xFF; memset(psgreg,0,16); last_sms=0; reset_stats(); }
int run_frames(int n){ for(int f=0;f<n;f++){ u64 target=next_frame;
    /* vblank interrupt at frame start */
    vstat[0]|=0x80; vdp_update_int();
    while(cyc<target) step();
    next_frame+=frame_len; } return 0; }
void set_hist_sms(u64 *p){hist_sms=p;}
void set_key(int row,int val){ kbd[row&15]=val; }
u8* get_vram(void){return vram;} u8* get_ram(void){return ram;} int* get_pal(void){return pal;} u8* get_vreg(void){return vreg;}
u64 get_cycles(void){return cyc;}
void get_stats(u64 *out){ out[0]=cmd_cycles_total; out[1]=vram_wr; out[2]=vram_rd; out[3]=io_cnt; for(int i=0;i<16;i++){ out[4+i]=cmd_count[i]; out[20+i]=cmd_cycles[i]; } out[40]=PC; out[41]=mapper_ascii8?win[2]:bk2; out[42]=mapper_ascii8?win[3]:bk3; out[43]=IFF1; }
void reset_stats(void){ cmd_cycles_total=0; vram_wr=vram_rd=io_cnt=0; memset(cmd_count,0,sizeof cmd_count); memset(cmd_cycles,0,sizeof cmd_cycles); }

void set_watch(int a){watch_addr=a;watch_n=0;}
int get_watch(u16 *pcs,u8 *vals){int n=watch_n<16?watch_n:16;for(int i=0;i<n;i++){int k=(watch_n-n+i)&15;pcs[i]=watch_pcs[k];vals[i]=watch_vals[k];}return n;}

void set_cnt(u32 *p){cntbuf=p;}

void set_logpc(int a){logpc=a;logn=0;}
int get_log(u32 *out,int max){int n=logn<max?logn:max;for(int i=0;i<n;i++)out[i]=calllog[i];return n;}

void sys_set_mapper(int a){mapper_ascii8=a;}
int get_w4000(u16 *pcs){int n=w4000_n<32?w4000_n:32;for(int i=0;i<n;i++)pcs[i]=w4000_pc[i];return w4000_n;}

void sys_set_nmos_bug(int a){nmos_bug=a;}

int get_log2(u32 *a,u32 *b,u16 *s,int max){int n=logn<max?logn:max;for(int i=0;i<n;i++){a[i]=calllog[i];b[i]=calllog2[i];s[i]=calllog3[i];}return n;}

int get_regw(u16 *p,u16 *a,u8 *v){for(int i=0;i<regw_n;i++){p[i]=regw_pc[i];a[i]=regw_a[i];v[i]=regw_v[i];}return regw_n;}

int get_sp(void){return SP;}
int run_until_badsp(int maxframes){ for(int f=0;f<maxframes;f++){ u64 target=next_frame; vstat[0]|=0x80; vdp_update_int(); while(cyc<target){ step(); if(SP<0xC000||SP>=0xE001) return f+1; } next_frame+=frame_len; } return 0; }
void get_pcring(u16 *out){ for(int i=0;i<65536;i++) out[i]=pcring[(pcring_n+i)&65535]; }

