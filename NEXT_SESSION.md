# Next-session handoff

Last updated: 2026-11-13
Repository: https://github.com/erebos007/sms2msx-
Authoritative branch: `main`

## Read first

1. `README.md` — project scope, architecture and conventions.
2. `docs/SESSION_STATE.md` — technical recovery point and validated results.
3. `docs/PROJECT_STATUS.md` — current implementation and test status.
4. `docs/DEVELOPMENT_ENVIRONMENT.md` — pinned build/runtime environment.
5. Latest research journal: user Library currently contains `SMS2MSX_PenguinLand_Research_Journal_v28_2026-11-13.md` (two byte-identical filenames with and without `(1)` suffix were listed; verify before treating as duplicates).
6. Latest handoff/checkpoint archives in the Library: `SMS2MSX_PenguinLand_CHECKPOINT_v15_2026-11-12.zip`, `SMS2MSX_PenguinLand_HANDOFF_v15_2026-11-12.md`. These are user Library assets, not repository files.

## Session 2026-11-13 — environment recovery correction

A prior recovery report incorrectly stated that the z88dk 2.5 source archive was absent. That conclusion came from searching only the `Projects/SMS2MSX_PenguinLand` Library path. A subsequent complete recursive inventory of the Library root found:

- `/SMS2MSX/z88dk-src-2.5.tgz` — 58,950,343 bytes.
- `/SMS2MSX/bison_3.8.2+dfsg-1+b2_amd64.deb` — 1,169,636 bytes.
- `/SMS2MSX/flex_2.6.4-8.2+b4_amd64.deb` — 423,136 bytes.
- `/SMS2MSX/libmodern-perl-perl_1.20241001-1_all.deb` — 11,896 bytes.

Therefore, the statement “z88dk 2.5 source archive is missing from the Library” is false and must not be repeated. The tarball hash, archive contents, dependency closure and actual build have NOT yet been independently revalidated in this session.

Important tool limitation encountered: although the files are visible in Library listings, the Files service rejected raw-byte materialization for these Project files and rejected moving individual files with “Project attachment and knowledge mutations are not available through files.manage_library”. The containing folder `/Projects/SMS2MSX_PenguinLand` was successfully moved to `/SMS2MSX/PenguinLand`, but individual assets in the top-level `/SMS2MSX` collection could not be moved. No files were deleted. Do not claim the Library consolidation is complete.

## Immediate next actions (in order)

### A. Finish Library consolidation safely
1. Use the user-visible Library UI or an authorized Project file operation to move the root-level `/SMS2MSX` assets into the canonical `/SMS2MSX/PenguinLand` structure (or otherwise unify the project root). The current state is mixed: the former `/Projects/SMS2MSX_PenguinLand` folder is now `/SMS2MSX/PenguinLand`, while many test captures, dependency packages and the z88dk archive remain at `/SMS2MSX/`.
2. Keep all raw test captures, ROM images, checkpoints and journals. Do not delete historical versions during deduplication.
3. Compare duplicates by SHA-256 before retaining a canonical copy. In particular, the two v28 journal files have identical sizes but byte identity has not been established.
4. Create an inventory manifest with original path, new path, size, SHA-256, role, version/date and provenance.

### B. Restore and verify the build environment
1. Obtain authorized raw bytes for `z88dk-src-2.5.tgz` and the three Debian packages from the Library.
2. Recompute SHA-256 for every archive/package; compare with the repository manifest and prior records. Do not trust an old hash without recalculation.
3. Inspect z88dk archive top-level structure and build instructions before running its build script.
4. Inspect package metadata and dependency closure. The three visible Debian packages may not be the complete dependency set.
5. Restore/install into checkout-local `.tools/`; do not modify system glibc or silently upgrade pinned versions.
6. Run `sh tools/validate-toolchain.sh`, then the SCREEN 5, bank-isolation and mapper probes. Preserve logs, ROM hashes and raw captures.
7. Update `environment/manifest.json`, install scripts and environment docs only after measured verification.

### C. Correct stale documentation
- `docs/research/ENVIRONMENT_RECOVERY_2026-11-13.md`, `docs/DEVELOPMENT_ENVIRONMENT.md`, `docs/PROJECT_STATUS.md` and `docs/SESSION_STATE.md` contain the obsolete “z88dk absent” conclusion.
- This handoff supersedes that conclusion about Library availability, but does not assert that the toolchain has been restored or built.
- Update the status only after a reproducible build and smoke test.

