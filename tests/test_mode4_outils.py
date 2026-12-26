"""Outils communs du moteur mode 4 : python3 -m unittest tests/test_mode4_outils.py"""
import contextlib
import io
import sys
import tempfile
import unittest
from pathlib import Path

RACINE = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(RACINE / 'tools/mode4'))
from acces_vdp import HANDLERS, ID, remplace        # noqa: E402
from cartouche import Place, pose, trous            # noqa: E402
from ecrans import a_part, decor, liberer, suites                          # noqa: E402


class Acces(unittest.TestCase):
    def test_nom_et_valeur_du_port(self):
        for l in ('    out (PORT_VDP_CTRL),a   ; adresse\n', '    out ($BF),a\n'):
            t, n = remplace(l)
            self.assertEqual(n, 1)
            self.assertIn(f'db {ID["ctrl_a"]}\n', t)

    def test_clavier_et_puce_fm(self):
        t, n = remplace('    out (PORT_KBD_SEL),a\n    in a,(PORT_FM_CTRL)\n')
        self.assertEqual(n, 2)
        self.assertIn('ld a,$FF', t)

    def test_calque(self):
        v, m = bytes(0x4000), [5] + list(range(1, 32))
        q = {'x': 3, 'y': 2, 'lignes': ['1.F', '...'], 'nom': 'essai'}
        e = decor(v, m, [q])
        self.assertEqual(bytes(e[256:260]), bytes((0x55, 0x51, 0x5F, 0x55)))
        self.assertEqual(set(e[:256] + e[260:]), {0x55})
        self.assertEqual(a_part(v, m, q), 'm4ec_essai:\n        defb 2,1,2,2,81,95,85,85\n')

    def test_entree_0_sans_sprite(self):
        m, chefs = [0] + [1] * 15 + [2, 0, 1] + [2] * 13, [17, 1, 16] + [0] * 13
        liberer({0: 5, 1: 5, 16: 5, 17: 9, 18: 9}, m, chefs)
        self.assertNotIn(0, (m[17], m[18]))
        self.assertEqual((chefs[m[17]], chefs[m[16]]), (17, 16))

    def test_suites_compressees(self):
        d = bytes(300) + bytes(range(200)) + b'\1\1\2\2\2\2'
        r = b''
        for q in suites(d)[:-1]:
            self.assertNotIn(q[0], (0, 128))            # reserves : fin, banque suivante
            r += q[1:] if q[0] < 128 else q[1:] * (q[0] - 128)
        self.assertEqual(r, d)

    def test_laisse_le_reste(self):
        l = '    ld a,($BF00)\n; out ($BF),a\n    out ($12),a\n'
        self.assertEqual(remplace(l), (l, 0))

    def test_meme_ordre_que_la_table_asm(self):
        asm = (RACINE / 'src/backend/msx2plus/sms_sauts.inc').read_text(encoding='utf8')
        sauts = [l.split() for l in asm.splitlines() if 'jp ' in l and not l.startswith(';')]
        self.assertEqual(len(sauts), len(HANDLERS))
        for h, s in zip(HANDLERS, sauts):
            self.assertTrue(s[-1] == 'h_' + h or 'rx' in s, (h, s))


class Rangement(unittest.TestCase):
    def test_plus_petit_trou_et_alignement(self):
        p = Place([(3, 10, 1000), (5, 1, 100)])
        self.assertEqual(p.placer(b'x' * 32, 32), (5, 0x8000 + 32))
        self.assertEqual(p.placer(b'x' * 200), (3, 0x8000 + 10))

    def test_n_ecrase_rien(self):
        with self.assertRaises(AssertionError):
            pose(bytearray(b'\xff' * 8 + b'\0' * 8), 0, 4, b'abcdefgh')

    def test_trou_sans_tuile_du_decor(self):
        a, b = b'a' * 32, b'b' * 32
        rom = b'\0' * 0x8000 + (a * 64 + b + a * 10).ljust(0x4000, b'\0')
        self.assertEqual(trous(rom, {b}, {a, b}), [(0x8000, 0x8000 + 2048)])

    def test_fm_directe(self):
        import acces_vdp
        src = '    ld c,$F0\n    outi\n    ld c,$F1\n    out (c),l\n    out (PORT_FM_ADDR),a   ; registre\n    out (PORT_PSG),a\n    otir\n'
        t, n = acces_vdp.fm_directe(src)
        self.assertEqual(n, 5)
        self.assertEqual(t.split('\n')[:5], ['    ld c,$7C', '    OUTI', '    ld c,$7D', '    OUT (C),L', '    OUT ($7C),A   ; registre'])
        r, k = acces_vdp.remplace(t, acces_vdp.REGLES + [acces_vdp.SON])
        self.assertEqual(k, 2)              # PSG et OTIR seulement
        self.assertIn('OUT ($7C),A', r)


