/* Pilote de son d'un jeu SMS, appele tout seul : ce qu'il ecrit dans le SN76489 et dans la puce FM. Lance par banc_son.sh.
 *
 *   gcc -O2 -w -I DOSSIER_DU_COEUR_Z80 ref_son.c -o ref_son      (z80.c et z80.h de https://github.com/superzazu/z80)
 *   ./ref_son JEU.sms PROGRAMME SORTIE FM                        (FM : 1 = console avec unite FM)
 *
 * PROGRAMME : lignes « tour son », la derniere avec le son 0. Reglages du jeu : variables SON_* de banc_son.sh.
 * SORTIE : par tour, hauteur et volume des voix 1 a 3, bruit, son volume, puis les cycles du pilote.
 * SORTIE.fm : « tour registre valeur » pour chaque ecriture dans le YM2413. */
#include "z80.c"
#include <stdlib.h>
#include <string.h>
static uint8_t rom[1 << 20], ram[8192], sram[32768], vram[16384], cram[32], reg[16], page[4] = {0, 0, 1, 2};
static int nb, latch, code, addr, rdbuf, status, pad, tours, tirages;
static uint8_t rd(void *u, uint16_t a) {
    if (a < 0x400) return rom[a];
    if (a >= 0x8000 && a < 0xC000 && page[0] & 8) return sram[a & 0x7FFF];
    if (a < 0xC000) return rom[(page[1 + (a >> 14)] % nb) * 16384 + (a & 16383)];
    return ram[a & 8191];
}
static void wr(void *u, uint16_t a, uint8_t v) {
    if (a >= 0x8000 && a < 0xC000 && page[0] & 8) sram[a & 0x7FFF] = v;
    if (a < 0xC000) return;
    ram[a & 8191] = v;
    if (a >= 0xFFFC) page[a & 3] = v;
}
static int io, fm, fmreg, snr, sn[8] = {0, 15, 0, 15, 0, 15, 0, 15}; static FILE *fmo; static int tick;
static uint8_t io2;
static uint8_t in(z80 *z, uint8_t p) {
    if (p == 0xF2) return fm ? io2 : 0xFF;
    if (p >= 0xC0) return p & 1 ? 0x3F | (io & 0x20 ? 0x40 : 0) | (io & 0x80) : ~pad & 0xFF;    /* console export */
    if (p >= 0x80) {
        uint8_t v;
        latch = 0;
        if (p & 1) { v = status; status = 0; return v; }
        v = rdbuf; rdbuf = vram[addr++ & 16383];
        return v;
    }
    return 0xFF;
}
static void out(z80 *z, uint8_t p, uint8_t v) {
    if (p == 0x3F) io = v;
    if (p == 0xF2) io2 = v & 3;
    if (p == 0xF0) fmreg = v;
    if (p == 0xF1 && fmo) fprintf(fmo, "%d %d %d\n", tick, fmreg, v);
    if (p == 0x7E || p == 0x7F) {
        if (v & 128) { snr = v >> 4 & 7; if (snr & 1 || snr == 6) sn[snr] = v & 15; else sn[snr] = sn[snr] & 0x3F0 | v & 15; }
        else if (snr & 1 || snr == 6) sn[snr] = v & 15; else sn[snr] = sn[snr] & 15 | (v & 63) << 4;
        return;
    }
    if (p < 0x80 || p >= 0xC0) return;
    if (!(p & 1)) {
        latch = 0; rdbuf = v;
        if (code == 3) cram[addr & 31] = v; else vram[addr & 16383] = v;
        addr++;
    } else if (!latch) { addr = (addr & 0x3F00) | v; latch = 1; }
    else {
        latch = 0; code = v >> 6; addr = (addr & 255) | (v & 63) << 8;
        if (code == 0) rdbuf = vram[addr++ & 16383];
        if (code == 2) reg[v & 15] = addr & 255;
    }
}

static int nombre(char **s) { return strtol(*s, s, 0); }
static void pose(char *s) { while (*s) { int a = nombre(&s); s++; ram[a & 8191] = nombre(&s); while (*s == ' ') s++; } }
int main(int c, char **v) {
    if (c < 5) { fprintf(stderr, "ref_son JEU.sms PROGRAMME SORTIE FM\n"); return 2; }
    FILE *f = fopen(v[1], "rb"); if (!f) { perror(v[1]); return 1; }
    nb = fread(rom, 1, sizeof rom, f) / 16384; fclose(f); fm = atoi(v[4]);
    char *e = getenv("SON_PRET"), *u = getenv("SON_EFFACE"), *k = getenv("SON_POSE");
    int p1 = nombre(&e), p2 = *e ? nombre(&e) : p1, d1 = nombre(&u), d2 = nombre(&u);
    int maj = strtol(getenv("SON_MAJ"), 0, 0), dem = strtol(getenv("SON_DEMANDE"), 0, 0), bq = strtol(getenv("SON_BANQUE"), 0, 0);
    z80 z; z80_init(&z); z.read_byte = rd; z.write_byte = wr; z.port_in = in; z.port_out = out; z.sp = 0xDFF0;
    unsigned long fin = 0; int pret = 0;
    for (int im = 0; !pret && im < 3000; im++) for (int l = 0; l < 313 && !pret; l++) {
        if (l == 192) status |= 0x80;
        for (fin += 228; z.cyc < fin && !pret; z80_step(&z)) {
            if (status & 0x80 && reg[1] & 32) z80_gen_int(&z, 0xFF); else z.int_pending = 0;
            if (z.pc == p1 || z.pc == p2) { pret = 1; break; }
        }
    }
    if (!pret) { fprintf(stderr, "SON_PRET jamais atteint\n"); return 1; }
    memset(ram + (d1 & 8191), 0, d2 - d1); page[2] = bq; z.iff1 = z.iff2 = 0; z.int_pending = 0;
    char n[400]; sprintf(n, "%s.fm", v[3]); fmo = fopen(n, "w");
    FILE *p = fopen(v[2], "r"), *o = fopen(v[3], "w"); int t, s, fini = fscanf(p, "%d %d", &t, &s) != 2;
    for (tick = 0; !fini; tick++) {
        if (tick == t) { if (!s) break; if (k) pose(k); ram[dem & 8191] = s; fini = fscanf(p, "%d %d", &t, &s) != 2; }
        z.sp = 0xC0F0; ram[0xF0] = 0xF0; ram[0xF1] = 0xFF; z.pc = maj; unsigned long d = z.cyc;
        while (z.pc != 0xFFF0) z80_step(&z);
        for (int i = 0; i < 8; i++) fprintf(o, "%d ", sn[i]);
        fprintf(o, "%lu\n", z.cyc - d);
    }
    fclose(o); fclose(fmo); return 0;
}
