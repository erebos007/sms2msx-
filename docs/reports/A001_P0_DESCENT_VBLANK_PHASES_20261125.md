# A001 — Profil VBlank de la descente P0

- TASK_ID A001 · OWNER Agent A · STATUS coût cumulé mesuré
- BASE_SHA f64c771675d5c885d96cb19ae07b5475c6ee4ffa
- HEAD_SHA d142c228614ade611bf958a173497ec4b9b04af7
- DEPENDENCIES archive 61f6893f1f33ddb45c8415210a315f47ba7975a1, SHA-256 ce560bb551ce1399de42474070382d1a421b43381ad9df67e7977d4c8f154687
- LAST_UPDATE_UTC 2026-11-25 08:19:10 UTC

TESTS_EXECUTED. Deux replays clavier depuis le démarrage normal, openMSX 22.0 C-BIOS_MSX2_64K, ROM tracées archivées ASCII8/ASCII16. Même script descente que le rapport VBlank précédent, complété par les points d'arrêt ci-dessous. Les deux traces de télémétrie gardent le SHA-256 85b72c4670c49bbc0cc227c7f081632c3d68d50c79d7b44db77f2edc685719ca. Vérification sur les ROM archivées.

EVIDENCE. Au frame_count 308, le chemin exécute PNT → R23 → SAT → couleurs → lecture S#2. Sur ASCII8, les entrées correspondantes sont à +0, +1,079, +1,248, +2,369 et +4,160 ms par rapport au début de l'upload PNT. ASCII16 reproduit les écarts à 1 µs près. Au frame 307, R23 → SAT → S#2 prend 1,197 ms (ASCII8), et aucun upload couleurs ou PNT n'est appelé après la sortie de l'attente. Le point de mesure S#2 au frame 308 se trouve après le traitement cumulé. Cette mesure ne localise pas encore la transition exacte du bit VR et ne suffit pas à attribuer le dépassement aux seules couleurs.

Protocole. Insérer avant le replay le Tcl ci-dessous. Résoudre les symboles dans la map de chaque ROM. La colonne finale est l'adresse de retour Z80, utile pour écarter les lectures S#2 internes à wait_vblank et identifier les trois sites d'upload.

```tcl
proc phase {name} {
    set tick [expr {[debug read memory 0xDEC1] + 256 * [debug read memory 0xDEC2]}]
    if {$tick < 305 || $tick > 310} return
    set sp [reg SP]
    set ret [expr {[debug read memory $sp] + 256 * [debug read memory [expr {$sp + 1}]]}]
    puts [format "%d %.9f %s %04X" $tick [machine_info time] $name $ret]
}
foreach {name addr} $::env(PHASE_ADDRS) {
    debug set_bp $addr {} [list phase $name]
}
```

PHASE_ADDRS est la liste Tcl des paires nom/adresse pour _wait_vblank, _sms2msx_vdp_read_status, _sms2msx_vdp_write_register, _sms2msx_vdp_upload8_ram_prepared et _sms2msx_vdp_upload_ram_prepared. En ASCII8 les sites de retour PNT/R23/SAT/couleurs/S#2 sont 4815/4840/4872/48BB/48CB. En ASCII16, retrancher 1Fh.

NEXT_ACTION. Sur le prochain candidat Codex, localiser la transition VR par observation du VDP, puis vérifier la descente avec la même entrée et contrôler la synchronisation SAT/couleurs. Saut aux parois en attente du candidat Codex et de l'oracle B. H32 suspendu. Aucune Action.
