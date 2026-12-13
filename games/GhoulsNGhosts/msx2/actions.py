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
