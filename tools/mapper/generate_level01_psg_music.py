#!/usr/bin/env python3
"""Convert private SN76489 traces into per-tick AY register updates."""
import argparse
import json
from pathlib import Path

ROM_SHA = "4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310"
# The loop points were verified from repeat PSG writes in the capture.
TRACKS = {0x82: ("round", 4, 1, 2016), 0x83: ("clear", 7, None, None)}


def convert(capture, last, effect=False):
    writes = iter(capture["writes"])
    event = next(writes, None)
    periods = [1, 1, 1]
    volumes = [0, 0, 0, 0]
    noise = 0
    latch = 0
    previous = None
    packets = []
    for frame in range(last):
        while event is not None and event[0] == frame:
            value = event[1]
            if value & 128:
                latch = (value >> 4) & 7
                nibble = value & 15
                if latch & 1:
                    volumes[latch // 2] = 15 - nibble
                elif latch == 6:
                    noise = nibble
                else:
                    channel = latch // 2
                    periods[channel] = (periods[channel] & 0x3f0) | nibble
            elif latch < 6 and not (latch & 1):
                channel = latch // 2
                periods[channel] = (periods[channel] & 15) | ((value & 63) << 4)
            event = next(writes, None)
        if effect:
            channel = max(range(3), key=volumes.__getitem__)
            period = max(1, periods[channel])
            percussive = volumes[3] > volumes[channel]
            noise_period = (1, 2, 4, min(31, max(1, periods[2])))[noise & 3]
            packets.append([period&255, period>>8, max(volumes), noise_period if percussive else 0])
            continue
        tone = [byte for period in periods for byte in (max(1, period)&255, max(1, period)>>8)]
        # SN noise and tone C share one AY channel. Retain the louder source.
        percussive = volumes[3] > volumes[2]
        noise_period = (1, 2, 4, min(31, max(1, periods[2])))[noise & 3]
        mixer = 0x1c if percussive else 0x38
        ay = tone + [noise_period, mixer, volumes[0], volumes[1], max(volumes[2:])]
        changes = [(i, v) for i, v in enumerate(ay) if previous is None or v != previous[i]]
        packets.append([len(changes), *(v for pair in changes for v in pair)])
        previous = ay
    return packets


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--capture", type=Path)
    parser.add_argument("--effects", type=Path)
    parser.add_argument("--title", action="store_true")
    parser.add_argument("--out", type=Path, required=True)
    args = parser.parse_args()
    traces = {}
    if args.capture:
        data = json.loads(args.capture.read_text())
        if data["rom_sha256"] != ROM_SHA:
            raise ValueError("unexpected source ROM")
        traces = {item["request"]: item for item in data["captures"]}
    lines = []
    tracks = dict(TRACKS)
    if args.title:
        tracks[0x81] = ("title", 10, 192, 1151)
    else:
        lines.extend(("SECTION code_compiler", "PUBLIC pl_music_title", "defc pl_music_title = 0"))
    for request, (name, bank, loop, duration) in tracks.items():
        lines.extend((f"SECTION CODE_{bank}", f"PUBLIC pl_music_{name}",
                      f"pl_music_{name}:"))
        capture = traces.get(request)
        loop_label = "0"
        if capture:
            count = duration + 1 if duration is not None else capture["writes"][-1][0] + 1
            if capture["frames"] < count:
                raise ValueError(f"capture too short for request {request:02X}")
            for tick, packet in enumerate(convert(capture, count)):
                if tick == loop:
                    loop_label = f"pl_music_{name}_loop"
                    lines.append(loop_label + ":")
                lines.append("    defb " + ",".join(map(str, packet)))
        lines.extend(("    defb 255", f"    defw {loop_label}"))
    effects = {}
    if args.effects:
        data = json.loads(args.effects.read_text())
        if data["rom_sha256"] != ROM_SHA:
            raise ValueError("unexpected source ROM in sound effects trace")
        effects = {item["request"]: item for item in data["captures"]}
    # Prefer the longer capture for effects that include a full fanfare.
    effects.update({code: capture for code, capture in traces.items() if code >= 0x84})
    lines.extend(("SECTION code_compiler", "PUBLIC pl_effect_directory", "pl_effect_directory:"))
    codes = range(0x84, 0x97)
    longer = {0x84, 0x85, 0x91, 0x95}
    for code in codes:
        if code in effects:
            lines.extend((f"    defw pl_effect_{code:02x}",
                          f"    defb {1 if code in longer else 7}"))
        else:
            lines.extend(("    defw 0", "    defb 0"))
    for code in codes:
        if code not in effects:
            continue
        capture = effects[code]
        lines.extend((f"SECTION CODE_{1 if code in longer else 7}", f"pl_effect_{code:02x}:"))
        ticks = capture["writes"][-1][0] + 1
        if ticks == capture["frames"]:
            raise ValueError(f"incomplete sound effect {code:02X}")
        lines.extend("    defb " + ",".join(map(str, packet))
                     for packet in convert(capture, ticks, effect=True))
        lines.append("    defb 0,0,255,0")
    args.out.write_text("\n".join(lines)+"\n")


if __name__ == "__main__":
    main()
