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
GAME_LOOP_CALLSITE = bytes.fromhex("CD E7 29")  # 0274 CALL 29E7 after CALL 0B1C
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
                 "zero_action":"initialize actor records C740 and C780"},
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
            "The call site at 0274h is proven; it is called once per game-mode loop iteration after actor_round_robin_dispatch. The exact outer frame scheduling is corroborated by 300 decrements over 300 Gearsystem frames."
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
