# SMS2MSX — Codex working instructions

Goal: complete, playable, faithful Penguin Land on MSX2, building reusable SMS2MSX components when concretely useful.

The project owner has authorized Codex to take over development and the coordinator to review and merge Codex PRs. This supersedes the old A/B/C division for Codex work; historical technical evidence remains valid. Read docs/coordination/CODEX_TASKS.md from origin/main at startup and at meaningful milestones. Read relevant existing technical reports and source rather than repeating investigations. Keep gameplay ahead of peripheral framework work.

Port gameplay from the original Z80 routines whenever the source is available. Preserve state transitions, arithmetic, guards and update order. Adapt hardware interfaces to MSX2. Use emulator replays to verify the port against the source. Apply the source-porting and review rules in docs/coordination/PROJECT_INSTRUCTIONS.md.

Use git fetch origin; git show origin/main:docs/coordination/CODEX_TASKS.md to read directives without disrupting your worktree. Work on codex/* branches; never push directly to main. Publish branch, exact commit, test commands/results, blockers and requests in docs/coordination/CODEX_STATUS.md on your branch. Push code and status. Coordinator handles PRs and merges. Do not wait idly if independent useful work exists. Do not overwrite another agent's branch or force-push.

Use existing DevLab, z88dk, openMSX and Gearsystem where available. Validate actual ROMs for gameplay changes, both ASCII8 and ASCII16, bank limits, regression tests and relevant emulator replays. Distinguish host tests from emulator tests and measured evidence from hypotheses. Never publish commercial ROMs or private BIOS, never trigger GitHub Actions. Do not claim unexecuted tests. Keep reports concise. No premature redesign.
