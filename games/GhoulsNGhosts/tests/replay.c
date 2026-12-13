#include "libretro.h"
#include <stdio.h>
static int f,active;
void logger(enum retro_log_level l,const char*s,...){}
bool env(unsigned n,void*d){if(n==27){((struct retro_log_callback*)d)->log=logger;return true;}if(n==9){*(char**)d=".";return true;}return n==10;}
void video(const void*p,unsigned x,unsigned y,size_t z){ }
void poll(void){}
size_t audio(const int16_t*d,size_t n){return n;}
#ifdef SMS_WALK
#ifndef WALK_FROM
#define WALK_FROM 0
#endif
int16_t inputcb(unsigned p,unsigned d,unsigned i,unsigned k){
    return !p && (k==7 || (k==0 && f>=WALK_FROM && f<WALK_FROM+70));
}
#else
int16_t inputcb(unsigned p,unsigned d,unsigned i,unsigned k){return active && !p && (((f<300||active==1)&&k==7) || (k==0 && f%20<8)||(k==8 && f%59<12));}
#endif
int main(int argc,char**argv){active=argc==4?1:argc-1;static char buf[262144];fread(buf,1,sizeof buf,stdin);struct retro_game_info g={"game.sms",buf,sizeof buf,0};retro_set_environment(env);retro_set_video_refresh(video);retro_set_audio_sample_batch(audio);retro_set_input_poll(poll);retro_set_input_state(inputcb);retro_init();if(!retro_load_game(&g))return 2;for(f=0;f<(argc==4?1200:6000);f++){fprintf(stderr,"F %d\n",f);retro_run();}}
