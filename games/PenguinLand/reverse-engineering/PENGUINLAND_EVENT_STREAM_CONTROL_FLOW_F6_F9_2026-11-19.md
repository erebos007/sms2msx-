# Penguin Land — event-stream control flow F6–F9 and runtime loop validation

Date: 2026-11-19  
Repository: erebos007/sms2msx-, branch main  
Verified remote HEAD: b7011565325ed593dc673002fb3445c29f9b31fd  
ROM: Penguin Land (USA, Europe).sms, 131072 bytes  
ROM SHA-256: 4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310

## Executive result

The live event stream is a small control-flow bytecode, not a linear list of independent commands. Dispatcher slots F6h–F9h implement an unconditional jump, a counted loop, a subroutine call and a subroutine return.

The F7h loop semantics are confirmed by single-stepping two live instances:
- A DDADh F7h instance entered with its selected counter already at 1; it decremented to zero and fell through, skipping the inline count and target.
- A DD2Dh F7h instance entered with its selected counter at zero; it loaded the inline count 3, decremented to 2, and branched to the embedded target 4DF2h.

The FEh handler at 569Ah was not reached during a 900-frame active-gameplay observation with an execution breakpoint installed. The live global gate byte DD01h was zero in the captured gameplay snapshot. The next useful work is to map the active scripts' F6–F9 control-flow graph and identify the runtime writer/state transition that enables DD01h, rather than extending blind idle waits.

## 1. Provenance and runtime setup

- Gearsystem 3.9.25, Linux x86-64, headless MCP stdio.
- SDL3 dependencies were supplied as Debian 13 packages and extracted to a temporary library prefix; they were not installed system-wide.
- ROM loaded without patching.
- The uploaded repository ZIP has no .git directory. Its content matches remote main HEAD b7011565325ed593dc673002fb3445c29f9b31fd, verified through the GitHub repository commit listing.
- No GitHub Actions run was started.

## 2. Dispatcher table

The dispatcher at 5649h subtracts F0h, doubles the resulting index and reads a handler pointer from the table at 5663h. Relevant entries:

| Event byte | Table slot | Handler | Interpretation |
|---|---:|---:|---|
| F6h | 6 | 5733h | Load a 16-bit target from (DE) and transfer control |
| F7h | 7 | 5846h | Counted loop using an IX-relative counter |
| F8h | 8 | 5818h | Push a return cursor and transfer to a 16-bit target |
| F9h | 9 | 5833h | Pop a return cursor |
| FEh | 14 | 569Ah | Conditional runtime selector gate |

The common dispatcher continuation at 565Fh increments DE and jumps back to the event parser at 5575h. The special DDADh parser path uses its own continuation at 53E8h, which also increments DE before returning to 53C4h.

## 3. F7h — counted loop (runtime-confirmed)

Handler 5846h:

~~~z80
5846  LD A,(DE)
5847  INC DE
5848  ADD A,16h
584A  LD C,A
584B  LD B,00h
584D  PUSH IX
584F  POP HL
5850  ADD HL,BC
5851  LD A,(HL)
5852  OR A
5853  JR NZ,5857
5855  LD A,(DE)
5856  LD (HL),A
5857  INC DE
5858  DEC (HL)
5859  JP NZ,5733
585C  INC DE
585D  RET
~~~

The selected counter address is IX + 16h + the command parameter. A zero counter is initialized from the inline count byte. The handler decrements it; if nonzero, it loads the following little-endian target through helper 5733h. If zero, it skips the target word and falls through.

Helper 5733h exchanges DE/HL, reads a little-endian word from the stream into DE, decrements DE, and returns. The dispatcher continuation increments DE, so execution resumes exactly at the target.

### 3.1 DDADh loop exit observed

- Event at 5BABh: F7 00 02 A6 5B.
- Entry: IX=DDADh, DE=5BACh.
- Selector 00h selects counter IX+16h = DDC3h.
- The live counter was 01h. The handler skipped initialization from the inline 02h, decremented the counter to 00h, did not branch to 5733h, skipped the two-byte target, and returned through the DDADh continuation.
- The next parser cursor was 5BB0h.

### 3.2 DD2Dh loop iteration observed

