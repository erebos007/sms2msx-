#!/usr/bin/env python3
"""Verify the Penguin Land Cameel anti-idle timer in the original ROM.

Byte-level static check for the USA/Europe 128 KiB ROM used by Gearsystem probes.
It does not execute the game or prove call frequency; dynamic cadence is checked
against existing Gearsystem report.json artifacts.
"""
from __future__ import annotations
import argparse, hashlib, json
from pathlib import Path
from typing import Any

EXPECTED_SHA256 = "4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310"
TIMER_ROUTINE = bytes.fromhex(
    "2A 81 C1 3A 50 C4 4F 3A 4F C4 B1 C2 7A 2A "
    "3A 41 C7 B7 C2 7A 2A 2B 22 81 C1 7C B5 C0"
)
CAMEEL_INIT = bytes.fromhex(
    "FD 21 40 C7 FD 36 01 34 FD 36 02 01 FD 36 04 2C "
    "FD 36 03 97 FD 36 06 10 FD 36 08 F8"
)
BRICK_INIT = bytes.fromhex(
    "FD 21 80 C7 FD 36 01 35 FD 36 02 01 FD 36 04 2C "
    "FD 36 03 9F FD 36 06 18 FD 36 08 F8"
)
RELOAD = bytes.fromhex("21 00 08 22 81 C1 C9")
DISPATCH = bytes.fromhex("81 2A B9 2A")
GAME_LOOP_GATE = bytes.fromhex("3A 5A C1 B7 C2 4F 21 CD 1C 0B CD E7 29")
# 026A checks C15A; a nonzero value diverts to 214F and skips the timer call.
GAME_LOOP_CALLSITE = bytes.fromhex("CD E7 29")  # 0274 CALL 29E7 after CALL 0B1C
STARTUP_SCROLL_FLAGS = bytes.fromhex("3E 0C 32 5C C1 3E 01 32 5D C1 32 5A C1 32 10 C1")
# Shared coordinate helper: 07E5 is an interior entry at DEC C, not a routine start.
COORD_HELPER_07CB = bytes.fromhex(
    "FD 5E 00 16 00 21 28 08 19 FD 46 08 FD 4E 06 FD 7E 10 "
    "17 7E 38 02 ED 44 80 47 0D CD 44 07 22 83 C2 32 81 C2 "
    "3E F4 81 4F CD 44 07 32 82 C2 57 3A 81 C2 B2 C9"
)
COORD_HELPER_07E5 = bytes.fromhex(
    "0D CD 44 07 22 83 C2 32 81 C2 3E F4 81 4F CD 44 07 "
    "32 82 C2 57 3A 81 C2 B2 C9"
)
COORD_CLAMP_0744 = bytes.fromhex("79 FE C0 38 02 AF C9")
COORD_CALL_1408 = bytes.fromhex("CD E5 07 E6 E0 28 0F")
COORD_CALL_162B = bytes.fromhex("CD CB 07 E6 E0 C4 D9 0A")
COORD_HELPER_07A6 = bytes.fromhex(
    "3E FB 80 47 CD 44 07 22 83 C2 32 81 C2 3E 0A 80 47 "
    "CD 44 07 32 82 C2 57 3A 81 C2 B2 C9"
)
COORD_HELPER_078E = bytes.fromhex(
    "FD 7E 06 FE C0 D2 C3 07 FD 46 08 FD 4E 06 FD 7E 0E "
    "17 30 04 3E F0 81 4F"
)
COORD_CALL_106E = bytes.fromhex("CD 8E 07 E6 E0 CA 0B 11")
PAIR_INTERACTION_0BEE = bytes.fromhex(
    "FD 7E 12 18 01 AF FD 86 06 FD 86 11 67 6F CD 9D 0C "
    "CD 88 0C 30 13 CD A9 0C CD 88 0C 30 0B DD 36 22 01 "
    "FD 7E 00 DD 77 23 C9 DD 36 22 00 C9"
)
PAIR_COMPARE_0C88 = bytes.fromhex("7C BA 30 04 7D BA 3F C9 BB C9")
PAIR_VERTICAL_BOUNDS_0C9D = bytes.fromhex("DD 7E 06 DD 86 11 57 DD 86 12 5F C9")
PAIR_HORIZONTAL_BOUNDS_0CA9 = bytes.fromhex(
    "FD 7E 08 FD 86 13 67 FD 86 14 6F DD 7E 08 DD 86 13 57 DD 86 14 5F C9"
)
C28C_HORIZONTAL_TRACKER = bytes.fromhex(
    "FD 56 10 FD 5E 0F 2A 8C C2 19 22 8C C2 3A 8D C2 "
    "C6 02 E6 1C 0F 0F 3C FD 77 20 C9"
)
ACTOR_ANIMATION_PHASE_3E56 = bytes.fromhex(
    "FD 34 20 FD 7E 20 FE 0C 38 16 AF FD 77 20 C3 76 3E "
    "FD 35 20 FD 7E 20 FE FF 20 05 3E 0B FD 77 20 87 5F "
    "16 00 21 EE 3E 19 7E 32 46 C6 23 7E 32 48 C6 C9"
)
POINT_RECT_TEST_0C37 = bytes.fromhex("61 69 CD 9D 0C CD 88 0C D0 60 68 CD B4 0C CD 88 0C C9")
POINT_RECT_CALL_1060 = bytes.fromhex(
    "FD 46 08 FD 7E 06 C6 F0 4F CD 37 0C 38 3C CD 8E 07 E6 E0 CA 0B 11"
)
IX23_VDP_READER_5788 = bytes.fromhex("DD 7E 23 66 6F 3A 6E DD CD FF 59")
IX23_VDP_READER_57B1 = bytes.fromhex("DD 7E 23 66 6F 3A 8E DD CD FF 59")
VDP_ADDRESS_HELPER_59FF = bytes.fromhex("4F 7D E6 0F B1 D3 7F 7D E6 F0 B4 0F 0F 0F 0F D3 7F C9")
EVENT_DISPATCH_TABLE_F3 = bytes.fromhex("57 57")
EVENT_DISPATCH_JUMP = bytes.fromhex("D2 49 56")
COORD_CALL_0D44 = bytes.fromhex("FD 46 08 FD 4E 06 CD A6 07")
COORD_CALL_11D2 = bytes.fromhex("CD A6 07 E6 E0 C8")
COORD_CALL_152C = bytes.fromhex("FD 46 08 FD 4E 06 C5 CD A6 07 E6 E0 C1")
COORD_OFFSET_TABLE = bytes.fromhex("FA F7 3E 03 32 FF FF 3A")
COORD_VELOCITY_STOP = bytes.fromhex("AF FD 77 0F FD 77 10 C9")
COORD_CALLS_07CB = [
    (0x0D6C, bytes.fromhex("CD CB 07 E6 E0 28 5E")),
    (0x112B, bytes.fromhex("CD CB 07 E6 E0 28 74")),
    (0x1234, bytes.fromhex("CD CB 07 3A 81 C2 E6 E0 C4 D9 0A")),
    (0x12A7, bytes.fromhex("CD CB 07 E6 E0 20 0D")),
    (0x156B, bytes.fromhex("CD CB 07 E6 E0 28 1E")),
    (0x162B, bytes.fromhex("CD CB 07 E6 E0 C4 D9 0A")),
]
C15A_INIT_CLEAR = bytes.fromhex("AF 32 5A C1 32 5B C1 32 5D C1 C9")
C15A_CAMERA_CLEAR = bytes.fromhex("AF 32 5A C1 32 5D C1 C9")
C15A_ORPHAN_CLEANUP = bytes.fromhex("AF 32 5A C1 32 5D C1 32 67 C1 32 68 C1 C9")
C15A_DOWN_DISPATCH_TAIL = bytes.fromhex("C3 AA 21")
HORIZONTAL_MOVE = bytes.fromhex("FD 56 10 FD 5E 0F FD 66 08 FD 6E 07 19 FD 74 08 FD 75 07 C9")
VERTICAL_MOVE = bytes.fromhex("FD 56 0E FD 5E 0D FD 66 06 FD 6E 05 19 FD 74 06 FD 75 05 C9")
CAMEEL_HANDLER = bytes.fromhex(
    "3A 48 C7 FE 08 DA 38 1B 3A 46 C7 FE C0 D2 38 1B "
    "CD 1B 1B CD 07 1B 3A 70 C7 B7 C0 3A 48 C7 67 C6 "
    "04 6F 3A 75 C7 C6 FC 57 C6 08 5F CD 88 0C D0 3E "
    "01 32 70 C7 32 B0 C7 C9"
)
BRICK_HANDLER = bytes.fromhex(
    "DD 21 00 C4 FD 21 80 C7 CD 8C 0B DA 38 1B "
    "3A 88 C7 FE 08 DA 38 1B 3A 86 C7 FE C0 D2 38 1B "
    "3A B0 C7 B7 CA 07 1B CD F3 1A 3A 46 C4 FD BE 06 "
    "DC F3 1A 3A B4 C7 2F 32 B4 C7 B7 C0 DD 21 40 C4 "
    "CD 8C 0B D0 3E 80 32 10 C1 C9"
)

