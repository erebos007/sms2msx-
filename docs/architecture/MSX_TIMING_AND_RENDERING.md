# Timing and rendering for SMS2MSX ports

Keep the source game's simulation clock separate from the MSX page flip.
Establish source cadence with a counter in the original game and a
movement on a flat stretch. Record simulated time and wall time in
separate columns. An emulator can report a 60 Hz core while its window
runs the core at 30 Hz when it loses focus.

## Simulation

- Use a monotonic VBlank count to pace the native simulation. If the
  program polls S#0 and clears the interrupt before the BIOS runs, do
  not use BIOS JIFFY as a count of the same edges.
- When a tick is due, run movement, collision, actor state, timers and
  terrain commits even if its image is skipped. Skip presentation as
  a group. Keep only a bounded catch-up backlog and bound consecutive
  skipped images.
- Verify source time and position separately. Character animation can
  be tied to distance, pose timers or events. Compare its visible
  changes independently of the logic tick count.
- Test 50 Hz and 60 Hz with the intended source region, and check the
  actual emulator settings and foreground/background behavior. Keep the
  same ROM hash and start checkpoint when comparing different runs.

## Renderer

- Preserve source sprite coordinates and opacity in the asset converter.
  Apply palette and per-line constraints to colors.
- Keep terrain mutations independent of the page flip. Commit them
  even on skipped images. Use R#23 for the V9938 vertical ring and test
  the newly visible scanline at row boundaries and after wrap.
- In SCREEN 5, use a clean background and hidden display pages. Begin
  HMMM restoration before CPU simulation. Launch LMMM transparent
  composition before sprite preparation when terrain dependencies
  permit. Protect the visible SAT and its pattern references.
- Distinguish CPU work, transfer submission, VDP completion and
  publication. Measure missed first VBlanks over a real route as well
  as a short idle or movement fixture. Record the peaks alongside
  medians and verify new timings on hardware before using them as
  hardware limits.

## Validation

Retain a deterministic input replay and expose lightweight diagnostics
for ticks, presentations, pending terrain and terminal state. Include
startup, camera scrolling, collisions, last life and restart. For a
game that appears frozen, check the program counter, round state and
lives before changing the timing loop.

Penguin Land is the reference implementation and measurement fixture.
See [the video report](../reports/PENGUINLAND_VIDEO_OUTPUTS.md).

## Sound

Capture PSG writes from the source driver with their update indices.
For a tonal SN76489 channel, derive the AY period from the two input
clocks and their divisors. With the NTSC SMS and MSX clocks used by
Penguin Land, the SN tone period can be copied to the AY period.
Convert attenuation to an AY volume and verify the resulting envelope.
Reserve a channel and preserve the AY mixer bits for the other channels
and the joystick I/O. Run sound updates on simulation ticks, including
ticks whose image is skipped. Validate the PSG registers and a WAV
recording, and measure CPU cost with the effect active.
