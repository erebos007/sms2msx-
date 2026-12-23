# V9938 native rendering experiments

Standalone original synthetic fixtures. No game ROM, game assets or generated binaries. Use the supplied DevEnv-v1.1 with z88dk-z80asm and openMSX 22.0.

```sh
export DEVENV=/absolute/path/to/DevEnv-v1.1
bash perf-cache02/run.sh
bash perf-cache02/async/run.sh
bash perf-adaptive03/run_all.sh
bash perf-irq04/run.sh
bash perf-irq04/control.sh
bash perf-audio05/sweep.sh
bash perf-audio05/run.sh
bash perf-audio05/control.sh
bash perf-recovery06/run.sh
bash perf-sweep07/run.sh
python3 perf-sweep07/validate.py
bash perf-fifo08/run.sh
python3 perf-fifo08/validate.py
bash perf-frame09/run.sh
python3 perf-frame09/validate.py
bash perf-dirty10/run.sh
python3 perf-dirty10/validate.py
bash perf-rect11/run.sh
python3 perf-rect11/validate.py
bash perf-runtime12/run.sh
python3 perf-runtime12/validate.py
bash perf-module13/run.sh
python3 perf-module13/validate.py
bash perf-mask14/run.sh
python3 perf-mask14/audit_tables.py
python3 perf-mask14/validate.py
bash perf-pixel15/run.sh
python3 perf-pixel15/audit_tables.py
python3 perf-pixel15/validate.py
bash perf-blit16/run.sh
python3 perf-blit16/validate.py
bash perf-blit16/demo_run.sh
python3 perf-blit16/demo_validate.py
bash perf-async17/run.sh
python3 perf-async17/validate.py
bash perf-scroll18/run.sh
python3 perf-scroll18/validate.py
bash perf-stream19/run.sh
python3 perf-stream19/validate.py
bash perf-mixed20/run.sh
python3 perf-mixed20/validate.py
bash perf-multi21/run.sh
python3 perf-multi21/validate.py
bash perf-wide22/run.sh
python3 perf-wide22/validate.py
bash perf-plan23/run.sh
python3 perf-plan23/validate.py
bash perf-vertical24/run.sh
python3 perf-vertical24/validate.py
bash perf-mid25/run.sh
python3 perf-mid25/validate.py
bash perf-cost26/run.sh
python3 perf-cost26/validate.py
bash perf-gap27/run.sh
python3 perf-gap27/validate.py
bash perf-overlap28/run.sh
python3 perf-overlap28/validate.py
bash perf-stream29/run.sh
python3 perf-stream29/validate.py
bash perf-three30/run.sh
python3 perf-three30/validate.py
bash perf-zones31/run.sh
python3 perf-zones31/validate.py
bash perf-fence32/run.sh
python3 perf-fence32/validate.py
bash perf-seam33/run.sh
python3 perf-seam33/validate.py
```

PERF-02: resource cache/generations, fast VRAM addressing, CPU/VDP overlap.
PERF-03: measured adaptive-policy rejection, explicit producer routing, bounded command FIFO.
PERF-04: IRQ/IM2, VBlank page flip, logical and PSG event cadence. 50 Hz audio spacing remained unresolved at this milestone.
PERF-05: PAL line IRQ audio clock, exact NTSC-reference cycle ratio, guarded R23 scroll and HMMV stress. Hardware and actual driver remain open.
PERF-06: independent per-VBlank quotas, conditional missed-line-IRQ rearm and synthetic multi-register PSG validation. Arbitrary fault phases and hardware remain unqualified.
PERF-07: DI phase/duration sweep, demonstrated quota latency blind spot, bounded cooperative work and sustained CPU stress; 90 local configurations.
PERF-08: continuous bounded FIFO pump, producer backpressure and paced polling under native audio IRQ; 60 configurations, 5040 verified HMMV completions.
PERF-09: generation-coherent double-buffer publication, VBlank-only R2 flip, latest admission under overload; 24 valid scenarios and 2 negative controls.
PERF-10: physical-page dirty identities, completion-based cache tags, fenced external invalidation and coherent bitmap/SAT publication; 25 valid cases and 3 negative controls.
PERF-11: clipped synthetic moving-object recipes, overlap restoration, adaptive full/dirty routing and ten-sprite overflow control; 25 valid cases and 2 negative controls.
PERF-12: runtime Z80 signed clipping, physical-page footprint admission and measured cost-model rejection; 31 valid cases and 3 negative controls.
PERF-13: callable Z80 planner, 585-byte assembly-time relocatable RAM, live simulation, threshold sweep and external-writer invalidation; 23 valid cases and 3 negative controls.
PERF-14: physical-page per-object 16-bit coverage cache, factorized LUT, runtime policy switch and boundary cases; 26 nominal and 4 negative controls.
PERF-15: pixel-exact odd-X solid rectangles, hybrid LMMV/HMMV, direct aligned path and full-page command oracle; 68 nominal and 5 negative controls.

