#!/usr/bin/env python3
"""Static regression checks for the original Penguin Land (SMS) ROM.

The copyrighted ROM is supplied by the user at runtime and is deliberately
not stored in this repository. All addresses refer to the first 16 KiB ROM
bank, where the audited routines and dispatch table reside.
"""
from __future__ import annotations
import argparse
import hashlib
import json
import sys
from pathlib import Path

EXPECTED_SIZE = 131072
EXPECTED_SHA256 = "4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310"
EXPECTED_SEGA_HEADER = bytes.fromhex("54 4D 52 20 53 45 47 41 00 00 BF 23 01 55 01 4F")


class Checks:
    def __init__(self, rom: bytes):
        self.rom = rom
        self.results = []

    def check(self, name: str, ok: bool, detail: str):
        self.results.append({"name": name, "status": "PASS" if ok else "FAIL", "detail": detail})

    def bytes_at(self, address: int, expected: str, name: str, detail: str):
        want = bytes.fromhex(expected)
        got = self.rom[address:address + len(want)]
        actual_detail = detail if got == want else (
            f"{detail}; got={got.hex(' ')} expected={want.hex(' ')}"
        )
        self.check(name, got == want, actual_detail)

    def word_at(self, address: int) -> int | None:
        # A truncated or malformed ROM must produce failed checks, not IndexError.
        if address < 0 or address + 1 >= len(self.rom):
            return None
        return self.rom[address] | (self.rom[address + 1] << 8)

    def run(self):
        rom = self.rom
        self.check("rom_size", len(rom) == EXPECTED_SIZE,
                   f"size={len(rom)} expected={EXPECTED_SIZE}")
        sha = hashlib.sha256(rom).hexdigest()
        self.check("rom_sha256", sha == EXPECTED_SHA256, f"sha256={sha}")
        self.check("sega_header", rom[0x7FF0:0x8000] == EXPECTED_SEGA_HEADER,
                   f"header@7FF0={rom[0x7FF0:0x8000].hex(' ')}")

        self.bytes_at(0x00CF, "3E 01 32 12 C1 FB 3A 12 C1 B7 C2 D4 00",
                      "main_frame_handshake", "00CF sets C112=1, enables IRQ and waits for ISR clear")
        self.bytes_at(0x215C, "3A 5D C1 B7 CA B9 22 3D CA 78 21 C3 AA 21",
                      "scroll_state_dispatch", "C15D=0 -> 22B9; =1 -> 2178; other -> 21AA")
        self.bytes_at(0x2014, "32 5B C1 3E 0C 32 5C C1 3E 01 32 5D C1 32 5A C1 32 10 C1",
                      "level_scroll_init", "Level init sets scroll=0, band=12, mode=1, active=1")
        self.bytes_at(0x2030, "3E 01 32 01 C4 3E 11 32 41 C4",
                      "initial_actor_states", "Initializes C400 state=1 and C440 state=11h")

        # Dispatch table at 1B5C: handler word = table[state * 2].
        table = 0x1B5C
        states = {
            1: 0x0CC0, 2: 0x0D05,
            0x11: 0x1491, 0x12: 0x14F0, 0x13: 0x162B, 0x14: 0x1734,
        }
        for state, expected in states.items():
            got = self.word_at(table + state * 2)
            rendered = f"{got:04X}" if got is not None else "OUT_OF_RANGE"
            self.check(f"actor_state_{state:02X}_dispatch", got == expected,
                       f"state={state:02X} handler={rendered} expected={expected:04X}")

        self.bytes_at(0x0CC0, "FD 36 01 02", "player_init_handler",
                      "C400 state 1 initializes the actor into state 2")
        self.bytes_at(0x0CD0, "FD 36 06 50 FD 36 08 88", "player_initial_coordinates",
                      "C400 initial integer coordinates are Y=50h (+6), X=88h (+8)")
        self.bytes_at(0x0CC0, "FD 36 01 02 FD 36 03 52 FD 36 04 14", "player_sprite_descriptor_pointer",
                      "C400 points to sprite descriptor base 1452h")
        self.bytes_at(0x1452, "54 14 08", "player_sprite_descriptor_header",
                      "C400 frame 0 descriptor points to 1454h and contains 8 sprites")
        self.bytes_at(0x0D05, "AF 32 97 C2 DD 21 80 C5", "player_state2_handler",
                      "C400 state 2 handler performs active gameplay/input processing")
        self.bytes_at(0x0D5C, "3A 14 C1 CB 67", "player_input_edge_tests",
                      "C400 state 2 handler tests C114 input-edge bits")
        self.bytes_at(0x1491, "FD 36 01 12 FD 36 03 43", "actor_11_handler",
                      "C440 state 11h handler initializes the actor into state 12h")
        self.bytes_at(0x14A1, "FD 36 06 50 FD 36 08 B8", "secondary_actor_initial_coordinates",
                      "C440 initial integer coordinates are Y=50h (+6), X=B8h (+8), 48 px right of C400")
        self.bytes_at(0x1491, "FD 36 01 12 FD 36 03 43 FD 36 04 18", "egg_candidate_sprite_descriptor_pointer",
                      "C440 points to sprite descriptor base 1843h")
        self.bytes_at(0x1843, "45 18 04", "egg_candidate_sprite_descriptor_header",
                      "C440 frame 0 descriptor points to 1845h and contains 4 sprites")
        self.bytes_at(0x14F0, "DD 21 80 C5 DD 7E 01 FE 32", "actor_12_handler",
                      "C440 state 12h handler performs movement and collision checks")
        self.bytes_at(0x162B, "CD CB 07 E6 E0 C4 D9 0A", "actor_13_handler",
                      "C440 state 13h handler performs collision/environment processing")
        self.bytes_at(0x1640, "CD EE 0B 30 6E", "actor_13_checks_c400",
                      "State 13h handler checks collision against IX=C400 actor")
        self.bytes_at(0x16AC, "32 5A C1 32 98 C2", "actor_13_activates_scroll",
                      "One state-13h branch activates C15A and sets C298")
        self.bytes_at(0x16FF, "FD 36 01 12 FD 36 05 00", "actor_13_returns_state12",
                      "Other branch returns the IY actor to state 12h and clears fractional Y")
        self.bytes_at(0x1711, "32 5A C1 AF 32 98 C2", "actor_13_transition_activates_scroll",
                      "State-13h transition branch activates C15A and clears C298")
        self.bytes_at(0x1734, "DD 21 00 C4 CD EE 0B", "actor_14_handler",
                      "C440 state 14h handler tests collision against C400")
        self.bytes_at(0x179E, "FD 36 01 20 FD 36 03 58 FD 36 04 18", "egg_state20_descriptor_select",
                      "C440 state 20h switches to descriptor base 1858h")
        self.bytes_at(0x1858, "5C 18", "egg_state20_frame0_pointer",
                      "State 20h descriptor frame 0 points to 185Ch")
        self.bytes_at(0x185C, "02", "egg_state20_frame0_sprite_count",
                      "State 20h alternate egg sprite set contains 2 sprites")
        self.bytes_at(0x186A, "FD 36 01 22 FD 36 03 E4 FD 36 04 1A", "egg_state22_descriptor_select",
                      "C440 state 22h switches to descriptor base 1AE4h")
        self.bytes_at(0x1AE4, "E6 1A 04", "egg_state22_frame0_descriptor_header",
                      "State 22h descriptor frame 0 points to 1AE6h and contains 4 sprites")
        self.bytes_at(0x196A, "FD 36 01 24 FD 36 03 E4 FD 36 04 1A", "egg_state24_descriptor_select",
                      "C440 state 24h reuses descriptor base 1AE4h")

        self.bytes_at(0x1FA8, "3A 57 C1 B7 C2 C1 1F 3A 14 C1 E6 30 20 05 CD 20 32",
                      "frame_actor_update_call", "Main game update calls 3220 when the C114 30h gate is clear")
        self.bytes_at(0x3220, "FD 21 00 C4 CD 1B 1B 3A 08 C4", "actor_pair_update_first",
                      "3220 updates the C400 actor first")
        self.bytes_at(0x322F, "FD 21 40 C4 CD 1B 1B", "actor_pair_update_second",
                      "3220 then updates the distinct C440 actor")
        self.bytes_at(0x3246, "3A 46 C4 FE 9C", "camera_anchor_coordinate_read",
                      "3220 reads C446, the C440 Y coordinate (+6), and compares it with 9Ch")
        self.bytes_at(0x22B9, "3A 46 C4 FE 51", "normal_scroll_anchor_gate",
                      "Normal scroll path gates on C440 Y coordinate C446 >= 51h")
        self.bytes_at(0x05F3, "21 00 C3 11 00 7F 06 40 CD 06 06 21 60 C3 11 80 7F 06 80",
                      "sprite_attribute_table_transfer", "C300 is transferred to VDP 3F00h (Y table); C360 to 3F80h (X/pattern table)")
        self.bytes_at(0x0694, "FD 7E 0B 87 5F 16 00 FD 6E 03 FD 66 04 19 5E 23 56 D5 21 00 C3 3A 46 C1 5F 16 00 19 D1 D5 FD 4E 06",
                      "sprite_renderer_y_source", "Renderer uses IY+6 as sprite Y origin and builds C300 Y table")
        self.bytes_at(0x06C8, "21 60 C3 3A 46 C1 87 5F 16 00 19 D1 D5 1A 47 13 13 1A FD 86 08 77 23 13 1A 77 23",
                      "sprite_renderer_x_pattern_source", "Renderer uses IY+8 as X origin and builds C360 X/pattern pairs")
        self.bytes_at(0x00C4, "01 01 E0 CD F0 04", "sprite_size_mode",
                      "VDP register 1 = E0h selects 8x8 sprites without magnification")
        self.bytes_at(0x22C0, "CD 17 23 3A 5B C1 C6 02 32 5B C1",
                      "normal_scroll_increment", "Normal camera-follow advances C15B by 2")
        self.bytes_at(0x2237, "3A 13 C1 E6 02 C8 3A 5B C1 C6 01 32 5B C1",
                      "down_scroll_increment", "Alternate path advances C15B by 1 only when C113 bit 1 is set")

        self.bytes_at(0x1550, "3E 01 32 A2 C2 7D E6 BC 6F 22 A3 C2", "tile_animation_event_producer",
                      "Tile collision records a pending VRAM animation event and its destination")
        self.bytes_at(0x3528, "3A A2 C2 B7 C8 CD 3B 35 AF 32 A2 C2", "tile_animation_event_consumer",
                      "Main-loop service consumes the pending event and inserts it into the queue")
        self.bytes_at(0x0205, "3A 5A C1 B7 C2 42 02", "irq_scroll_mode_branch",
                      "When C15A is active, the frame ISR branches around normal per-frame services")
        self.bytes_at(0x0228, "CD 81 35", "irq_animation_queue_service_call",
                      "Normal ISR path calls the five-slot animation queue service at 3581")
        self.bytes_at(0x0242, "CD 89 22 C3 2E 02", "irq_scroll_mode_skips_queue_service",
                      "Active-scroll ISR performs deferred map transfer and jumps past queue service")
        self.bytes_at(0x0131, "3A 44 C1 B7 C8 3A 10 C1 3D C2 6B 01", "transition_event_and_mode_gate",
                      "Transition requires C144 pending and C110 equal to 1")
        self.bytes_at(0x013D, "3A 5A C1 B7 CA 4C 01 3A 5D C1 B7 C2 6B 01", "transition_requires_scroll_idle",
                      "Transition gate requires scroll inactive before checking queue state")
        self.bytes_at(0x014C, "3A 7C C1 B7 20 19", "transition_requires_c17c_clear",
                      "Transition gate also requires C17C to be zero")
        self.bytes_at(0x0152, "21 86 C1 11 04 00 06 04", "transition_checks_four_slots",
                      "0131 scans four 4-byte entries beginning at C186")
        self.bytes_at(0x353B, "ED 5B A3 C2 7A F6 40 57 06 05 21 86 C1",
                      "animation_queue_insert_five_slots", "353B searches five records with stride 4")
        self.bytes_at(0x355B, "06 05 21 86 C1 11 04 00", "animation_queue_allocate_five_slots",
                      "353B allocates from five 4-byte slots")
        self.bytes_at(0x3581, "21 86 C1 06 05 11 04 00", "animation_queue_service_five_slots",
                      "3581 services all five slots")
        self.bytes_at(0x35A8, "23 23 5E 23 56 21 30 0A", "animation_pattern_lookup",
                      "Timed animation uses lookup table at 0A30")
        self.bytes_at(0x35BE, "C3 8D 23", "animation_vdp_write",
                      "Animation row is written through 238D")

        failed = sum(1 for item in self.results if item["status"] != "PASS")
        return {
            "rom": {"size": len(rom), "sha256": sha},
            "checks": self.results,
            "summary": {
                "passed": len(self.results) - failed,
                "failed": failed,
                "result": "PASS" if failed == 0 else "FAIL",
            },
        }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("rom", type=Path, help="Path to the original Penguin Land SMS ROM")
    parser.add_argument("--json", type=Path, help="Optional JSON report output path")
    args = parser.parse_args()
    result = Checks(args.rom.read_bytes()).run()
    rendered = json.dumps(result, indent=2)
    print(rendered)
    if args.json:
        args.json.parent.mkdir(parents=True, exist_ok=True)
        args.json.write_text(rendered + "\n", encoding="utf-8")
    return 0 if result["summary"]["failed"] == 0 else 1


if __name__ == "__main__":
    sys.exit(main())
