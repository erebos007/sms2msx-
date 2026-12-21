#!/usr/bin/env python3
"""v17 : cellules redessinees dans une table de bits par page (au lieu d'entrees dans les listes de restauration).
Usage : patch_engine_v17.py <dossier_msx_v5> <dossier_sortie>
Ecrit engine.asm et stage2.asm modifies dans <dossier_sortie>. Chaque remplacement garde la taille d'origine (nop / defs) : les adresses du moteur ne changent pas
(verifie par apply_v17.py en comparant les cartes d'etiquettes). Le code ajoute est en banque 51 ($AE00, msx/v17/engine_ext.asm).
Disposition RAM : tables de bits $EC00 et $EC80 (112 octets chacune), listes de sprites $FB78 et $EDD1 (en-tete de 5 octets, 21 entrees de 2 octets)."""
import sys
from pathlib import Path


def rep(text, old, new, what, count=1):
    n = text.count(old)
    if n != count:
        sys.exit('%s : %d occurrence(s) au lieu de %d' % (what, n, count))
    return text.replace(old, new)


def lines(*ls):
    return '\n'.join(ls) + '\n'


IX_OLD = lines('    ld a,(EPAGE)', '    rrca', '    ld l,a', '    ld h,$EC', '    push hl', '    pop ix')
IX_NEW = '    call $AE00\n' + '    nop\n' * 7

CELL_OLD = lines('    or $01', '    ld c,a', '    ld hl,$EC00', '    call L_A511', '    ld hl,$EC80', 'L_A511:', '    inc hl', '    ld a,(hl)',
                 '    cp $38', '    jr nc,L_A527', '    ld b,a', '    inc a', '    ld (hl),a', '    ld a,b', '    add a,a', '    add a,$0F',
                 '    add a,l', '    ld l,a', '    jr nc,L_A523', '    inc h', 'L_A523:', '    ld (hl),c', '    inc hl', '    ld (hl),d',
                 '    ret', 'L_A527:', '    dec hl', '    ld (hl),$01', '    ret', 'L_A52B:')
CELL_NEW = lines('    or $01', '    ld c,a', '    jp $AE0C', '    defs 32', 'L_A52B:')

S6_OLD = lines('    jr nz,L_A413', '    call L_A58A', '    ld a,$03', '    ld (ESTATE),a', '    jp L_A085', 'L_A413:')
S6_NEW = lines('    jr nz,L_A413', '    jp $AE06', '    defs 8', 'L_A413:')


def main(src, out):
    src, out = Path(src), Path(out)
    out.mkdir(parents=True, exist_ok=True)
    e = (src / 'engine.asm').read_text()
    e = rep(e, IX_OLD, IX_NEW, 'adresse de la liste de la page', 3)
    e = rep(e, lines('    push ix', '    pop hl', '    ld de,$0010', '    add hl,de', 'L_A38A:'), lines('    push ix', '    pop hl', '    ld de,$0005', '    add hl,de', 'L_A38A:'), 'entrees (cache)')
    e = rep(e, lines('    push ix', '    pop hl', '    ld bc,$0010', '    add hl,bc', '    add hl,de', '    ld c,(hl)'), lines('    push ix', '    pop hl', '    ld bc,$0005', '    add hl,bc', '    add hl,de', '    ld c,(hl)'), 'entrees (etat 6)')
    e = rep(e, lines('    push ix', '    pop hl', '    ld bc,$0010', '    add hl,bc', '    add hl,de', '    ld a,(ES_X)'), lines('    push ix', '    pop hl', '    ld bc,$0005', '    add hl,bc', '    add hl,de', '    ld a,(ES_X)'), 'entrees (etat 3)')
    e = rep(e, lines('    cp $38', '    jr nc,L_A606'), lines('    cp $15', '    jr nc,L_A606'), 'capacite des sprites')
    e = rep(e, CELL_OLD, CELL_NEW, 'insertion des cellules')
    e = rep(e, lines('    ld a,$01', '    ld ($EC00),a', '    ld ($EC80),a', '    ret'), lines('    ld a,$01', '    ld ($FB78),a', '    ld ($EDD1),a', '    ret'), 'invalidation des deux pages')
    e = rep(e, lines('    pop hl', '    call L_A4C6', '    ld hl,$ED02'), lines('    pop hl', '    call $AE03', '    ld hl,$ED02'), 'appel de L_A4C6')
    e = rep(e, S6_OLD, S6_NEW, 'fin de l etat 6')
    e = rep(e, lines('    ld b,(hl)', '    ld a,c', '    and $01', '    ld a,$0A', '    jr z,L_A438'), lines('    ld b,(hl)', 'eng_s6_issue:', '    ld a,c', '    and $01', '    ld a,$0A', '    jr z,L_A438'), 'point d entree de la commande')
    e = rep(e, lines('    ld (ix+1),a', '    call L_A1FC'), lines('    ld (ix+1),a', '    call $AE09'), 'recopie complete')
    (out / 'engine.asm').write_text(e)
    s = (src / 'stage2.asm').read_text()
    s = rep(s, lines('    ld ($EC00),a', '    ld ($EC80),a'), lines('    ld ($FB78),a', '    ld ($EDD1),a'), 'invalidation initiale')
    (out / 'stage2.asm').write_text(s)
    print('v17 : engine.asm et stage2.asm modifies (remplacements de meme taille)')


if __name__ == '__main__':
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    main(sys.argv[1], sys.argv[2])
