# Repository map and continuity protocol

## Canonical project

Repository: https://github.com/erebos007/sms2msx-
Branch: `main`

## Recommended repository layout

```text
.
├── README.md / README.fr.md
├── NEXT_SESSION.md
├── docs/
│   ├── SESSION_STATE.md
│   ├── PROJECT_STATUS.md
│   ├── DEVELOPMENT_ENVIRONMENT.md
│   ├── research/
│   └── ...
├── environment/
│   ├── manifest.json
│   ├── cache/                 # ignored; local archives only
│   ├── install-*.sh
│   └── verify-environment.sh
├── tools/
│   ├── env.sh
│   └── validation and emulator runners
├── src/
├── tests/
├── assets/
└── build/                     # generated; ignored
```

The tree above is the intended logical organization. Do not assume every directory already exists; inspect the current tree before moving or renaming code.

## Source-of-truth hierarchy

1. Git `main`: executable source, build scripts, canonical technical docs and reproducible test assets.
2. Project Library: original source archives, BIOS/ROM sets, large raw captures, checkpoints and research journals.
3. Session handoff: pointer to exact latest Library files and current next actions.
4. Chat history: context only; never the sole storage location for an implementation decision or test result.

## Session startup

1. Read `NEXT_SESSION.md`.
2. Read `docs/SESSION_STATE.md` and `docs/PROJECT_STATUS.md`.
3. Inspect latest commit and working tree before edits.
4. Confirm exact Library archive paths/versions in the handoff.
5. Check environment with `sh environment/verify-environment.sh`; do not assume a previous container's `.tools/` survives.
6. Continue the listed next action; do not redo completed tests unless regression or environment changes justify it.

## Session closeout

1. Run relevant tests and capture raw outputs.
2. Commit source and documentation changes to `main`.
3. Update session state, project status and research journal.
4. Update `NEXT_SESSION.md` with completed work, exact commit SHA, tests, artifacts, unresolved questions and ordered next actions.
5. Ensure README links and bilingual README consistency remain intact.
6. Report clearly what was changed, what was actually tested, and what remains unverified.