PERF-16: native opaque/transparent VRAM copy, overlap-safe and parity-aware; 173 cases per RAM layout, full-VRAM oracle after each command, original interactive PAL/NTSC fixture at native refresh.

PERF-17: original interactive bitmap pipeline with native VBlank simulation/audio, immutable 21-command FIFO, nonblocking CE pump, VBlank-only ready publication and eight-fast-frame recovery hysteresis. Six nominal runs: 2400 ticks, 1946 presentations, 14730 commands, baseline/stress gameplay equivalence; steady NTSC 60→30→60 FPS, PAL 50→25→50. Two negative controls.

PERF-18: original SCREEN5 horizontal R18 scroll, three coarse cache pages, sliced HMMM with direction cancellation and strict CE fence, SPR2 fixed-border mask and two hardware actors. Four nominal 900-tick runs: 3600 publications, no holds or lag, 4240 commands; oversized safe/unsafe load controls. Separate scrolling fixture, not combined with bitmap actor pipeline.

PERF-19: original 2048px strip map, 240px immutable neighboring cache reuse + 16px atlas streaming, two overlapping SPR2 SATs with VBlank/line IRQ, 10 visible hardware actors and adaptive CE-fenced stable 60→30→60 pacing. Four positive runs, 6000 logic/audio ticks, 5864 presentations, 6852 commands, 5996 line IRQs; exact matched 600-tick simulation control. Negative split switch rejected. Bitmap actor compositor still separate.

PERF-20: native mixed strip streaming and deferred transparent bitmap composition with per-physical-page receipts, atlas ghost repairs and actual 64 KiB ASCII8 bank-4 bootstrap. Four positive 1800-tick routes, identical input/logic/PSG signatures; three mixed profiles sustain 1:2 presentation under load and 1:1 after recovery. 604 completed bitmap transactions and 148 ghost repair commands per mixed profile, no unintended holds or fault. Negative ghost repair test rejected. Three-tick entry gaps, fixed upper bitmap band and emulator-only qualification remain limits. Two reproducible independent campaigns.

PERF-21: two independent 8x8 bitmap actors with per-page rectangle receipts, exact restore/draw priority, deduplicated strip repair and dynamically selected line-112/160 admission split. Rejected unsplit late schedule (first fault tick 163); final mixed NTSC/PAL/ASCII8 sustain 30/25 FPS while simulation remains native rate. 604 coherent bitmap generations and 180 extra late slots per mixed profile. Directed edge/overlap/union cases and three negative controls; 8 ROMs and primary traces reproducible. Bounded geometry, not yet full-screen arbitrary-size bitmap actors or real hardware qualification.

PERF-22: two original 16x16 bitmap actors, full-height lower actor, pre-scan deadline and explicit fault injection; 29.96/25.08 FPS loaded on the qualified fixture.

PERF-23: both 16x16 actors positioned at single-pixel X resolution, adjacent clean-cache restore, preplanned commands and bounded repair bands. Both standards and ASCII8 retain 1:2 cadence under load; all sixteen X residues qualified per actor, 9 ROMs and 10 traces reproducible. Upper Y band remains limited; 1.058 ms minimum NTSC pre-scan margin.

PERF-24: geometry-driven early/late/pre-scan scheduling independent of actor identity, both 16x16 actors individually reach Y=0..196 and occupy the deep region simultaneously (36 presentations per mixed profile). Dynamic predeadline and repair-aware budgets preserve stable 30/25 FPS under load; logic/audio remain native. Two full independent campaigns, 9 ROMs and 10 traces byte-identical; minimum NTSC predeadline margin 1.041 ms. Conservative front-page geometry limits remain.

PERF-25: provisional exact-byte publication deferring one draw before its first scan, dynamic boundary 112 and late admission at SAT split. 78 dual-mid and 76 provisional presentations per mixed route, 48 dual-deep, all 16 X residues and both individual full Y ranges. SAT publication interval 3.451 to 2.712 ms (-21.4%); cache budgets use this headroom. Stable 30/25 FPS, zero unintended holds; both complete campaigns reproducible, 9 ROMs and 10 traces. Minimum NTSC predeadline margin 0.631 ms; conservative geometry restrictions and real-hardware qualification remain.

PERF-26: physical-cost admission, post-SAT-split restore and both draws deferred when the raster window permits; 27 dual-draw and 3 geometric cost-qualified batches, 50 cost-budgeted streamer bands per mixed route. Stable 30/25 FPS under load, native logic/audio, no lost splits or unintended holds. New path minimum NTSC deadline margin 1.446 ms; global predeadline margin 0.613 ms. Forced overbudget and missing-plan requests rejected before mutation, followed by recovery. Two full campaigns: 10 ROMs, 11 traces, identical results. Model is measured, not WCET; arbitrary geometry and real hardware remain unqualified.