class Son(unittest.TestCase):
    def test_ecarts(self):
        sys.path.insert(0, str(RACINE / 'tools/son'))
        import compare_son as c
        sms = [0x123, 2, 0, 15, 0, 15, 4, 15, 900]
        jeu = [0x83, 0x92, 0xA0, 0xBF, 0xC0, 0xDF, 0xE4, 0xFF, 0x12] + [0] * 7
        scc = [0x22, 1, 0, 0, 0, 0, 0, 0, 0, 0, 9, 0, 0, 0, 0, 15]
        self.assertFalse(any(c.ecarts(sms, [jeu, [0] * 16, scc], 'scc').values()))
        scc[0] += 1
        self.assertEqual(c.ecarts(sms, [jeu, [0] * 16, scc], 'scc')['hauteur SCC'], 1)


    def test_ronde(self):
        import compare_son as c
        sms = [0x123, 2, 5, 0, 0, 15, 4, 15]
        jeu = [0x83, 0x92, 0xA5, 0xB0, 0xC0, 0xDF, 0xE4, 0xFF, 0x12] + [0] * 7
        scc = [0x22, 1, 4, 0, 0, 0, 0x45, 2, 0, 0, 15, 15, 0, 10, 0, 31]      # note 2 trop aigue : doublure muette
        self.assertFalse(any(c.ecarts(sms, [jeu, [0] * 16, scc], 'ronde').values()))
        scc[6] += 1
        self.assertEqual(c.ecarts(sms, [jeu, [0] * 16, scc], 'ronde')['hauteur doublure'], 1)



class Vitesse(unittest.TestCase):
    def test_boucles(self):
        from boucles import boucles
        t = boucles('\nA:\n  nop\n  nop\nB:\n  ret\n', ';; de A a B\nA:\n  inc a\n', {'B': 0x102})
        self.assertEqual(t, '\nA:\n  inc a\n    defs $0102-$\nB:\n  ret\n')
        with self.assertRaises(ValueError):
            boucles('\nA:\n', ';; de A a Z\nA:\n', {})

    def test_profil(self):
        from profil import bilan
        zones = [('jeu', 0, 0, 0x4000, [(0x100, 'Lire'), (0x200, 'Poser')]), ('moteur', 9, 0x4000, 0x8000, [(0x4000, 'pas')])]
        z, r = bilan([[(0, 0x110, 1), (0, 0x210, 1), (9, 0x4100, 2)]], zones)
        self.assertEqual(z, {'jeu': [10], 'moteur': [10]})
        self.assertEqual(r['jeu Lire'], [5])


class Ecrans(unittest.TestCase):
    AVANT = 'A 3 0.9500 1.5900\nI 4 11\nI 5 22\nI 5 23\nI 6 33\nC 3 40\nFIN\n'

    def passage(self, d, nom, texte):
        (Path(d) / nom).mkdir(exist_ok=True)
        (Path(d) / nom / '6_0.txt').write_text(texte)
        return Path(d) / nom

    def code(self, apres):
        import compare_ecrans
        with tempfile.TemporaryDirectory() as d, contextlib.redirect_stdout(io.StringIO()):
            return compare_ecrans.main(self.passage(d, 'a', self.AVANT), self.passage(d, 'b', apres))

    def test_lecture(self):
        import compare_ecrans as c
        images, dessins, retards, fini = c.lire(self.AVANT + 'O 6\n')
        self.assertEqual(images, {4: '11', 5: '23'})        # derniere image du pas ; VDP occupe : pas de comparaison
        self.assertEqual((dessins, retards, fini), ([(3, .95, 1.59)], {3: 40}, True))

    def test_images(self):
        self.assertEqual(self.code('A 3 0.6 1.0\nI 5 23\nI 6 33\nI 7 1\nFIN\n'), 0)     # pas sautes : permis
        self.assertEqual(self.code('A 3 0.6 1.0\nI 5 24\nI 6 33\nFIN\n'), 1)

    def test_rien_ou_pas_fini(self):
        self.assertEqual(self.code('A 3 0.6 1.0\nFIN\n'), 1)
        self.assertEqual(self.code('I 5 23\n'), 1)

    def test_reglages_des_jeux(self):
        for j in ('games/NinjaGaiden/tools', 'games/PenguinLand/moteur/tools'):
            t = (RACINE / j / 'ecrans.conf').read_text(encoding='utf8')
            for cle in ('ECR_BANQUE', 'ECR_PILOTE', 'ECR_CAS'):
                self.assertIn(f'\n{cle}=', t)
            self.assertTrue((RACINE / j / 'ecrans.tcl').exists())


if __name__ == '__main__':
    unittest.main()
