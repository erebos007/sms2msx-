/* Penguin Land sur un emulateur SMS minimal : trace de la RAM a chaque pas du jeu, et de quoi convertir les dessins.
 *
 *   gcc -O2 -w -I DOSSIER_DU_COEUR_Z80 ref_sms.c -o ref_sms
 *   ./ref_sms JEU.sms TOUCHES SORTIE PAS [MANCHE]
 *
 * DOSSIER_DU_COEUR_Z80 : z80.c et z80.h de https://github.com/superzazu/z80 (non inclus).
 * TOUCHES : un octet par pas de jeu, manette 1 (bit a 1 = appuye : haut, bas, gauche, droite, bouton 1, bouton 2) ; bit 7 = Pause.
 * MANCHE : manche demandee au menu (ecrite dans le choix du titre).
 * Un pas = un passage en MainLoop ($00CF) ou WaitFrame ($48F1). Hasard fige : R = f(numero du tirage), comme par le banc MSX.
 * SORTIE.ram : 8 Ko par pas ; SORTIE.nom : 1 792 octets de table des noms, 32 de palette, registres 0 a 15, par pas ;
 * SORTIE.vram : 16 Ko, tous les PAS_VRAM pas (variable d'environnement, 0 = jamais) ;
 * SORTIE.obj : objets poses par le jeu pendant une manche : pas (u32), objet, dessin (u16), y, x, image du pingouin, de
 * l'oeuf (0 a 255), puis les tuiles du dessin : nombre, et 32 octets chacune ; seulement la premiere fois qu'on les voit.
 * SORTIE.cas : cases vues pendant une manche : nom (u16) et 32 octets de tuile, une fois chacune.
 * POKE (variable d'environnement) : « pas:adresse:valeur » en hexadecimal sauf le pas, separes par des espaces : ecrit en RAM au
 * debut de ce pas, comme banc.tcl. Pour aller voir la fin du jeu sans le jouer.
 * SORTIE.img : numero de l'image de la console, a 50 par seconde, a chaque pas (u32).
 * Les fichiers contiennent des donnees du jeu : ne pas les publier. */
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
static int io;
static uint8_t in(z80 *z, uint8_t p) {
    if (p == 0xF2) return 0xFF;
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
static uint8_t vus_nom[4096][32], a_nom[4096];
static struct { int cle; uint8_t t[2048]; } *vus; static int nvus;
int main(int c, char **v) {
    if (c < 5) { fprintf(stderr, "ref_sms JEU.sms TOUCHES SORTIE PAS [MANCHE]\n"); return 2; }
    char n[400]; FILE *f = fopen(v[1], "rb"), *o[6]; const char *e[] = {"ram", "nom", "vram", "obj", "cas", "img"};
    if (!f) { perror(v[1]); return 1; }
    nb = fread(rom, 1, sizeof rom, f) / 16384; fclose(f);
    static uint8_t touches[1 << 20]; f = fopen(v[2], "rb"); if (!f) { perror(v[2]); return 1; }
    int nt = fread(touches, 1, sizeof touches, f); fclose(f);
    for (int i = 0; i < 6; i++) { sprintf(n, "%s.%s", v[3], e[i]); o[i] = fopen(n, "wb"); }
    int voulu = atoi(v[4]), manche = c > 5 ? atoi(v[5]) : 0, pv = getenv("PAS_VRAM") ? atoi(getenv("PAS_VRAM")) : 0;
    int sansram = getenv("SANS_TRACE") != 0, vide = 0;
    vus = calloc(20000, sizeof *vus);
    z80 z; z80_init(&z); z.read_byte = rd; z.write_byte = wr; z.port_in = in; z.port_out = out; z.sp = 0xDFF0;
    unsigned long image = 0, fin = 0;
    for (; tours < voulu && vide < 3000; image++) {
        vide++;
        for (int l = 0; l < 313; l++) {
            if (l == 192) status |= 0x80;
            fin += 228;
            while (z.cyc < fin) {
                if (status & 0x80 && reg[1] & 32) z80_gen_int(&z, 0xFF); else z.int_pending = 0;
                {
                    if (rom[z.pc & 0x7FFF] == 0xED && rom[(z.pc + 1) & 0x7FFF] == 0x5F && z.pc < 0x8000) {
                        if (rom[z.pc] == 0xED && rom[z.pc + 1] == 0x5F) { z.r = (tirages * 37 + 11) & 127; tirages++; }
                    }
                    if (z.pc == 0x00CF || z.pc == 0x48F1) {
                        if (manche && ram[0x110] == 0x40) ram[0x10B] = manche;
                        if (!sansram) {
                            fwrite(ram, 1, 8192, o[0]); fwrite(&image, 4, 1, o[5]);
                            fwrite(vram + 0x3800, 1, 0x700, o[1]); fwrite(cram, 1, 32, o[1]); fwrite(reg, 1, 16, o[1]);
                        }
                        if (pv && tours % pv == 0) fwrite(vram, 1, 16384, o[2]);
                        if (reg[1] & 64 && ram[0x110] & 0xA1 && !ram[0x111])
                            for (int i = 0; i < 896; i++) {
                                int q = (vram[0x3800 + 2 * i] | vram[0x3801 + 2 * i] << 8) & 0xFFF;
                                if (!a_nom[q] || memcmp(vus_nom[q], vram + 32 * (q & 511), 32)) {
                                    if (a_nom[q]++ > 40) continue;
                                    memcpy(vus_nom[q], vram + 32 * (q & 511), 32);
                                    fwrite(&q, 2, 1, o[4]); fwrite(vus_nom[q], 1, 32, o[4]);
                                }
                            }
                        pad = tours < nt ? touches[tours] & 63 : 0;
                        if (tours < nt && touches[tours] & 128) ram[0x144] = 1;     /* bouton Pause : ce que fait la NMI */
                        for (char *q = getenv("POKE"); q && *q; q += strcspn(q, " "), q += strspn(q, " ")) {
                            int t, a, x;
                            if (sscanf(q, "%d:%x:%x", &t, &a, &x) == 3 && t == tours) ram[a & 8191] = x;
                        }
                        tours++; vide = 0;
                    }
                    if (z.pc == 0x0694 && ram[0x110] & 0xA1) {                     /* Object_AddSprites */
                        int iy = z.iy & 8191, t = rd(0, z.iy + 3) | rd(0, z.iy + 4) << 8;
                        t += 2 * ram[iy + 11]; int d = rd(0, t) | rd(0, t + 1) << 8, k = rd(0, d);
                        uint8_t b[2048]; memset(b, 0, sizeof b);
                        for (int i = 0; i < k && i < 63; i++) memcpy(b + 32 * i, vram + 32 * rd(0, d + 3 + 3 * i), 32);
                        int cle = d << 16 | ((iy - 0x400) >> 6) << 8, i;
                        for (i = 0; i < nvus; i++) if (vus[i].cle == cle && !memcmp(vus[i].t, b, 2048)) break;
                        if (i == nvus && nvus < 20000) {
                            vus[nvus].cle = cle; memcpy(vus[nvus++].t, b, 2048);
                            uint8_t h[11] = {tours, tours >> 8, tours >> 16, 0, (iy - 0x400) >> 6, d, d >> 8, ram[iy + 6], ram[iy + 8], ram[0x42C], ram[0x46C]};
                            fwrite(h, 1, 11, o[3]); h[0] = k; h[1] = ram[0x110]; fwrite(h, 1, 2, o[3]); fwrite(b, 32, k, o[3]);
                        }
                    }
                }
                z80_step(&z);
            }
        }
    }
    for (int i = 0; i < 6; i++) fclose(o[i]);
    fprintf(stderr, "%d pas, %lu images, %d tirages, etat %02X manche %d\n", tours, image, tirages, ram[0x110], ram[0x10B]);
    return tours < voulu;
}
