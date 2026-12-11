#!/usr/bin/env python3
"""Capture SN76489 writes from the private Penguin Land ROM's PSG driver."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import shutil
import subprocess
import tempfile


ROM_SHA256 = "4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310"
DRIVER_SIGNATURE = bytes.fromhex("3a00ddb708210cddd9")
BANK_START = 0x4000
HARNESS = 0x7F00


def word(number):
    return number.to_bytes(2, "little")


def make_cartridge(rom, request, frames):
    """Run the original PSG driver in its original address range."""
    if rom.count(DRIVER_SIGNATURE) != 1:
        raise ValueError("The original Sound_Update entry could not be identified")
    driver = rom.index(DRIVER_SIGNATURE)
    if not BANK_START <= driver < HARNESS:
        raise ValueError("Sound_Update is outside the sound bank")
    bank = bytearray(rom[BANK_START:0x8000])
    bank[:16] = b"AB" + word(HARNESS) + bytes(12)
    # DI, private RAM stack, clear DD00h–DE2Fh including the FM flag,
    # then zero the private synthetic IRQ counter at D000h.
    code = bytearray.fromhex("f3 31 00 ef 21 00 dd 11 01 dd 01 2f 01 36 00 ed b0 "
                             "21 00 d0 36 00 23 36 00")
    code.extend(bytes((0x3E, request, 0x32, 0x03, 0xDD)))  # LD (DD03h),A
    loop = HARNESS + len(code)
    code.extend(bytes((0xCD,)) + word(driver))
    # Increment the IRQ counter, compare it to the capture limit and loop.
    code.extend(bytes.fromhex("2a 00 d0 23 22 00 d0 11") + word(frames))
    code.extend(bytes.fromhex("b7 ed 52 c2") + word(loop))
    stop = HARNESS + len(code)
    code.append(0x76)
    bank[HARNESS - BANK_START:HARNESS - BANK_START + len(code)] = code
    return bank, driver, stop


def capture(rom, request, frames, openmsx):
    bank, driver, stop = make_cartridge(rom, request, frames)
    with tempfile.TemporaryDirectory(prefix="penguinland-psg-") as directory:
        work = Path(directory)
        (work / "driver.rom").write_bytes(bank)
        script = """
set throttle off
set renderer none
set save_settings_on_exit false
set stream [open $::env(PL_PSG_TRACE) w]
proc emit value {
    set frame [expr {[debug read memory 0xd000]+256*[debug read memory 0xd001]}]
    puts $::stream [list $frame $value]
}
proc psg_out {} {emit [reg A]}
proc psg_repeat {} {
    if {[reg C]==127} {emit [debug read memory [reg HL]]}
}
"""
        for opcode, handler in ((b"\xd3\x7f", "psg_out"), (b"\xed\xb3", "psg_repeat")):
            for pc in range(BANK_START, HARNESS):
                if rom[pc:pc + 2] == opcode:
                    script += f"debug breakpoint create -address {pc:#06x} -command {handler}\n"
        script += f"debug breakpoint create -address {stop:#06x} -command {{close $::stream; exit}}\n"
        script += "after time 10 {exit 1}\n"
        (work / "capture.tcl").write_text(script)
        command = [openmsx, "-machine", "C-BIOS_MSX2_64K", "-cart", str(work / "driver.rom"),
                   "-romtype", "Normal", "-script", str(work / "capture.tcl")]
        if shutil.which("xvfb-run") and not os.environ.get("DISPLAY"):
            command = ["xvfb-run", "-a", *command]
        env = dict(os.environ, PL_PSG_TRACE=str(work / "trace.txt"))
        subprocess.run(command, env=env, check=True, timeout=60, stdout=subprocess.DEVNULL)
        writes = [list(map(int, line.split())) for line in (work / "trace.txt").read_text().splitlines()]
    if not writes or any(frame >= frames or not 0 <= value <= 255 for frame, value in writes):
        raise ValueError(f"Invalid SN76489 trace for request {request:#04x}")
    return {"request": request, "driver": driver, "frames": frames, "writes": writes}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--rom", type=Path, required=True)
    parser.add_argument("--out", type=Path, required=True)
    parser.add_argument("--requests", type=lambda value: int(value, 16), nargs="+", required=True)
    parser.add_argument("--frames", type=int, default=128)
    parser.add_argument("--openmsx", default=os.environ.get("OPENMSX_BIN", "openmsx"))
    args = parser.parse_args()
    if not 1 <= args.frames <= 4096 or any(not 0x81 <= request <= 0x96 for request in args.requests):
        parser.error("Use 1–4096 frames and sound request IDs 81h–96h")
    rom = args.rom.read_bytes()
    digest = hashlib.sha256(rom).hexdigest()
    if digest != ROM_SHA256:
        raise ValueError(f"Unexpected Penguin Land ROM SHA-256: {digest}")
    captures = [capture(rom, request, args.frames, args.openmsx) for request in args.requests]
    args.out.write_text(json.dumps({"rom_sha256": digest, "captures": captures}, indent=2) + "\n")


if __name__ == "__main__":
    main()
