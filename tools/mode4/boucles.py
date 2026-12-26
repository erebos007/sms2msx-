"""Remplace des routines entieres du code SMS par des versions plus rapides, sans deplacer ce qui suit.

Le fichier de remplacement est fait de morceaux, chacun precede d'une ligne « ;; de DEBUT a FIN » : tout ce qui va de
l'etiquette DEBUT a l'etiquette FIN, exclue, est remplace, puis comble jusqu'a l'adresse d'origine de FIN. Un morceau trop
long arrete l'assemblage. Exemple : games/PenguinLand/moteur/msx/boucles.inc. Quoi remplacer : tools/mode4/profil.sh."""
import re


def adresses(carte):
    """Etiquettes d'une table de z88dk-z80asm -> adresses."""
    q = (l.split() for l in open(carte))
    return {m[0]: int(m[2].lstrip('$'), 16) for m in q if len(m) > 2 and m[1] == '='}


def boucles(source, morceaux, orig):
    """source, morceaux : textes ; orig : adresses de la ROM d'origine, voir adresses()."""
    vus = 0
    for de, a, texte in re.findall(r'(?ms)^;; de (\w+) a (\w+)\n(.*?)(?=^;; de |\Z)', morceaux.replace('\r', '')):
        i, j = source.index(f'\n{de}:') + 1, source.index(f'\n{a}:') + 1
        assert i < j, f'{de} vient apres {a}'
        source = source[:i] + texte + f'    defs ${orig[a]:04X}-$\n' + source[j:]
        vus += 1
    assert vus, 'aucun morceau'
    return source
