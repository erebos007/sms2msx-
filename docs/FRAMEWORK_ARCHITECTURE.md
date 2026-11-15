# SMS2MSX framework architecture and extraction principles

## Mission

SMS2MSX is a reusable framework for porting Sega Master System games to MSX2. Penguin Land is the first real-world pilot and validation workload, not the architectural template that every future game must imitate.

The project has two simultaneous deliverables:

1. A faithful MSX2 port of each selected game.
2. A reusable framework that reduces the effort and risk of subsequent SMS-to-MSX2 ports.

Every investigation of Penguin Land should be evaluated against both deliverables.

## Architectural separation

Keep three layers explicit:

### 1. Game module / adapter

Owns facts and behavior specific to one game:
- game state machines and actor semantics;
- game-specific physics, collision rules and camera behavior;
- level maps, tile/character data, sprite definitions and animation scripts;
- original-ROM addresses, RAM layouts and extracted data;
- game-specific timing quirks and compatibility workarounds.

A game adapter may use framework services, but framework code must not acquire Penguin Land-specific assumptions.

### 2. SMS2MSX shared core

Owns reusable services and contracts, only when supported by more than one concrete requirement or by a clearly generic hardware/software abstraction:
- SMS memory map and cartridge banking models;
- input abstraction and controller sampling;
- frame scheduling, interrupt and timing services;
- generic tile, sprite, palette and animation management;
- collision/map-query primitives where their semantics can be parameterized;
- audio event/PSG abstraction;
- abstract video operations, command scheduling and resource management;
- diagnostics, profiling, trace capture and conformance tests.

Do not prematurely generalize a game-specific behavior. First document its observable contract, then decide whether it belongs in the adapter, core, or backend.

### 3. MSX2 hardware backend

Owns target-specific implementation:
- V9938 register/port access and VRAM banking;
- SCREEN mode constraints and address mapping;
- VDP command engine (including HMMM) and synchronization;
- MSX2 interrupt integration and machine-specific startup;
- capability detection or explicit machine profiles.

Keep CPU-stream and VDP-command rendering paths independent where their performance or correctness characteristics differ. The primary target remains MSX2 with 128 KiB VRAM; 64 KiB VRAM compatibility must not degrade the primary target.

## Evidence-to-abstraction workflow

For each behavior discovered in a source game:

1. **Observe:** capture video, frame timing, inputs, visible output and repeatable scenarios.
2. **Recover:** identify relevant ROM routines, RAM variables, state transitions, graphics and hardware accesses.
3. **Specify:** write a behavior contract independent of the implementation (inputs, state, outputs, timing, invariants and edge cases).
4. **Classify:** assign responsibility to game adapter, shared core, or MSX2 backend.
5. **Implement:** preserve a game-specific reference path first; extract a generic service only when the boundary is understood.
6. **Validate:** compare against the original game using deterministic scenarios and measurable tolerances.
7. **Generalize:** add a second use case or a synthetic conformance test before declaring an abstraction reusable.

Record facts, hypotheses, inferences and unresolved questions separately. Never convert an unverified Penguin Land hypothesis into a framework requirement.

## Current case study: Penguin Land projection bar

The egg and its projection bar are a concrete example of why the separation matters.

Observed visual contract:
- during ordinary egg movement, egg-to-bar vertical separation remains approximately constant;
- during a fall, that separation changes;
- after landing, the bar moves vertically to restore the usual separation.

This behavior is game-specific until proven otherwise. The implementation may use a sprite, SAT entry, tile/VDP overlay, transient render effect, or another mechanism; this is not established yet.

Investigation must produce two outputs:
- **Penguin Land adapter specification:** exact state transitions, motion law, blink cadence, coordinate relationship and landing behavior;
- **framework assessment:** whether the underlying mechanism reveals a reusable primitive such as a state-driven indicator, independently animated overlay, projected-position marker, or generic sprite/effect scheduler.

Do not implement a generic "landing projection" feature merely because this one game has a bar. First recover the actual behavior and then identify the smallest reusable primitive, if one exists.

## Framework quality gates

A component is not considered part of the shared framework solely because it was useful for Penguin Land. Before promoting it:
- its API must not expose Penguin Land RAM addresses, actor IDs, tile IDs or state numbers;
- game-specific policy must be supplied through data, callbacks or an adapter;
- timing and resource costs must be measurable on the MSX2/V9938 target;
- it must have a deterministic test or a documented conformance scenario;
- its limitations and hardware assumptions must be explicit.

## Long-term success criteria

The framework should make a second and third SMS game cheaper to port by reusing stable infrastructure while allowing very different game architectures and rendering strategies. The goal is not a universal emulator of the Master System, nor a one-size-fits-all game engine: it is a practical porting framework that preserves each game's behavior while exploiting MSX2 hardware effectively.