## Technical project priorities

1. Complete the Philips NMS 8250 mapper probe: build, run in openMSX, inspect raw capture and JSON. It is implemented but not yet validated.
2. Preserve the verified V9938 R#8.VR correction (R#8=08h for the Sony HB-F1 128 KiB target).
3. Keep emulator evidence separate from physical hardware evidence.
4. Continue Penguin Land disassembly/data-flow analysis from research journal v28; do not infer semantics from a single reference without tracing writers and consumers.
5. Maintain MSX2/128 KiB VRAM as primary target. 64 KiB compatibility is secondary and must not compromise architecture, performance or fidelity.
6. Preserve original Z80 routines as a comparison baseline, not as an absolute constraint; specialize or optimize where justified by measurement.

## Git and documentation protocol

- `main` is the authoritative branch. The established project convention is direct commits to `main`; do not create branches/PRs unless the user asks.
- Code, comments, filenames, technical documentation and commit messages are English.
- Keep `README.md` and `README.fr.md` synchronized.
- Every session that changes code or technical conclusions must update:
  - `docs/SESSION_STATE.md` (concise exact recovery point),
  - `docs/PROJECT_STATUS.md` (verified status only),
  - the relevant research journal/report,
  - this handoff file (what changed, evidence, blockers, next actions).
- Every test result must include command, environment, outcome, and relevant hashes/raw artifacts.
- Never state that a Library or runtime migration is complete until the destination inventory is verified and source/destination checksums match.

## Work completed in this organization pass

- Created this `NEXT_SESSION.md` as the primary successor handoff.
- Added `docs/REPOSITORY_MAP.md` with repository layout, source-of-truth hierarchy, startup and closeout protocol.
- Added navigation to both English and French READMEs.
- Added explicit Library-inventory corrections to `docs/SESSION_STATE.md`, `docs/PROJECT_STATUS.md`, `docs/DEVELOPMENT_ENVIRONMENT.md` and the 2026-11-13 environment recovery report.
- In the Library, moved the former folder `/Projects/SMS2MSX_PenguinLand` to `/SMS2MSX/PenguinLand`. The old parent `/Projects` is now no longer the canonical project location.
- Attempted to move the root-level source archive and Debian packages into the unified tree, but the Files service rejected those operations as Project attachment/knowledge mutations. Raw-byte materialization was also rejected. No individual files were moved or deleted. The Library is therefore only partially consolidated.
- GitHub commits made during this pass (all on `main`):
  - `188c1c7877a76a510bec205cffa5519debd7dc39` — add this handoff.
  - `aab941879e8ef19b5327b372bfd456af21b0aa77` — repository map.
  - `479f5ad1a86dcca5810de7549a554d0e9a888e53` — English README navigation.
  - `5390fee974bd2c09e7b043e65e05aa15294b842a` — French README navigation.
  - `21119d50db4bc164e5a28da9fddcda6ed0cd7c09` — session state correction.
  - `0f9dfb70fe6c88a611ef7b6008fc0d788b1d3740` — project status correction.
  - `412cfc333310180fd8e4de3e702b8c035a569216` — development environment correction.
  - `0e1a54b719782b148e5baff6be61a4565ede3b84` — recovery report correction.
- No code, build scripts or tests were run in this organization pass. No claim is made that the build environment has been restored.

## Exact Library paths after the partial move

- Project folder: `/SMS2MSX/PenguinLand/` (formerly `/Projects/SMS2MSX_PenguinLand/`).
- z88dk source archive: `/SMS2MSX/z88dk-src-2.5.tgz`.
- Dependency packages: `/SMS2MSX/bison_3.8.2+dfsg-1+b2_amd64.deb`, `/SMS2MSX/flex_2.6.4-8.2+b4_amd64.deb`, `/SMS2MSX/libmodern-perl-perl_1.20241001-1_all.deb`.
- Other root-level `/SMS2MSX/` items include raw VRAM/ROM test captures, validation reports, screenshots, checkpoint ZIPs and reference documentation. Preserve them; classify by provenance and checksum before any deduplication.