- Gearsystem stopped at PC=5846h, IX=DD2Dh, DE=4DFCh.
- ROM bytes at 4DFBh: F7 00 03 F2 4D.
- Selector 00h selects counter IX+16h = DD43h, initially zero.
- The handler loaded count 03h; after DEC (HL), flags were F=02h (NZ), so the branch was taken.
- At 5733h entry: DE=4DFEh, HL=DD43h. The helper read target 4DF2h from bytes F2 4D, decremented DE to 4DF1h and returned.
- The shared continuation at 565Fh increments DE to 4DF2h and resumes the stream there.

Both F7h paths are therefore confirmed by live Z80 execution.

## 4. F6h, F8h and F9h — static handler interpretation

These interpretations follow from the dispatcher table and handler instruction bytes; unlike F7h, their bodies were not single-stepped in this sequence.

- F6h → 5733h: unconditional 16-bit stream jump. The helper reads a little-endian target from (DE), returns target−1, and relies on the dispatcher continuation's INC DE.
- F8h → 5818h: stream subroutine call. It reads a little-endian target word, decrements the record stack pointer at IX+09h twice, stores the return cursor in the record's stack area, loads the target into DE and returns target−1 for the common continuation.
- F9h → 5833h: stream subroutine return. It reads a saved cursor from the record stack area addressed by IX+09h, increments that stack pointer twice and returns the cursor for the common continuation.

This is consistent with a per-record downward-growing two-byte return stack and per-counter loop state. Stack-boundary conditions and malformed-stream behavior have not been tested.

## 5. Active pool and FEh observation

A runtime snapshot of the DD00!=0 nine-record service pool showed active records at DD0Dh, DD2Dh, DD4Dh, DD6Dh, DD8Dh and DDADh. Their stream cursors were respectively 4BE5h, 4C91h, 4D16h, 4BE5h, 4BE5h and 5B9Ch. The remaining slots DDCDh, DDEDh and DE0Dh were cleared in that snapshot.

Global bytes DD00h..DD03h were 01 00 80 00:
- DD00=01h
- DD01=00h
- DD02=80h
- DD03=00h

An execution breakpoint at 569Ah remained installed through a 900-frame active-gameplay interval and was not hit. No FEh dispatch was observed in that interval. Since the gate itself is entered by the dispatcher before testing DD01h, the zero gate byte does not explain the absence of a breakpoint hit; it only means a future FEh would return without selecting a new template.

A bounded raw-byte scan found no FEh in 4B00h..4DFFh or 5B00h..5CFFh. This is not proof that no FEh exists in other streams or dynamically selected regions. Do not treat unrelated raw-ROM FEh bytes as runtime evidence.

## 6. Conclusions and confidence

**High confidence — direct runtime evidence**
- F7h is a counted loop with a counter selected by IX+16h+parameter.
- A zero counter is initialized from the inline count, decremented, and branches to the embedded target while nonzero.
- A counter reaching zero skips the target and falls through.
- Both branch and exit paths were observed in Gearsystem.

**High confidence — direct code/table interpretation**
- F6h dispatches to the shared 16-bit target loader.
- F8h and F9h manipulate a per-record two-byte return stack at an IX-relative location controlled by IX+09h.
- The F6h–F9h family is a bytecode control-flow layer; a linear scan is insufficient to reconstruct reachable commands.

**Open**
- F8h/F9h stack behavior has not yet been single-stepped.
- No FEh event has been observed in the active gameplay stream.
- DD01h's writer and the condition that enables the FEh selector gate remain unresolved.
- The nine-record DD0Dh pool and six-record DD4Dh pool remain distinct; do not merge their state.

## 7. Next investigation

1. Map F6h/F7h/F8h/F9h targets and return-stack evolution for the active DD0Dh pool without repeating the 900-frame idle baseline.
2. Trace candidate writers of DD01h, including indexed/computed stores; the existing negative scan only excludes direct absolute store forms.
3. Identify a scenario that changes DD01h or activates a stream containing FEh, then retain the 569Ah execution breakpoint.
4. Single-step one F8h/F9h pair if the control-flow graph alone does not establish the return-stack convention.

## Reproduction hashes

- ROM SHA-256: 4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310.
- Gearsystem executable SHA-256: f68cfbcf75d34be8ec7b4cdedbb91e510ba7666be8b82aa5aff5cd53a9b9f1b3.
- SDL3 dependency package hashes are recorded in DDAD_CURSOR_INITIALIZATION_2026-11-19.md.
