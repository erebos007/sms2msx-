# Session interruption handoff — 2026-11-20

## Verified GitHub state

- Repository: `erebos007/sms2msx-`, branch `main`.
- Last HEAD verified via GitHub connector before this document: `0ea8f05f0761fc0f2b4e93612338d1e0beca383b`.
- The private GitHub connector can read/write this repository. The engineering container cannot resolve `github.com` via DNS, so `git ls-remote` fails here. These are independent paths; do not attribute connectivity to the user's ChatGPT plan.

## User archives delivered

1. `SMS2MSX_Handoff_2026-11-20_sources.zip`: 816,955 bytes, SHA-256 `5ffe55c0133b84e4cdf3e0ce0c8eae894c63baa52b4e0492b40fd259b4e4131f`, 275 ZIP entries.
2. `SMS2MSX_Handoff_2026-11-20_offline_complete.zip`: 70,433,350 bytes, SHA-256 `db5b4f3dcade4e112559bdbde632c4a302e1dfac42ca2977012960ae27b52338`, 276 entries including the complete portable DevLab archive.

Both ZIPs passed CRC and content-presence checks. They contain the source workspace snapshot, `REPRISE_SESSION_SUIVANTE.md`, `SHA256SUMS.txt`, local validation log and the test ROM/results/capture. The portable DevLab archive in the complete ZIP has verified SHA-256 `78712aba01e884202a22fe63e8b4ca75cdfdb0ceb433a3365be6472f6de65565`.

**Important provenance**: the ZIP contains the local source workspace WITHOUT `.git` and can differ from current remote `main` for some files. Remote `main` remains authoritative. Compare before importing; never replace remote files wholesale from a ZIP. The archives are available as downloadable attachments in the conversation, not as files in the GitHub repository.

## Validated engineering results

- `sh devlab/validate-local.sh` was rerun on 2026-11-20 during handoff: **39/39 tests PASS**.
- Screen 4 / G3, four-sector experimental 256-line PNT ring and Sprite Mode 2 used under openMSX 22.0 / C-BIOS MSX2 / V9938 / 128 KiB VRAM.
- R#6=14h selects sprite pattern table A000h; color table A800h, SAT AA00h.
- World PNT 32×110 (3,520 bytes), 32×32 PNT ring, 688 one-pixel scroll updates and 86 row replacements.
- Final streamer+actor ROM: SHA-256 `48b0520f696166bc70ccba75016ab2c596b387c8be178ef21731b505317d2237`. Verified 13-byte result: `A5 5A 00 00 56 B0 FF FF 00 00 00 78 27`.
- Test actor world Y=40 (SAT Y=39) appears at screen Y=120 after R#23=176: the VDP scrolls the hardware sprite plane too. Do not apply a second offset.
- Interrupt/VDP control-port interleaving in the diagnostic required DI/EI protection.
- All stated validation is emulator-based. The four-section G3 layout and row streamer have NOT yet been confirmed on the physical Panasonic A1-WSX.
- No further all-model MSX2 validation or synthetic HUD split is needed.

## Required resume sequence

1. Read, in this order, remote `NEXT_SESSION.md`, `docs/SESSION_STATE.md`, `docs/PROJECT_STATUS.md`, and `devlab/README.md`.
2. Check `main` HEAD and changed paths; use the GitHub connector if git networking is unavailable.
3. Reuse `devlab/package/install_devkit.py` and pinned binaries in the offline package if the next sandbox is empty; do not rebuild/install working tools unnecessarily.
4. Compare source ZIP with remote `main` (which supersedes the ZIP if divergent). Re-run only targeted tests made necessary by code changes.
5. Next engineering task: measure VBlank row-upload budget and integrate a moving actor, collisions and egg/Cameel logic; one targeted Panasonic A1-WSX row-streaming test after emulator stability.
6. Commit tested source and updates to `NEXT_SESSION.md`, `docs/SESSION_STATE.md`, `docs/PROJECT_STATUS.md`, and the relevant reports. Do not trigger GitHub Actions unless needed.

Evidence reports: `docs/reports/SCREEN4_G3_SPRITE_MODE2_VALIDATION_2026-11-20.md`, `docs/reports/SCREEN4_G3_WORLD_ROW_STREAM_VALIDATION_2026-11-20.md`.
