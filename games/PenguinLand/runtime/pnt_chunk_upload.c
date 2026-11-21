#ifdef PL_MUTABLE_BANKED
#pragma bank 4
#endif
#include "pnt_chunk_upload.h"

void pl_pnt_chunk_reset(pl_pnt_chunk_upload *p)
{
    if (!p) return;
    p->base=0; p->size=0; p->sent=0; p->in_flight=0; p->active=0;
}

uint8_t pl_pnt_chunk_begin(pl_pnt_chunk_upload *p, uint16_t addr,
                            const uint8_t *bytes, uint8_t size)
{
    uint8_t i;
    if (!p || !bytes || p->active || size==0 ||
        size>PL_PNT_MAX_TRANSFER_BYTES ||
        (size!=1 && (size & (PL_PNT_CHUNK_BYTES-1U)))) return 0;
    p->base=addr; p->size=size; p->sent=0; p->in_flight=0;
    for(i=0;i<size;++i) p->bytes[i]=bytes[i];
    p->active=1;
    return 1;
}

uint8_t pl_pnt_chunk_peek(pl_pnt_chunk_upload *p, uint16_t *addr,
                           const uint8_t **bytes, uint8_t *size)
{
    uint8_t remain;
    if (!p || !p->active || !addr || !bytes || !size) return 0;
    remain=(uint8_t)(p->size-p->sent);
    if (!remain) return 0;
    p->in_flight=1;
    *addr=(uint16_t)(p->base+p->sent);
    *bytes=p->bytes+p->sent;
    *size=(remain>PL_PNT_CHUNK_BYTES)?PL_PNT_CHUNK_BYTES:remain;
    return 1;
}

uint8_t pl_pnt_chunk_ack(pl_pnt_chunk_upload *p)
{
    if (!p || !p->active || !p->in_flight) return 0;
    p->in_flight=0;
    {
        uint8_t left=(uint8_t)(p->size-p->sent);
        p->sent=(uint8_t)(p->sent+(left>PL_PNT_CHUNK_BYTES ? PL_PNT_CHUNK_BYTES : left));
    }
    if (p->sent==p->size) {
        p->active=0;
        return 1;
    }
    return 0;
}

void pl_pnt_chunk_abort(pl_pnt_chunk_upload *p)
{
    pl_pnt_chunk_reset(p);
}
