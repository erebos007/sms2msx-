"""One held mask per player update. The two test cores derive rising edges."""

from pathlib import Path

if __name__ == "__main__":
    pad = bytearray()
    for tick in range(600):
        direction = 4 if 65 <= tick < 87 else 8
        jump = 32 if tick % 67 in range(12, 21) else 0
        fire = 16 if tick % 19 < 4 else 0
        pad.append(direction | jump | fire)
    Path(__file__).resolve().parents[3].joinpath("build/gng/actions.pad").write_bytes(
        pad
    )

    # Single-update inputs at the game routine, independent of keyboard polling.
    route = bytearray([8] * 1800)
    for tick in [
        0,
        50,
        100,
        177,
        227,
        286,
        336,
        377,
        436,
        477,
        536,
        550,
        600,
        677,
        736,
        777,
        827,
        877,
        918,
        968,
        1000,
        1059,
        1127,
        1150,
        1209,
        1277,
        1327,
        1377,
        1409,
        1459,
        1500,
        1577,
        1600,
        1650,
    ]:
        route[tick] |= 32
    for tick in range(1609, 1670, 12):
        route[tick] |= 16
    Path(__file__).resolve().parents[3].joinpath("build/gng/route.pad").write_bytes(
        route
    )
    # Turn back after passing the ladder, jump up the step and align at X=720.
    ladder = bytearray(route[:550])
    for held, ticks in [(5, 40), (37, 2), (5, 10), (1, 28), (8, 16), (1, 134)]:
        ladder.extend([held] * ticks)
    ladder.extend(bytes(1800 - len(ladder)))
    Path(__file__).resolve().parents[3].joinpath("build/gng/second.pad").write_bytes(ladder)
