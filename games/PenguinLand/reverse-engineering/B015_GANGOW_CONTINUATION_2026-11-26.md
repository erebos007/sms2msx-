# B015 Gangow continuation 273E
OWNER: B
STATUS: STATIC_OPCODE_INSPECTED
BASE_SHA: a63ed49d765158c0ee3425dd14dc7d8e40f32699
DEPENDENCIES: B015 timed states; ROM SHA256 4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310.
TESTS_EXECUTED: local ROM SHA256 and existing B015 verifier PASS (10 signatures, 50 round entries, 777 placements, 8 boundary vectors). Direct byte inspection 273E–289B. No new execution vectors or emulator.
EVIDENCE:
273E dispatch +30==0 ->2748 else279F. Both call 1B07 then 1B1B. 288C takes signed offsets B=X,C=Y, adds modulo 256 to integer coordinates +08/+06 respectively, calls 074B, AND E0.
2748: probe (-9,-1), if nonzero goto2766; probe(-9,+1), return if nonzero; A=(C446-1) mod256, compare actor Y, return if A>=Y. 2766: probe(+12,-1), if nonzero goto2778; probe(+12,+1), if nonzero goto277E; otherwise call277E then JP283B. 2778 is second probe entry (see correction below).
279F symmetric: probe(+8,-1), if nonzero goto27BD; probe(+8,+1), return if nonzero; A=(C446-1) mod256, return if A>=Y. 27BD probe(-12,-1), if nonzero goto27CF; probe(-12,+1), if nonzero goto27D5; otherwise call27D5 then JP283B.
IMPORTANT: BC immediate is little endian; B is high byte, C low byte. Branch destinations 2766/2778 and 27BD/27CF must be interpreted at instruction boundaries: 2766 and 27BD begin the opposite-side probe; 2778 and 27CF begin CALL direction initializer followed by JP283B. Thus opposite first probe nonzero -> initializer + state2; opposite first zero and second nonzero -> initializer only; both zero -> initializer + state2. Preserve asymmetric offsets -9/+8 and +12/-12.
277E sets +30=1,+32=0,+33=0,+3A=10h, then278E sets Vx=0080 descriptor2C7B. 27D5 sets +30=0,+32=0,+33=0,+3A=10h, then27E5 sets Vx=FF80 descriptor2C73.
27F6: compare player X C408 with actor +08 unsigned; player X<actor X -> direction0,Vx=FF00,descriptor2C73; otherwise direction1,Vx=0100,descriptor2C7B. Set +32=1,+33=40h.
2875: probe(-5,+1), if nonzero return1; probe(+4,+1), if nonzero return1; else return0.
NEXT_ACTION: A translate 273E same-service continuation, preserving calls and branch order. B complete 26FE and 074B dependencies. LAST_UPDATE_UTC: 2026-11-26. HEAD_SHA: issue notification.
