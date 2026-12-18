# SMS Z80 1.1.0

Plugin générique de désassemblage et de validation. Voir [le skill](skills/sms-z80/SKILL.md) et [le protocole](skills/sms-z80/references/protocole.md). Le dossier contient les manifestes, le script de reconstruction, les tests de routines et les outils de blocs compatibles et de capture PSG.

Depuis skills/sms-z80, avec Python 3.12 et des destinations neuves hors Git, exécuter

    python3 -m pip install skoolkit==10.2 Pillow
    python3 scripts/sms.py extract /chemin/jeu.sms /tmp/sms-projet
    python3 scripts/lab.py validate /chemin/jeu.sms /tmp/sms-projet

Le profil spécialisé de la v1.2 est documenté dans [le module de recherche SMS](../../games/GhoulsNGhosts/README.md).
