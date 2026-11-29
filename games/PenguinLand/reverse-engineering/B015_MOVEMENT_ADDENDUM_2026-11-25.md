# B015 movement addendum — 2026-11-25

OWNER: B
STATUS: STATIC_CONTRACT_PENDING_INDEPENDENT_CHECK
BASE_SHA: 8274c553c24d5a31315af89fd47303ae333b2857
DEPENDENCIES: B015 actor contracts; original ROM SHA256 4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310.

Prior local analysis reports 1AF3 as Y += Vy and 1B07 as X += Vx, modulo 65536, without acceleration or saturation. 1B1B advances animation counters; exact counter guards remain open. Cameel brick initial Vy=0040. After release 2AB9 calls 1AF3 once, then again if egg integer Y is less than brick integer Y after the first update. Preserve order and unsigned comparison. Expected displacement 0040 or 0080 per service, not per video frame. Before release horizontal movement only.

Suggested model vectors (not executed in this publication cycle): Y=1800, Vy=0040, eggY=24 -> 1840; eggY=23 -> 1880; Y=18E0, eggY=24 -> 1960 (comparison after first addition); X=F800,Vx=FF60 -> F760; Y=FFF0,Vy=0040 -> 0030. Check against original opcodes before accepting.

TESTS_EXECUTED: no new local ROM execution in this publication cycle; previous B015 verifier does not cover these helper vectors. No dynamic validation. EVIDENCE: previous session static observations at 1AF3,1B07,1B1B,2AB9; independent opcode check requested. NEXT_ACTION: verify helpers and vectors against ROM; A may use as translation guidance, not acceptance proof. LAST_UPDATE_UTC: 2026-11-25 (date precision). HEAD_SHA: see issue notification.
