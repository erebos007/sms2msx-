/* Compare le pilote de musique d'origine et sa version MSX (msx/son.asm), image par image : meme RAM ($C100-$C2FF) et
   meme etat de la puce sonore. Verifie aussi que l'envoi
   limite aux changements (sn_tour) laisse l'AY comme un envoi complet. Aucun fichier du jeu n'est fourni.
   gcc -O2 -I DOSSIER_DE_z80.c compare_son.c -o compare_son
   ./compare_son jeu.sms banque07.bin foret_LIAISON.bin foret_MOTEUR.bin ADRESSE_sn_tour [graine] */
#include "z80.c"
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
typedef struct { z80 z; uint8_t m[65536]; int neuf, sel, reg, ton[3], vol[4], br; unsigned long t, max; uint8_t ay[16]; } M;
static M A, B, C;
static int envoi;
static uint8_t rd(void *u, uint16_t a) { return ((M *)u)->m[a]; }
static void wr(void *u, uint16_t a, uint8_t v) {
    if (a < 0xC000) { printf("ecriture en ROM %04X\n", a); exit(1); }
    ((M *)u)->m[a] = v;
}
static uint8_t in(z80 *z, uint8_t p) { (void)z; (void)p; return 255; }
static void puce(M *q, int v) {
    if (v & 128) q->reg = v >> 4 & 7;
    int r = q->reg, c = r >> 1;
    if (r & 1) q->vol[c] = v & 15;
    else if (r == 6) q->br = v & 7;
    else q->ton[c] = v & 128 ? (q->ton[c] & 0x3F0) | (v & 15) : (q->ton[c] & 15) | (v & 63) << 4;
}
static void out(z80 *z, uint8_t p, uint8_t v) {
    M *q = z->userdata;
    if (q->neuf && (p == 0xA0 || p == 0xA1)) { if (p == 0xA0) q->sel = v & 15; else q->ay[q->sel] = v; return; }
    if (q->neuf || p != 0x7F) { printf("port %02X = %02X, pc %04X\n", p, v, z->pc); exit(1); }
    puce(q, v);
}
static void init(M *q, const char *banque, long pos, int neuf) {
    memset(q, 0, sizeof *q); z80_init(&q->z); q->neuf = neuf;
    q->z.userdata = q; q->z.read_byte = rd; q->z.write_byte = wr; q->z.port_in = in; q->z.port_out = out;
    FILE *f = fopen(banque, "rb"); fseek(f, pos, 0); if (fread(q->m + 0x8000, 1, 16384, f) != 16384) exit(2); fclose(f);
    for (int i = 0; i < 4; i++) q->vol[i] = 15;
}
static void appel(M *q, int pc) { q->m[0xDFEE] = 0xFE; q->m[0xDFEF] = 0xBF; q->z.sp = 0xDFEE; q->z.pc = pc; }
static void tour_ay(M *q) {
    appel(q, envoi);
    while (!(q->z.pc == 0xBFFE && q->z.sp == 0xDFF0)) z80_step(&q->z);
}
static void tour(M *q) {
    unsigned long c0 = q->z.cyc, n = 0;
    appel(q, 0x8000);
    while (!(q->z.pc == 0xBFFE && q->z.sp == 0xDFF0)) {
        z80_step(&q->z);
        if (++n > 400000) { printf("boucle sans fin, pc %04X\n", q->z.pc); exit(1); }
    }
    q->t += q->z.cyc - c0 + n;                      /* + 1 cycle d'attente par instruction, au moins, sur MSX */
    if (q->z.cyc - c0 + n > q->max) q->max = q->z.cyc - c0 + n;
}
static long images;
static int compare(const char *ou, int id) {
    int bad = 0;
    images++;
    tour(&A); tour(&B);
    uint8_t *o = B.m + 0xEFE0;
    for (int c = 0; c < 3; c++) B.ton[c] = (o[2 * c] & 15) | (o[8 + 2 * c] & 63) << 4;
    for (int c = 0; c < 4; c++) B.vol[c] = o[2 * c + 1] & 15;
    B.br = o[6] & 7;
    for (int a = 0xC100; a < 0xC300; a++) if (A.m[a] != B.m[a]) { if (bad++ < 6) printf("  %04X : %02X, ici %02X\n", a, A.m[a], B.m[a]); }
    if (getenv("TEMPS")) return 0;                  /* autre version, pour ses temps seulement */
    if (memcmp(A.ton, B.ton, sizeof A.ton) || memcmp(A.vol, B.vol, sizeof A.vol) || A.br != B.br) {
        bad++; printf("  puce : %d %d %d v %d %d %d %d b %d, ici %d %d %d v %d %d %d %d b %d\n", A.ton[0], A.ton[1], A.ton[2],
                      A.vol[0], A.vol[1], A.vol[2], A.vol[3], A.br, B.ton[0], B.ton[1], B.ton[2], B.vol[0], B.vol[1], B.vol[2], B.vol[3], B.br);
    }
    if (!getenv("TEMPS")) {
        memcpy(C.m + 0xC000, B.m + 0xC000, 0x4000); memset(C.m + 0xEFF0, 1, 8);
        tour_ay(&B); tour_ay(&C);
        for (int i = 0; i < 14; i++) if (B.ay[i] != C.ay[i]) { bad++; printf("  AY %d : complet %02X, ici %02X\n", i, C.ay[i], B.ay[i]); }
    }
    if (bad) { printf("DIFFERENT : %s %02X, image %ld\n", ou, id, images); exit(1); }
    return 0;
}
static void met(int a, int v) { A.m[a] = B.m[a] = v; }
int main(int n, char **v) {
    if (n < 6) return 2;
    envoi = strtol(v[5], 0, 16); srand(n > 6 ? atoi(v[6]) : 1);
    init(&A, v[1], 7 * 16384L, 0); init(&B, v[2], 0, 1); init(&C, v[2], 0, 1);
    B.m[0] = 0xC3; B.m[1] = 0; B.m[2] = 0xE2;       /* RST $00 */
    FILE *f = fopen(v[3], "rb"); if (!fread(B.m + 0xE000, 1, 0x800, f)) return 2; fclose(f);
    f = fopen(v[4], "rb"); if (!fread(B.m + 0x4000, 1, 0x4000, f)) return 2; fclose(f);   /* sn_tour, en page 1 */
    memcpy(C.m + 0x4000, B.m + 0x4000, 0x4000);
    for (int i = 0; i < 4; i++) { B.m[0xEFE0 + 2 * i] = 0x80 + 32 * i; B.m[0xEFE1 + 2 * i] = 0x9F + 32 * i; }
    memset(B.m + 0xEFF0, 1, 8);                     /* sn_init */
    for (int i = 0; i < 4; i++) compare("depart", 0);
    for (int id = 0x81; id < 0x92; id++) {          /* chaque musique, seule */
        met(0xC104, id);
        for (int i = 0; i < 9000; i++) compare("musique", id);
    }
    printf("musiques : %ld images identiques, %.0f -> %.0f cycles par image, pire %lu -> %lu\n", images, (double)A.t / images, (double)B.t / images, A.max, B.max);
    for (int id = 0x92; id < 0xC4; id++) if (id != 0xBE && id != 0xBF) {   /* chaque bruitage, sur une musique */
        met(0xC104, 0x81 + id % 17);
        for (int i = 0; i < 150; i++) compare("avant bruitage", id);
        met(0xC105, id);
        for (int i = 0; i < 500; i++) compare("bruitage", id);
    }
    printf("bruitages : %ld images en tout\n", images);
    for (int k = 0; k < 12000; k++) {               /* au hasard, pauses comprises */
        int r = rand() % 20;
        if (r < 2) met(0xC104 + rand() % 3, 0x81 + rand() % 17);
        else if (r < 16) met(0xC104 + rand() % 3, 0x92 + rand() % 44);
        else if (r == 16) met(0xC108, rand() % 2 ? 1 : 0x80);
        else if (r == 17) met(0xC104, 0xC0 + rand() % 4);
        for (int i = 1 + rand() % 90; i--;) compare("hasard", r);
        met(0xC108, 0);
    }
    printf("tout : %ld images identiques, %.0f -> %.0f cycles par image, pire %lu -> %lu\n", images, (double)A.t / images, (double)B.t / images, A.max, B.max);
    return 0;
}
