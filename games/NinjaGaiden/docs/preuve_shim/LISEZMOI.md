# Preuve d'indépendance logique / VDP

Cœur Z80 : `https://github.com/superzazu/z80`, cloné dans `../z80core`. Aucune ROM fournie.

    gcc -O2 -w -DIDL0=0xBD -DIDL1=0xBF preuve_independance.c -o preuve
    ./preuve ROM.sms STAGE ACTE 4400 2 a 0      # reference, trace dans a.trace
    ./preuve ROM.sms STAGE ACTE 4400 2 b 79     # sans couche video, CPU x2
    python3 comparer_traces.py a.trace b.trace essai

Options (somme) : 1 sans `$0B3D`, 2 sans motifs, 4 sans `SAT_Upload`, 8 CPU x2, 16 registre R libre, 64 sans compositeur en `$1A53`.
Les traces contiennent la RAM du jeu : ne pas les publier.
