# B015 — Incremental actor contracts (2026-11-25)

OWNER: B
STATUS: PARTIAL_STATIC_PASS
BASE_SHA: 8ace056d3611ac53b2c9b571bb992aaf3c671564
DEPENDENCIES: original SMS ROM SHA256 4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310; B005/B013/B014.
TESTS_EXECUTED: local Python verifier: 10 ROM signatures, 8 modeled boundary vectors, 50 round entries, 777 placements PASS. Not Z80 execution.
EVIDENCE: ROM offsets below, bank 0 unless noted.
NEXT_ACTION: A can translate known actor routines now; B completes helper dependencies and natural wall-jump oracle.
LAST_UPDATE_UTC: 2026-11-25 (date precision).

## Cameel and brick
29E7: if egg velocity C44F:C450 nonzero or C741 nonzero, reset C181:C182 to 0800 (2A7A). Otherwise decrement timer and spawn at zero. Slots C740 and C780, states 34/35, +02=1, X=248, Y=16/24, Vx FF60 (signed 8.8), descriptors 2C97/2C9F. Cameel +09=04,+0A=0C; brick +0D=40,+0E=00,+11=FC,+12=04,+13=FE,+14=04. Both +30=0. C775 snapshots egg X C448 at spawn.
2A81: cull X<8 or Y>=192; call 1B1B then 1B07. If C770 nonzero return. Otherwise H=X,L=X+4,D=C775-4,E=C775+4 (uint8). 0C88 returns carry iff H<D ? L>=D : H<E (unsigned, asymmetric endpoints, wrap preserved). On carry set C770=C7B0=1.
2AB9: first collision with player via 0B8C, carry culls brick; then same X/Y cull. If C7B0 zero tail-call 1B07. Otherwise call 1AF3, call it again if egg Y C446 < brick Y+06. Complement C7B4; if nonzero return. Otherwise test egg collision via 0B8C; carry sets C110=80. Preserve call order; helper internals not specified here. No dynamic equivalence claim.

## Gangow
268B: return if +31 nonzero; cull Y==0 or Y>=200. Call 2875; zero branches 26DE (call 1AF3 then egg collision, carry sets C110=80). Otherwise decrement +3A if nonzero, call 29D7,29A2; return if NZ; call 289C,2958; align integer Y with F0 mask; dispatch +32: 0->26FE,1->2827,2->285C,3->26EF,4->2929,5->294E. Other values return. 277E/27D5 set +30=1/0, +32=0,+33=0,+3A=10h,Vx=0080/FF80. B005 already covers rock impact and 200-point death. Do not infer missing substate behavior from labels. Translate helpers before claiming full equivalence.

## Level placements
Bank 2 mapped 8000-BFFF: pointer table A7FE+2*round, count A863+round, round 1..50, three-byte records, third byte state. Counts 36:68,37:101,38:70,39:61,3A:252,3B:225. Total 777. Coordinate semantics and effects remain open.

## Limits
No emulator replay or MSX2 build performed in this delivery. P0 natural wall-jump remains open; this actor contract does not block direct source translation. No runtime changes, no ROM or private fixture publication. HEAD_SHA recorded by companion issue notification.
