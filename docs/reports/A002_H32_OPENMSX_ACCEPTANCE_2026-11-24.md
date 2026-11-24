# A002 H32 — validation openMSX du démonstrateur

- TASK_ID: A002-H32-ROM-STAGING
- OWNER: Agent A
- STATUS: PASS démonstrateur opt-in, contrôle négatif et régression sans options
- BASE_SHA: fb0a3fddc248a3255dcc47fc128c52ee3cc23463 (base PR54 au moment du test)
- HEAD_SHA testé: 938e4ddeafdbc10df172434680a7836a9f9a02e5
- DEPENDENCIES: z88dk v26997-37960a1a59-20261111, openMSX 22.0, profil versionné C-BIOS_MSX2_64K et ROM source privée vérifiée
- TESTS_EXECUTED: 4 builds/replays H32, 2 builds sans options avec égalité binaire via SHA-256 et vérificateur statique B005 13 signatures / 21 cas conditionnels
- EVIDENCE: résultats ci-dessous, et audit distinct [PR56](https://github.com/erebos007/sms2msx-/pull/56#issuecomment-7135428949)
- NEXT_ACTION: s'appuyer sur B005 pour raccorder les gardes de poussée, la sonde de sortie de l'état 22h et la chute ; traiter ensuite Gangow et le score retardé. Rejouer les cas naturels et les négatifs ciblés à chaque étape.
- LAST_UPDATE_UTC: 2026-11-24T15:07:03Z

Les fichiers nécessaires au build et au replay ont été récupérés depuis l'arbre du commit testé et vérifiés contre les SHA des blobs Git. Le DevLab précompilé `SMS2MSX_DevLab_MSX_Precompiled_20261124.tar.zst` (SHA-256 `37c2ff687b5fd919d670afce66733721f462921f63083d6dd672f16d1c364c2b`) contient le linker et l'assembleur fonctionnels. Aucune reconstruction z88dk requise.

## Reproduction

Définir `Z88DK_HOME`, `OPENMSX_BIN`, `OPENMSX_SYSTEM_DATA`, `OPENMSX_USER_DATA` et `SMS2MSX_ORIGINAL_SMS_ROM`. Copier `tests/openmsx/machines/C-BIOS_MSX2_64K.xml` vers `$OPENMSX_USER_DATA/machines/` et les trois fichiers C-BIOS (`cbios_main_msx2.rom`, `cbios_logo_msx2.rom`, `cbios_sub.rom`) depuis `$OPENMSX_SYSTEM_DATA/machines/` vers `$OPENMSX_USER_DATA/systemroms/`. Les trois SHA-1 des fichiers correspondent au profil XML. Sur hôte sans affichage, `SDL_VIDEODRIVER=offscreen` fonctionne avec cet openMSX.

```sh
sh tests/openmsx/validate_penguinland_h32_rock_demo.sh
env -u SMS2MSX_ORIGINAL_SMS_ROM SMS2MSX_PLAYABLE_MAPPERS='ASCII8 ASCII16' sh tools/mapper/build_level01_playable.sh
```

| Cas | Fin CODE | Banque 4 | Banque 5 | SHA-256 ROM |
|---|---:|---:|---:|---|
| Positif ASCII8 | 5CD6h | 2E96h | 04D3h | `6c5eb06aba8b96df6024e6393deb20a46c5b93d84f3d86990a2d7e97f45af2c8` |
| Positif ASCII16 | 5CB7h | 2E96h | 04D3h | `f340c887a90c88c57782e5a2145b93d45d4df2cdd4cec27fcef5605ea7261c5d` |
| Négatif ASCII8 | 5CD6h | 2E96h | 04D3h | `0d6d444cb17730ff5c6aae988fa7aa0b55225820382f696b127e9d96b3144fe4` |
| Négatif ASCII16 | 5CB7h | 2E96h | 04D3h | `e198f324227078858b5da594f75632b08053c07b19744a92a665beada156d2ed` |

Capture à 110–111 services. Sur les deux mappers, le cas positif termine en état 25h, X=136, Y=160, PNT 110/111/112/113 et deux acteurs au SAT. Le contrôle garde la roche dans le WORLD (PNT 5/6/7/8), sans acteur rocher, avec un acteur au SAT. Aucun échec scheduler capturé sur ces quatre cas.

SHA-256 sans options ASCII8 `cffd773d361035fc1b3e88f6814d6e2b911d4a1e495b4c96cdcfe2279c3afe57`, ASCII16 `df92664402ee15bdb5d72639b88cc365d7b443205e8e5a5d9cd65c50ace39b38`, égalité avec les deux ROM sans options C002-B003 archivées.

Le positif déclenche la scène par le garde synthétique existant. La poussée naturelle, la trajectoire de chute, Gangow et le score restent à valider ; les 21 cas B005 exécutés portent sur les gardes conditionnels SMS. ROM et BIOS source conservés localement. Aucune GitHub Action.