PERF-27: dynamic spatial-gap fallback across the formerly fixed 104/112 boundary; 30 new gap transactions (both actor identities), 27 dual-deferred and 3 low-heavy per mixed route. Conservative final band forecast and single repair-union recomputation, explicit no-row guard, and legacy repair cap. 30/25 FPS loaded, no lost splits or unintended holds; gap predeadline margin 4.138 ms NTSC/8.436 ms PAL, global 0.612 ms NTSC. 102 cost-budgeted bands; actual/forecast maximum 0.971 vs 0.995 previously. Actual overbudget spatial plan rejected before mutation and resumed. Two complete independent campaigns: 10 ROMs, 11 traces, identical results. Heuristic bounded gap selection, not arbitrary geometry or hardware qualification.

PERF-28: no-gap dual-draw provisional path (21 transactions per mixed route, six physically intersecting directed cases) and immutable command descriptor preparation concurrently with the VDP's 240px HMMM. 297 direct cached submissions, 289 descriptors built with active CE, 51 fully deferred deep batches with complete prefixes. NTSC deep minimum predeadline margin 0.612 to 1.216 ms; global 0.797 ms (+30%). Native cadence, stable 30/25 FPS under load, zero unintended holds/lost splits. Real early overlap reject at 162 and recovery; two independent full campaigns, 10 ROMs and 11 traces identical. Bounded geometry, not arbitrary objects or hardware qualification.

PERF-29: independent immutable streamer and bitmap descriptor queues; 1,575 prepared stream commands and 1,431 cached bitmap submissions per mixed NTSC run (3,006 total vs 297). Matched cached submit gap 0.289210 to 0.218327 ms; fallback grows 0.300545 to 0.327046 ms. Mean streamer band 7.247640 to 7.203800 ms, worst 12.475608 to 12.240662 ms. Global predeadline margin 0.819099 ms NTSC, 4.819886 ms PAL; PAL model ratio 0.993968 remains tight. Stable 30/25 FPS, identical simulation/audio, no lost splits/unintended holds; two complete campaigns, 10 ROMs and 11 traces identical. Next: qualify three bitmap actors with bounded admission, not arbitrary geometry or hardware.

PERF-30: three distinct bitmap actors, identity-independent bounded two-zone raster plan, six-tile repair union and nine-slot bitmap queue. 600 draws of each actor per mixed 1800-tick route, 1,162 publications, 604 transactions and 7,464 NTSC physical commands (vs 5,821 for PERF-29). 30/25 FPS under load, native simulation/audio identical to PERF-29; no missed splits, cache misses, unexpected holds or faults. Normal NTSC early-to-VBlank minimum 0.662375 ms, directed 0.395860 ms; lower predeadline margin 6.497194 ms. Two runs: eight ROMs, nine traces byte-identical. Six invalid bounds/zone cases rejected, missing repair detected, predeadline blanking qualified; 512 ASCII8 resource bytes verified. Restricted geometry (two upper and one deep; two normally strip-aligned), not fully generic arbitrary three-object geometry or integrated game throughput.

PERF-31: dynamic identity-independent three-actor raster fences with 1 or 2 lower actors, 51 distinct fence pairs, 208 exact same-strip restoration unions per mixed route (24-line union coverage), sequential CPU plan cursor. Matched 105 stage-to-plan intervals 1.845874→1.019781 ms (−44.8%). 30/25 FPS under load, native logic/audio identical to PERF-30; 1,162 publications, 604 transactions and 7,244 NTSC physical commands (changed geometry, not a pure speed comparison). No unintended holds, cache misses or raster faults. Minimum NTSC early margin 0.433854 ms normal/0.405918 ms directed, lower deadline 2.749791 ms. Two campaigns: 8 ROMs and 9 traces byte-identical; negative controls and ASCII8 verified. Still bounded geometry, other union heights and hardware/integrated game throughput remain unqualified.

PERF-32: persistent S#2 selector outside IRQ, explicit S#0/S#1 acknowledgement, unrolled VDP command output and direct successor polling. Matched cached successor gaps −8.15% bitmap (2295), −9.18% stream (1086). NTSC minimum early margin 0.433854→0.987835 ms, seam-edge 0.405918→0.774121 ms; stable 30/25 FPS, identical native input/logic/audio, no unintended holds. All 34 exact restoration height×zone combinations (16..32 rows), 85 merged commands in directed fixture, 81 raster captures. New R15 negative control detected before submission at tick 80. Two independent campaigns: 10 ROMs, 11 traces, identical results. Two lower height/order combinations still absent; geometry bounded, shorter OUTI intervals and integrated throughput unqualified on hardware.