def verify(rom: bytes) -> dict[str, Any]:
    digest = hashlib.sha256(rom).hexdigest()
    if digest != EXPECTED_SHA256:
        raise ValueError(f"ROM SHA-256 mismatch: expected {EXPECTED_SHA256}, got {digest}")
    checks = [
        ("timer_gate_and_decrement", 0x29E7, TIMER_ROUTINE),
        ("cameel_actor_initialization", 0x2A03, CAMEEL_INIT),
        ("brick_actor_initialization", 0x2A39, BRICK_INIT),
        ("timer_reload", 0x2A7A, RELOAD),
        ("actor_type_dispatch", 0x1BC4, DISPATCH),
        ("main_game_loop_timer_call", 0x0274, GAME_LOOP_CALLSITE),
        ("coordinate_clamp_helper", 0x0744, COORD_CLAMP_0744),
        ("coordinate_helper_full_entry", 0x07CB, COORD_HELPER_07CB),
        ("coordinate_helper_y_suffix", 0x07E5, COORD_HELPER_07E5),
        ("coordinate_helper_state12_call", 0x1408, COORD_CALL_1408),
        ("coordinate_helper_state13_call", 0x162B, COORD_CALL_162B),
        ("coordinate_helper_07A6", 0x07A6, COORD_HELPER_07A6),
        ("coordinate_helper_078E_prefix", 0x078E, COORD_HELPER_078E),
        ("coordinate_helper_078E_call", 0x106E, COORD_CALL_106E),
        ("actor_pair_interaction", 0x0BEE, PAIR_INTERACTION_0BEE),
        ("actor_pair_interval_compare", 0x0C88, PAIR_COMPARE_0C88),
        ("actor_pair_vertical_bounds", 0x0C9D, PAIR_VERTICAL_BOUNDS_0C9D),
        ("actor_pair_horizontal_bounds", 0x0CA9, PAIR_HORIZONTAL_BOUNDS_0CA9),
        ("C28C_horizontal_tracking_update", 0x17DE, C28C_HORIZONTAL_TRACKER),
        ("actor_animation_phase_consumer", 0x3E56, ACTOR_ANIMATION_PHASE_3E56),
        ("point_in_rectangle_helper", 0x0C37, POINT_RECT_TEST_0C37),
        ("point_in_rectangle_callsite", 0x1060, POINT_RECT_CALL_1060),
        ("IX23_VDP_reader_5787", 0x5787, IX23_VDP_READER_5788),
        ("IX23_VDP_reader_57B1", 0x57B1, IX23_VDP_READER_57B1),
        ("VDP_address_helper_59FF", 0x59FF, VDP_ADDRESS_HELPER_59FF),
        ("event_dispatch_F3_handler_pointer", 0x5669, EVENT_DISPATCH_TABLE_F3),
        ("event_dispatch_to_5649", 0x557A, EVENT_DISPATCH_JUMP),
        ("coordinate_helper_state02_call", 0x0D3E, COORD_CALL_0D44),
        ("coordinate_helper_state12_transition_call", 0x11D2, COORD_CALL_11D2),
        ("coordinate_helper_collision_call", 0x1525, COORD_CALL_152C),
        ("coordinate_actor_offset_lookup", 0x0828, COORD_OFFSET_TABLE),
        ("coordinate_velocity_stop_helper", 0x0AD9, COORD_VELOCITY_STOP),
        ("scroll_window_flag_clear", 0x219F, C15A_INIT_CLEAR),
        ("camera_scroll_stop_flag_clear", 0x230F, C15A_CAMERA_CLEAR),
        ("legacy_scroll_cleanup_block", 0x216A, C15A_ORPHAN_CLEANUP),
        ("scroll_dispatch_unconditional_jump", 0x2167, C15A_DOWN_DISPATCH_TAIL),
        *[(f"coordinate_helper_07cb_call_{offset:04X}", offset, signature)
          for offset, signature in COORD_CALLS_07CB],
        ("horizontal_velocity_integrator", 0x1B07, HORIZONTAL_MOVE),
        ("vertical_velocity_integrator", 0x1AF3, VERTICAL_MOVE),
        ("cameel_update_handler", 0x2A81, CAMEEL_HANDLER),
        ("brick_update_handler", 0x2AB9, BRICK_HANDLER),
    ]
    results=[]
    for name, offset, expected in checks:
        observed=rom[offset:offset+len(expected)]
        results.append({"id":name,"offset":f"{offset:04X}",
                        "expected_hex":expected.hex(" ").upper(),
                        "observed_hex":observed.hex(" ").upper(),
                        "status":"pass" if observed==expected else "fail"})
    if any(x["status"]!="pass" for x in results):
        raise ValueError("One or more static ROM byte checks failed")
    return {
        "analysis":"penguinland-cameel-anti-idle-static-rom-check","version":1,
        "rom_size":len(rom),"rom_sha256":digest,"gameplay_validation":"static_checks_pass",
        "timer":{"address":"C181:C182","width_bits":16,"byte_order":"little-endian",
                 "reload_value":"0x0800","decrement":1,
                 "decrement_condition":"C44F:C450 == 0 AND C741 == 0",
                 "reload_condition":"C44F:C450 != 0 OR C741 != 0",
                 "invocation_condition":"C15A == 0",
                 "call_gate":"game loop at 026A diverts to 214F while C15A != 0; CALL 29E7 at 0274 is skipped",
                 "zero_action":"initialize actor records C740 and C780"},
        "coordinate_gate":{"helper_entry":"07CB",
                           "shared_tail_entry":"07E5 (DEC C; interior entry, not standalone routine)",
                           "clamp":"0744: unsigned C >= 0xC0 returns zero; otherwise returns C",
                           "state12_call":"1408 calls 07E5 with C=(IY+6), IY=C440; computes clamp(Y-1) and clamp(Y-13), then tests (OR & 0xE0)",
                           "state12_true_y_range":"0x21..0xCC inclusive",
                           "state13_call":"162B calls full 07CB helper then tests (OR & 0xE0)",
                           "actor_offset_lookup_0828":{"index_0":"0xFA (-6)","index_1":"0xF7 (-9)","index_2":"0x3E (+62)"},
                           "actor_offset_evidence":"Existing Gearsystem run 15 actor-pool samples show C400+0=0, C440+0=1 and C480+0=2; the indexed table lookup uses these as subtype indices",
                           "offset_sign":"IY+10 sign bit set keeps table offset positive; clear sign bit applies NEG before adding to X",
                           "velocity_stop_helper":"0AD9 clears IY+0F and IY+10 (horizontal velocity)",
                           "callers_07cb":["0D6C","112B","1234","12A7","156B","162B"],
                           "caller_effects":"1234 and 162B call 0AD9 when their selected range predicate is nonzero; 0D6C/112B/12A7/156B branch on the combined predicate",
                           "helper_07A6":"Direct calls at 0D44, 11D2 and 152C clamp C=(IY+6) twice into C281/C282; return B=(incoming B-5)+10 = incoming X+5; C unchanged",
                           "helper_078E":"Direct caller at 106E; rejects Y>=C0 via 07C3 scratch clear, otherwise conditionally subtracts 16 from Y when vertical velocity sign bit is set, then falls through into 07A6",
                           "state_context_1234":"Inside C400 actor state 04 handler 122C; tests only C281 before stopping horizontal velocity, then integrates and interacts with C440",
                           "state_context_162B":"C440 actor state 13 handler 162B; tests C281 OR C282 before stopping horizontal velocity, then integrates and interacts with C400",
                           "state13_bookkeeping_17DE":"Adds horizontal velocity word (IY+0F/IY+10) to C28C before movement integration",
                           "helper_07A6_true_y_range":"0x20..0xBF inclusive for (C281 OR C282) & 0xE0",
                           "semantic_limit":"Arithmetic and state-handler contexts are exact; precise game-design meaning of the state-specific range gates remains under investigation"},
        "scroll_flag_lifecycle":{"C15A_writes":["0163","16AC","1711","2021","216B","21A0","2310"],
                                 "active_initializer_clear":"21A0: scroll-window initializer 2178 clears C15A/C15B/C15D",
                                 "active_camera_stop_clear":"2310: camera-follow stop clears C15A/C15D when C446 < 0x51",
                                 "down_scroll_completion":"2276 sets C15D=1; next dispatcher pass runs 2178 and clears flags at 21A0",
                                 "legacy_cleanup":"216A block clears C15A/C15D/C167/C168 but no absolute or relative branch target was found; probably orphaned, computed flow not ruled out"},
        "startup_scroll_state":{"C15A":"game-loop diversion flag; initialized to 1 during startup transition",
                                "C15D":"scroll-state selector; initialized to 1 alongside C15A",
                                "observed_run24":"C15A=C15D=1 on frames 2-14; both clear on frame 15; timer first decrements on frame 16",
                                "semantic_limit":"Exact scroll-state completion timing and all flag writers remain under investigation"},
        "actors":{"C740":{"type":"0x34","handler":"0x2A81","role":"Cameel",
                          "sets_drop_flag":"C7B0"},
                  "C780":{"type":"0x35","handler":"0x2AB9","role":"dropped brick",
                          "drop_flag":"C7B0","egg_collision_target":"C440",
                          "terminal_collision_write":"C110=0x80"}},
        "checks":results,
        "limitations":[
            "Static checks establish the gate, decrement, reload, actor dispatch and handler byte paths; they do not by themselves prove call frequency.",
            "Gearsystem reports independently show 300 counter decrements over 300 emulated frames in the sampled windows.",
            "C44F:C450 is an egg-associated motion/push word; its complete semantics and every writer/consumer remain to be mapped.",
            "The call site at 0274h is proven, but it is reached only when the C15A gate at 026A is clear. A nonzero C15A diverts through 214F and skips both actor dispatch and the Cameel timer call.",
            "Run 24 observed C15A=C15D=1 for startup frames 2-14, both zero from frame 15, and the first timer decrement at frame 16. This is dynamic evidence for the additional startup gate; the exact scroll-state transition semantics remain to be closed.",
            "The timer routine itself still decrements only when C44F:C450 == 0 and C741 == 0; C15A controls whether the routine is invoked at all.",
            "The coordinate helper checks at 07CB/07E5/07A6/078E, the 0828h lookup bytes, six 07CB callers and the 0AD9 velocity-stop helper are exact byte-signature checks. In the 1408h path, 07E5 is an interior entry at DEC C and the AND E0h result is a Y-range predicate (21h..CCh). Direct 07A6 calls test Y in 20h..BFh and leave B=X+5; neither predicate is a collision bitfield.",
            "Existing callers show that the 07CB predicate is used as a movement/range gate; at 1234h and 162Bh a nonzero selected predicate invokes 0AD9h, which clears the actor horizontal velocity. 1234h is C400 state 04; 162Bh is C440 state 13. Full geometric semantics remain unproven.",
            "The 078E prefix is directly called at 106E; the earlier no-caller interpretation was due to scanning 078C instead of the actual entry 078E.",
            "The 0BEE pair interaction is distinct from the 07CB movement/range predicate: it performs separate vertical point-in-interval and horizontal interval-overlap tests before setting IX+22/IX+23.",
            "C28C is updated as a fixed-point horizontal anchor by adding actor horizontal velocity in 17DE; IY+20 is an animation phase consumed by 3E56 and re-seeded from the horizontal position phase.",
            "0C37 performs a separate point-in-rectangle test against IX=C580 in its 1069 caller; IX+23 is consumed by subtype-indexed VDP address selection at 5787/57B1 via 59FF. Event code F3 dispatches to the 5757 handler through table slot 5669.",
            "C15A direct-store inventory includes the initializer clear at 21A0, the camera stop clear at 2310 and a probably orphaned cleanup block at 216B; the active clear paths are distinct."
            "The 0828h lookup interpretation is cross-checked against the already archived run 15 actor-pool artifact; no new dynamic run was performed."
        ]
    }

def main() -> int:
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument("rom",type=Path)
    ap.add_argument("--output",type=Path)
    args=ap.parse_args()
    result=verify(args.rom.read_bytes())
    rendered=json.dumps(result,indent=2)+"\n"
    if args.output:
        args.output.parent.mkdir(parents=True,exist_ok=True)
        args.output.write_text(rendered,encoding="utf-8")
    print(rendered,end="")
    return 0

if __name__=="__main__":
    raise SystemExit(main())
