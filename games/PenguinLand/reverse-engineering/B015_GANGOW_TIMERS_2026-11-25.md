# B015 Gangow timed states and helper validation
OWNER: B
STATUS: PARTIAL_STATIC_PASS
BASE_SHA: 3fe0a24d66d63f5477030ce16f061bd142e58af8
DEPENDENCIES: B015 previous contracts; original ROM SHA256 4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310.
TESTS_EXECUTED: original ROM hash and existing verifier 10 signatures, 8 boundary models, 50 rounds/777 placements PASS; 5 movement and 5 animation model vectors PASS locally. Direct opcode inspection 1AF3–1B37, 2AB9–2B00, 2827–2874, 2929–2957. No emulator execution.
EVIDENCE: 1AF3 adds little-endian +0D/0E to +05/06; 1B07 adds +0F/10 to +07/08; modulo 65536. 1B1B increments +0C modulo 256, returns if unsigned less than +0A; otherwise clears +0C, increments +0B, returns if less than +09, otherwise clears +0B. Movement vectors from previous addendum all pass. Animation vectors (B,C,limit9,limitA)->(B,C): (0,0,2,8)->(0,1); (0,7,2,8)->(1,0); (1,7,2,8)->(0,0); (255,255,2,8)->(255,0); (0,0,0,0)->(0,0).
## Gangow
State 1 at 2827: DEC +33; if NZ jump 273E; otherwise clear +32 and branch on +30 (zero 27E5, nonzero 278E).
Entry 283B: clear +0B/+0C; limits +09=2,+0A=8; descriptor 2C83; +32=2,+33=40h. State 2 at 285C: animate, DEC +33, return if NZ; otherwise +33=20h,+32=0; branch +30 zero 27E5 else 278E.
State 4 at 2929: DEC +0C; return NZ; otherwise descriptor 2C8B, counters zero, limits 4/10h, +35=60h,+32=5. State 5 at 294E: animate, DEC +35, return NZ; otherwise JP 283B. Countdown zero initially wraps to FF; do not saturate. These are handler service counts, not frames. State semantics and entry guards remain to be mapped; do not label as attack or idle without proof.
NEXT_ACTION: inspect 26FE state0 branches and 288C terrain helper; natural P0 replay remains open. LAST_UPDATE_UTC: 2026-11-25 (date precision). HEAD_SHA: companion issue notification.
