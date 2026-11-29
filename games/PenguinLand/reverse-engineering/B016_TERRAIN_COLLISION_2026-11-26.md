 # B016 terrain and collision
OWNER: B
STATUS: STATIC_OPCODE_VERIFIED
BASE_SHA: 0585e3deef2bc3d63793e5d963880dfda967ba09
DEPENDENCIES: original ROM SHA256 4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310.
TESTS_EXECUTED: existing local verify_b015.py PASS 10 signatures, 50 rounds, 777 placements, 8 boundary vectors. New raw opcode inspection 074B–078D, 04F9–0503, 0B8C–0B99, 0C88–0CBE. No new dynamic tests.

0766: A=scroll C15B + C; if carry or A>=E0 add20 modulo256; mask F8, multiply by8 using three RL D/ADD A,A pairs (actual order ADD A,A then RL D). Add to HL=3800; add ((B & F8)>>2). Nominal scroll/Y 0..223 gives 3800+64*((Y+scroll)%224/8 integer)+2*(X/8 integer). Preserve exact single reduction for out-of-domain inputs. 074B calls0766, copies HL to DE and increments DE, calls04F9, masks F0; if E0 store C2A6, return E0 if C19C zero else zero. 04F9 writes L then H to BF, PUSH/POP AF delay, reads BE. Note actual 074B increments DE not HL: 04F9 uses HL, so do not assume second byte read; DE side effect retained. This corrects any interpretation of INC DE as VRAM address increment.

0B8C calls0C92 then0C88; RET NC; calls0CA9 then0C88; RET. 0C92 forms H=IY+06 plus signed offset IY+11, L=IY+06 plus IY+12; D/E similarly IX. 0CA9 uses +08 and +13/+14. All sums modulo256. 0C88 carry iff H<D ? L>=D : H<E. Preserve asymmetric endpoints and unsigned compare. No conventional symmetric AABB substitution.
NEXT_ACTION: A reuse exact terrain and collision contracts; B inspect OnEgg and Force Field source. LAST_UPDATE_UTC: 2026-11-26. HEAD_SHA: issue notification.
