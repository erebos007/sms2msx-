# Backend MSX2 – V9938

Première implémentation expérimentale d'accès direct aux ports VDP, sans appels BIOS.

## API actuelle

`vdp.h` expose :
- écriture de registres VDP ;
- sélection/lecture des registres de statut ;
- sélection d'adresse VRAM 17 bits en lecture/écriture ;
- lecture/écriture d'un octet VRAM ;
- initialisation SCREEN 5 (GRAPHIC 4) ;
- blank/unblank.

## Ports utilisés

- `98h` : data ;
- `99h` : control/status ;
- `9Ah` : palette (défini, pas encore utilisé) ;
- `9Bh` : indirect register (défini, pas encore utilisé).

## Points d'attention

- Les accès sont synchrones et octet par octet ; ce n'est pas encore le chemin rapide pour les transferts massifs.
- La fonction de lecture VRAM effectue le read-ahead initial requis après programmation de l'adresse.
- Le test `tests/vdp/v9938_vram_probe.c` écrit et relit des signatures aux adresses `00000h`, `04000h`, `08000h` et `1FFFFh`, afin de sonder les quatre fenêtres de 16 KiB de la VRAM 128 KiB.
- La compilation et le chargement dans openMSX Sony HB-F1 ont été vérifiés. La comparaison effective des octets relus depuis le VDP doit encore être instrumentée/observée dans l'émulateur ou sur la machine réelle.
- Les valeurs de registres de SCREEN 5 sont une configuration initiale ; elles doivent être comparées au manuel Yamaha et à l'état réel du VDP avant d'en faire une initialisation définitive.

Ne pas considérer ce backend comme figé. Le prochain incrément doit ajouter un banc de test qui exporte le résultat de lecture VRAM vers une zone RAM observable, puis comparer ces résultats par le debugger openMSX.
