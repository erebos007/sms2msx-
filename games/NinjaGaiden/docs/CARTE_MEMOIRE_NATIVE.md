# Carte mémoire de la base native (`build-native.sh`)

Relevé sous openMSX (C-BIOS MSX2+ EU) : octets écrits en `$E000`-`$FFFF` depuis la mise sous tension, 4 entrées (1-1, 0-3, 3-3, 7-2), 1 800 ticks chacune. « Jamais écrit » vaut pour ces parcours seulement.

## RAM

| Zone | Contenu |
|---|---|
| `$C000`-`$DFFF` | RAM du jeu SMS |
| `$E000`-`$ED02` | étage 2 du shim et ses variables |
| `$ED03`-`$EDFF` | jamais écrit (253 octets) |
| `$EE00`-`$EE2A` | utilisé |
| `$EE2B`-`$EEFF` | jamais écrit (213 octets) |
| `$EF00` | utilisé |
| `$EF01`-`$EFFF` | jamais écrit (255 octets) |
| `$F000`-`$FFFF` | variables et tampons du shim (`vars.inc`, `NAMES` en `$F100`), BIOS |

**Réservé au code et aux variables natifs : `$ED10`-`$EDFF`, `$EE40`-`$EEFF`, `$EF10`-`$EFFF`** (672 octets). Le reste du code natif va en ROM.

## ROM (ASCII8, 512 Ko)

| Banques de 8 Ko | Contenu |
|---|---|
| 0 | amorçage, étage 2, menu |
| 1-31 | jeu SMS patché |
| 32-50 | données préconverties du shim |
| 51 | moteur du shim, libre à partir de l'offset `$0933` environ |
| 52-63 | **libres (96 Ko)** |

## Risque pour les étapes 4 et 5

L'avis prévoit une table de 8 Ko par acte et environ 46 Ko de tuiles préconverties : 96 Ko ne suffisent pas pour tous les actes. À trancher dans le plan détaillé de l'étape 4 ou 5 (tables partagées, banques 32-50 récupérées au retrait du shim, ou ROM de 1 Mo).
