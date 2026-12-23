/* Releve l'ecran d'une ROM SMS quelconque : VRAM, CRAM, registres du VDP. Entree de convert.py.
 *
 *   gcc -O2 -I DOSSIER_DU_COEUR_Z80 screen_dump.c -o screen_dump
 *   ./screen_dump JEU.sms SORTIE.dump IMAGES PAS [IMAGE:BOUTONS ...]
 *
 * DOSSIER_DU_COEUR_Z80 contient z80.c et z80.h de https://github.com/superzazu/z80 (non inclus).
 * PAS : un releve toutes les PAS images. IMAGE:BOUTONS : a partir de cette image, boutons tenus, en hexadecimal
 * (01 haut, 02 bas, 04 gauche, 08 droite, 10 bouton 1, 20 bouton 2), par exemple 300:10 310:00.
 * Machine PAL, mappeur Sega. Pas de son, pas de RAM de cartouche, pas d'interruption au milieu d'une ligne.
 */
#include "z80.c"
#include <stdlib.h>
#include <string.h>

static uint8_t rom[1 << 20], ram[8192], vram[16384], cram[32], reg[16], page[3] = {0, 1, 2};
static int nb, latch, code, addr, rdbuf, status, line, lineirq, pad;

static uint8_t rd(void *u, uint16_t a) {
    if (a < 0x400) return rom[a];
    if (a < 0xC000) return rom[(page[a >> 14] % nb) * 16384 + (a & 16383)];
    return ram[a & 8191];
}
static void wr(void *u, uint16_t a, uint8_t v) {
    if (a < 0xC000) return;
    ram[a & 8191] = v;
    if (a >= 0xFFFD) page[a - 0xFFFD] = v;
}
static uint8_t in(z80 *z, uint8_t p) {
    if (p >= 0xC0) return p & 1 ? 0xFF : ~pad & 0xFF;
    if (p >= 0x80) {
        uint8_t v;
        latch = 0;
        if (p & 1) { v = status; status = 0; lineirq = 0; return v; }
        v = rdbuf; rdbuf = vram[addr++ & 16383];
        return v;
    }
    if (p >= 0x40 && !(p & 1)) return line > 242 ? line - 57 : line;
    return p >= 0x40 ? 0 : 0xFF;
}
static void out(z80 *z, uint8_t p, uint8_t v) {
    if (p < 0x80 || p >= 0xC0) return;
    if (!(p & 1)) {
        latch = 0; rdbuf = v;
        if (code == 3) cram[addr & 31] = v; else vram[addr & 16383] = v;
        addr++;
    } else if (!latch) {
        addr = (addr & 0x3F00) | v; latch = 1;
    } else {
        latch = 0; code = v >> 6; addr = (addr & 255) | (v & 63) << 8;
        if (code == 0) rdbuf = vram[addr++ & 16383];
        if (code == 2) reg[v & 15] = addr & 255;
    }
}

int main(int c, char **v) {
    if (c < 5) { fprintf(stderr, "screen_dump JEU.sms SORTIE.dump IMAGES PAS [IMAGE:BOUTONS ...]\n"); return 2; }
    FILE *f = fopen(v[1], "rb"), *o = fopen(v[2], "wb");
    if (!f || !o) { perror("fichier"); return 1; }
    nb = fread(rom, 1, sizeof rom, f) / 16384;
    int images = atoi(v[3]), pas = atoi(v[4]), counter = 0;
    if (nb < 1 || pas < 1) { fprintf(stderr, "ROM ou PAS invalide\n"); return 1; }
    z80 z;
    z80_init(&z);
    z.read_byte = rd; z.write_byte = wr; z.port_in = in; z.port_out = out; z.sp = 0xDFF0;
    for (uint32_t n = 0; n < (uint32_t)images; n++) {
        for (int k = 5; k < c; k++) {
            int i, b;
            if (sscanf(v[k], "%d:%x", &i, &b) == 2 && i == (int)n) pad = b;
        }
        for (line = 0; line < 313; line++) {
            unsigned long fin = z.cyc + 228;
            if (line <= 192) { if (--counter < 0) { counter = reg[10]; lineirq = 1; } } else counter = reg[10];
            if (line == 192) {
                status |= 0x80;
                if (n % pas == 0) {
                    fwrite(&n, 4, 1, o); fwrite(vram, 1, 16384, o); fwrite(cram, 1, 32, o); fwrite(reg, 1, 16, o);
                }
            }
            while (z.cyc < fin) {
                if ((status & 0x80 && reg[1] & 32) || (lineirq && reg[0] & 16)) z80_gen_int(&z, 0xFF); else z.int_pending = 0;
                z80_step(&z);
            }
        }
    }
    return fclose(o) != 0;
}
