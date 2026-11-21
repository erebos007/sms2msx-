# H03 — Correct 0744h / 07A6h terrain-probe semantics (2026-11-21)

Agent B | Issue #3 P0 / Issue #4 P0 | STATIC CORRECTION; collision truth table NOT established.

## Provenance and contradiction
Original ROM (historically verified): 131072 bytes, SHA-256 4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310. This pass re-examined checked-in byte signatures in tools/re/penguinland/verify_terrain_static.py and CAMEEL_COORDINATE_GATE_07A6_2026-11-19.md; original private ROM is absent locally. Neither a new original-ROM validation nor a new SMS emulator run is claimed.

The November 19 07A6 and 0828 coordinate reports claim that 0744h merely returns clamp_C0(Y), and that C281/C282 are two equal Y clamps whose OR&E0 tests Y=20h..BFh. This is incompatible with the complete 0744h signature, and is incorrect for Y<C0h.

## Exact byte-derived control flow
At 0744: 79 FE C0 38 02 AF C9 CD 66 07 54 5D 13 CD F9 04 E6 F0 FE E0 C0 32 A6 C2 3A 9C C1 B7 3A A6 C2 C8 AF C9.

- 0744 LD A,C ; 0745 CP C0h ; 0747 JR C,+2 -> 074Bh (PC after JR displacement is 0749h).
- Only if unsigned C>=C0h: 0749 XOR A; 074A RET => 00h.
- If unsigned C<C0h: 074B CALL 0766h (scroll-aware name-table address), 0750 INC DE (high byte), 0751 CALL 04F9h (VDP data), 0754 AND F0h.
- 0756 CP E0h; 0758 RET NZ. For E0h, 0759 stores C2A6=E0h, and 075C..0765 returns E0h if C19C=0 or 00h otherwise.
- Direct 07A6h input B=X C=Y: 07A6..07AA computes B=X-5, calls 0744 and saves sample in C281; 07B3..07B7 computes B=X+5, calls 0744 and saves C282. C283 is the HL of the first query. Return B=X+5, C unchanged; A=C281 OR C282.

## Correct model and discriminating tests
terrain_query(x,y): if y>=0xC0 return 0; a=VDP_READ(name_addr_0766(x,y,scroll)+1)&0xF0; if a==0xE0 then C2A6=0xE0 and if C19C!=0 return 0; return a.
probe_07A6(X,Y): C281=terrain_query(X-5,Y); C282=terrain_query(X+5,Y); return C281|C282 (8-bit arithmetic).

Thus the predicate at 0D44, (C281|C282)&E0h, is a combined TERRAIN-ATTRIBUTE test, not a generic Y-range gate. Two samples may differ; actor state and mutable name table matter. 07CB/07E5 also use 0744 and their previously documented arithmetic-only clamp interpretation requires correction.

Static control-flow test vectors: Y=00h and BFh enter the VDP read path (return class not known); Y=C0h and FFh return zero immediately. For Y<C0h with observed E0h, C2A6 records E0h regardless of C19C suppression of the returned class.

## Follow-up protocol / acceptance
1. On private hash-gated ROM check 0744..0765, 07A6..07C2 and both call-site signatures using existing scripts. No source ROM may be committed.
2. In SMS emulator break at 07AA/07B7/0D52/1547 and watch writes C281/C282/C2A2/C2A3/C2A6. Capture frame/input, B/C/HL/IY, C19C, VRAM name words, C400/C440 8.8 actor state and next frames. A mixed-class X-5/X+5 contact falsifies the old duplicate-Y model.
3. For C0 path follow 1547 -> C2A2/C2A3 -> 3528/353B/3581; compare full name words and actor motion frame-by-frame. A graphical animation does not prove terrain mutation.
4. Supply three actual Level01 contact vectors (floor, side, special) and actor/state predicates before replacing temporary MSX2 solidity logic.

Confidence HIGH for static control flow of existing signature; MEDIUM for naming these actor contact probes; UNKNOWN for solid/passable classifications, timing, and brick destruction. No new ROM execution, emulator, build, or GitHub Actions performed.

Coordinator: historical 07A6 clamp-only claims are withdrawn for Y<C0; A should use VDP class samples at X±5 rather than a Y-range shortcut. P0 collision and brick behavior are still unverified dynamically.