PERF-33: independent logical bitmap cut (112/120) versus fixed physical SAT seam 112. Guarded upper Y=89..104 crossing qualified on aligned single-upper/two-lower route; 21 late-early transactions at 112/120, minimum margins 1.349613/1.609422 ms, 49 captures. Combined 66/66 exact union height×zone×order classes. Guard rejection at tick 208 with individually legal but incompatible footprints. Stable 30/25 FPS, identical native input/logic/audio, no unintended holds; normal NTSC early margin 0.786692 ms (down from 0.987835), unchanged 7212 physical commands. Two campaigns: 11 ROMs and 12 traces byte-identical. Bounded geometry, no arbitrary producer or hardware/integrated game claim.

PERF-34: immutable 16x20 transparent pair composition (two Y orders, identities 0/1) replaces two 16x16 LMMM commands with one; 320 VRAM bytes, 37.5% fewer nominal draw pixels for qualified pairs. Directed 58 composite draws, 16 simultaneous SAT seam crossings with minimum 1.022197 ms early margin. Actual counterfactual rejects all 16 without mutation, resumes at tick 113. Stable 30/25 FPS, identical native input/logic/audio, no unintended holds; normal NTSC early margin 0.786692→0.747581 ms, unchanged 7212 physical commands. Two complete runs: 12 ROMs, 13 TSVs byte-identical. Restricted pair geometry, stale receipts require a qualified transition; no integrated game or hardware claim.

PERF-35: independent offscreen write admission vs logical partition for stale crossing receipts. The old/new geometric guard remains unchanged; only an invisible reserved destination with stale seam footprints and new upper bounds <=104 can advance the early comparator to 64 (logical cut 120). Short-transition tick 146 succeeds at cost 124, minimum margin 2.448356 ms NTSC/ASCII8, 2.413435 ms PAL; 182 vs 167 publications, all 15 formerly rejected requests recovered. Visible-page injection still rejected at 112 and resumed at 115; pair-disabled control still rejects 16. Normal NTSC early margin 0.747581→0.740597 ms, edge minimum 0.630248 ms, unchanged physical command totals; 30/25 FPS and identical native input/logic/audio. Two campaigns: 16 ROMs, 18 traces byte-identical. Restricted geometry, not hardware or integrated game throughput.

PERF-36: complete guarded offscreen composition before publication (cost mode 7), with original split admission, edge fences and combined early cost <=208. 37 full transactions per mixed run (36 clean, one dirty cleanup), plus dirty drawn pair in directed route. 604→567 lower pre-scan phases; minimum full completion margin 0.721041 ms NTSC/0.719645 ms PAL/ASCII8. Matched 37 NTSC publication-to-band gaps 5.003437→1.170925 ms, streamer rows 264→423 across these odd ticks. Same-source disabled control proves six deferred transactions. 30/25 FPS, identical native logic/audio, no unintended holds; NTSC commands 7212→7147, PAL 6673→6692 (band grouping), PAL global early margin 2.147480→0.891175 ms. Two campaigns: 17 ROMs and 19 TSVs byte-identical. Not a hardware or integrated game throughput claim.

PERF-37: global restore-before-draw for conflicting old/new offscreen receipts (mode 8). Directed tick 146 succeeds on NTSC/PAL/ASCII8, 160 nominal lines, 2.458692 ms completion margin; disabled control safely rejects and recovers at 149; wrong zone order corrupts 92 pixels (50 bytes). Prior cadence 30/25 FPS, identical native route and logical command counts, no unintended holds; mixed NTSC minimum early margin 0.707073→0.623264 ms. Two campaigns: 21 ROMs, 24 TSVs byte-identical. Restricted synthetic geometry; no physical-hardware or complete game throughput claim.

PERF-38: advance clean high-seam offscreen compositions to comparator 32 only after original geometry passes, with a clear receipt and enabled overlay. Directed pair/revisit tick 96 (108 lines, 5.148978 ms), middle tick 272 (144 lines, 2.968534 ms). NTSC publication-to-band latency 3.635378→0.943416 ms (10→12 rows), middle 6.252471→0.943416 ms (7→12 rows). Same-source disabled traces identical to PERF-37; 123 identical captures; one-shot three-draw no-pair test exact pixels and native signature. All three long mixed traces unchanged bit for bit; 30/25 FPS, no unintended holds. Two campaigns: 23 ROMs, 26 TSVs byte-identical. Restricted synthetic geometry; no physical-hardware or complete game throughput claim.

See each README, summary and validation transcript. These are isolated emulator measurements, not integrated game performance or real-hardware qualification. Generated ROMs, fixture data and full traces are intentionally excluded; scripts regenerate them.
