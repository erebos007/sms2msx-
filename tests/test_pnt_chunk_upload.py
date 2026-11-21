"""Host invariants for chunked VBlank upload without premature commit."""
from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest
ROOT=Path(__file__).resolve().parents[1]
SRC=ROOT/'games/PenguinLand/runtime'
C=r'''
#include <stdint.h>
#include <string.h>
#include "pnt_chunk_upload.h"
int main(void) {
    pl_pnt_chunk_upload p;
    uint8_t src[32], image[64], i, n;
    uint16_t address;
    const uint8_t *buf;
    uint8_t length,done;
    memset(image,0xff,sizeof(image));
    pl_pnt_chunk_reset(&p);
    for(i=0;i<32;++i)src[i]=(uint8_t)(i^0xa5);
    if(!pl_pnt_chunk_begin(&p,0x8040,src,32))return 1;
    if(pl_pnt_chunk_begin(&p,0x8000,src,32))return 2;
    for(n=0;n<4;++n){
        if(!pl_pnt_chunk_peek(&p,&address,&buf,&length))return 3;
        if(address!=(uint16_t)(0x8040+n*8) || length!=8)return 4;
        if(!pl_pnt_chunk_peek(&p,&address,&buf,&length))return 5;
        memcpy(image+n*8,buf,length);
        done=pl_pnt_chunk_ack(&p);
        if(done!=(n==3))return 6;
        if(n<3 && !p.active)return 7;
    }
    if(memcmp(image,src,32))return 8;
    if(p.active || pl_pnt_chunk_ack(&p))return 9;
    if(!pl_pnt_chunk_begin(&p,0x9000,src,1))return 10;
    if(!pl_pnt_chunk_peek(&p,&address,&buf,&length)||length!=1)return 11;
    if(!pl_pnt_chunk_ack(&p))return 12;
    if(pl_pnt_chunk_begin(&p,0x9000,src,7))return 13;
    if(!pl_pnt_chunk_begin(&p,0x9000,src,16))return 14;
    if(!pl_pnt_chunk_peek(&p,&address,&buf,&length))return 15;
    pl_pnt_chunk_abort(&p);
    if(p.active||pl_pnt_chunk_ack(&p))return 16;
    /* Emulate 32-row dirty-recovery: exactly 128 chunk ACKs and 32
     * row-level commits; recovery flag must not clear after 1..31 rows. */
    {int commits=0,chunks=0;uint8_t row;
    for(row=0;row<32;++row){
      if(!pl_pnt_chunk_begin(&p,(uint16_t)(0x8000+row*32),src,32))return 17;
      for(n=0;n<4;++n){
        if(!pl_pnt_chunk_peek(&p,&address,&buf,&length))return 18;
        if(pl_pnt_chunk_ack(&p)){++commits;if(n!=3)return 19;}
        ++chunks;
      }
      if(commits!=row+1)return 20;
    }
    if(chunks!=128||commits!=32)return 21;}
    /* 16-byte recovery path: exactly two chunks per 32-byte row. */
    if(!pl_pnt_chunk_begin_limited(&p,0x8200,src,32,16))return 22;
    if(pl_pnt_chunk_peek(&p,&address,&buf,&length)==0 || length!=16 || address!=0x8200)return 23;
    if(pl_pnt_chunk_ack(&p))return 24;
    if(!pl_pnt_chunk_peek(&p,&address,&buf,&length) || length!=16 || address!=0x8210)return 25;
    if(!pl_pnt_chunk_ack(&p))return 26;
    if(pl_pnt_chunk_begin_limited(&p,0x8200,src,32,12))return 27;
    /* Whole-row upload is one atomic scheduling unit (single VBlank). */
    if(!pl_pnt_chunk_begin_limited(&p,0x8300,src,32,32))return 28;
    if(!pl_pnt_chunk_peek(&p,&address,&buf,&length) ||
       length!=32 || address!=0x8300)return 29;
    if(memcmp(buf,src,32))return 30;
    if(!pl_pnt_chunk_ack(&p) || p.active)return 31;
    return 0;
}
'''
class PntChunkUpload(unittest.TestCase):
    def test_staged_vblank_chunks(self):
        cc=shutil.which('gcc')
        if not cc:self.skipTest('gcc unavailable')
        with tempfile.TemporaryDirectory() as tmp:
            source=Path(tmp)/'probe.c';binary=Path(tmp)/'probe'
            source.write_text(C)
            subprocess.run([cc,'-std=c99','-Wall','-Wextra','-Werror',
                '-fsanitize=undefined','-I',str(SRC),str(source),
                str(SRC/'pnt_chunk_upload.c'),'-o',str(binary)],check=True)
            subprocess.run([str(binary)],check=True)
if __name__=='__main__':unittest.main()
