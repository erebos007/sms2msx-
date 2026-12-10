#!/usr/bin/env python3
"""Replay actor, ending and full-route checks on local Level 1 ROMs."""

import argparse
import hashlib
import itertools
import os
from pathlib import Path
import re
import shutil
import subprocess


CASES = {
    "hit": {
        "PLAYER_ADDR": "_penguin",
        "BLOCK_ADDR": "_pl_moving_blocks",
        "REACTION_ADDR": "_pl_player_reaction_frame",
        "ONEGG_ADDR": "_pl_player_on_egg",
    },
    "dig": {
        "DIG_TICKS_ADDR": "_pl_player_dig_ticks",
        "DIG_FRAME_ADDR": "_pl_player_dig_frame",
    },
    "air": {
        "AIR_PHASE_ADDR": "_pl_player_air_phase",
        "CACHE_MASK_ADDR": "_cache_mask",
    },
    "walk": {
        "CACHE_MASK_ADDR": "_cache_mask",
        "FACING_ADDR": "_player_facing_right",
        "IDLE_PHASE_ADDR": "_pl_player_idle_phase",
        "STRIDE_ADDR": "_pl_player_stride",
        "VX_ADDR": "_pl_player_vx_fp",
    },
    "blocks": {
        "PLAYER_ADDR": "_penguin",
        "BEAR_ADDR": "_pl_level_gangow",
        "BLOCK_ADDR": "_pl_moving_blocks",
        "CLASS_ADDR": "_level_classes",
        "SCORE_ADDR": "_pl_round_score_bcd",
    },
    "cameel": {
        "CAMEEL_ADDR": "_pl_level_cameel",
        "LIVES_ADDR": "_pl_round_lives",
        "FRAME_ADDR": "_frame_count",
    },
    "ending": {
        "CAMERA_ADDR": "_egg_camera_target",
        "PLAYER_ADDR": "_penguin",
        "EGG_STATE_ADDR": "_egg",
        "EGG_PUBLIC_STATE_ADDR": "_pl_preview_egg_state",
        "EGG_Y_ADDR": "_pl_preview_egg_world_y",
        "EGG_Y_FP_ADDR": "_pl_preview_egg_world_y_fp",
        "EGG_VY_ADDR": "_pl_preview_egg_vy_fp",
        "EGG_GROUNDED_ADDR": "_pl_preview_egg_grounded",
        "TIME_ADDR": "_pl_round_time_fp",
        "SCORE_ADDR": "_pl_round_score_bcd",
    },
    "route": {
        "BEAR_ADDR": "_pl_level_gangow",
        "EGG_X_ADDR": "_pl_preview_egg_x",
        "EGG_Y_ADDR": "_pl_preview_egg_world_y",
        "FRAME_ADDR": "_frame_count",
        "LIVES_ADDR": "_pl_round_lives",
        "PLAYER_ADDR": "_penguin",
        "SCORE_ADDR": "_pl_round_score_bcd",
        "TIME_ADDR": "_pl_round_time_fp",
        "WORLD_ADDR": "_level_classes",
    },
}


def sprite_table(rom, layout, name, size):
    symbol = re.search(rf"^{name}\s*= \$([a-fA-F0-9]+)", layout, re.M)
    if not symbol:
        raise ValueError(f"Missing sprite table {name}")
    address = int(symbol[1], 16)
    offset = (address >> 16) * 0x4000 + (address & 0x3fff)
    return rom[offset:offset + size]


def ground_masks(rom, layout):
    """Expected logical masks for the SMS walk and idle sequences."""
    def table(name, size):
        return sprite_table(rom, layout, name, size)
    extended = table("_pl_sprite_indices_4", 80)
    high = table("_pl_sprite_player_mask_high", 80)
    extended = [lo | hi << 8 for lo, hi in zip(extended, high)]
    expected = []
    for facing in range(2):
        pose07 = table(f"_pl_sprite_indices_{facing}", 16)[8:]
        pose09 = table(f"_pl_sprite_indices_{facing + 2}", 8)
        start = 8 * facing
        pose0b, pose0d, pose0f = (extended[start + i:start + i + 8] for i in (0, 16, 32))
        for pose in (pose07, pose09, pose0b, pose09, pose07, pose0d, pose0f, pose0d):
            expected.extend(pose)
    idle01 = list(table("_pl_sprite_indices_0", 8))
    idle03, idle05 = extended[48:56], extended[64:72]
    return (" ".join(map(str, expected)),
            " ".join(map(str, idle01 + idle03 + idle05 + idle03)))


def air_data(rom, layout):
    expected_masks, expected_colors = [], bytearray()
    def table(name, size):
        return sprite_table(rom, layout, name, size)

    atlas = table("_pl_sprite_palettes", 512 * 16)
    for offset in (None, 80, 96, 80):
        if offset is None:
            masks = table("_pl_sprite_indices_2", 16)[8:]
            colors = table("_pl_sprite_color_ids_2", 16)[8:]
        else:
            end = offset + 8
            masks = [lo | hi << 8 for lo, hi in zip(
                table("_pl_sprite_indices_4", end)[offset:],
                table("_pl_sprite_player_mask_high", end)[offset:])]
            colors = [lo | hi << 8 for lo, hi in zip(
                table("_pl_sprite_color_ids_4", end)[offset:],
                table("_pl_sprite_player_color_high", end)[offset:])]
        expected_masks.extend(masks)
        for color in colors:
            expected_colors.extend(atlas[16 * color:16 * (color + 1)])
    return " ".join(map(str, expected_masks)), expected_colors.hex()


def run_case(rom_dir, output, machine, mapper, case):
    rom_suffix = "ascii8" if mapper == "ASCII8SRAM8" else mapper.lower()
    base = rom_dir / f"penguinland_level01_{rom_suffix}"
    rom = base.with_suffix(".rom")
    layout = base.with_suffix(".map").read_text()
    run_dir = output / f"{machine}-{mapper}" / case
    run_dir.mkdir(parents=True, exist_ok=True)
    evidence = run_dir / "result.txt"
    env = dict(os.environ, SDL_AUDIODRIVER="dummy", PROBE_OUT=str(evidence),
               PROBE_PNG=str(run_dir / "capture.png"))
    for key, symbol in {"RESULT_ADDR": "_pl_level01_results", **CASES[case]}.items():
        match = re.search(rf"^{symbol}\s*= \$([a-fA-F0-9]+)", layout, re.M)
        if not match and key == "RESULT_ADDR" and case != "route":
            env[key] = "0xD800"
            continue
        if not match:
            raise ValueError(f"{base}.map has no {symbol}")
        env[key] = "0x" + match[1]
    video = re.search(r"^pl_video_option\s*= \$([a-fA-F0-9]+)", layout, re.M)
    if case in {"route", "ending"} and video and int(video[1], 16) in {5, 6}:
        env["BITMAP_ATLAS"] = sprite_table(rom.read_bytes(), layout, "pl_bitmap_tiles", 8192).hex()
        if int(video[1], 16) == 6:
            env["BITMAP_CLEAN_PAGE"] = "98304"
    if case == "route":
        dig = re.search(r"^_pl_player_dig_ticks\s*= \$([a-fA-F0-9]+)", layout, re.M)
        if dig and "_pl_level01_dig_enabled " in layout:
            env["DIG_TICKS_ADDR"] = "0x" + dig[1]
        round_number = re.search(r"^_pl_round_number\s*= \$([a-fA-F0-9]+)", layout, re.M)
        if round_number:
            env["ROUND_ADDR"] = "0x" + round_number[1]
    if case == "route" and rom.with_suffix(".map").exists():
        layout = rom.with_suffix(".map").read_text()
        title_poll = re.search(r"^pl_title_poll\s*= \$([a-fA-F0-9]+)", layout, re.M)
        title_wait = re.search(r"^wait_vblank\s*= \$([a-fA-F0-9]+)", layout, re.M)
        if title_poll and title_wait:
            env["TITLE_POLL"] = str(int(title_poll[1], 16) & 0xFFFF)
            env["TITLE_WAIT"] = str(int(title_wait[1], 16))
    if case == "blocks":
        env["CRUSH_WITNESS"] = "1"
    if case == "walk":
        env["WALK_MASKS"], env["IDLE_MASKS"] = ground_masks(rom.read_bytes(), layout)
    if case == "air":
        env["AIR_MASKS"], env["AIR_COLORS"] = air_data(rom.read_bytes(), layout)
    script = Path(__file__).with_name(f"penguinland_level01_{case}_replay.tcl")
    command = [os.environ.get("OPENMSX_BIN", "openmsx"), "-machine", machine,
               "-cart", str(rom), "-romtype", mapper, "-script", str(script)]
    if shutil.which("xvfb-run"):
        command = ["xvfb-run", "-a", *command]
    with (run_dir / "openmsx.log").open("w") as log:
        subprocess.run(command, env=env, stdout=log, stderr=subprocess.STDOUT,
                       check=True, timeout=420)
    passing = [line for line in evidence.read_text().splitlines() if line.startswith("PASS ")]
    result = " / ".join(passing)
    if result is None:
        raise ValueError(f"No passing result in {evidence}")
    if case == "route" and not (run_dir / "capture.png").is_file():
        raise ValueError(f"No ending capture in {run_dir}")
    sha = hashlib.sha256(rom.read_bytes()).hexdigest()
    print(machine, mapper, case, sha, result, flush=True)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--rom-dir", type=Path, required=True)
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--cases", nargs="+", choices=CASES,
                        default=["blocks", "cameel", "ending"])
    parser.add_argument("--machines", nargs="+", default=["C-BIOS_MSX2_64K", "Sony_HB-F1"])
    parser.add_argument("--mappers", nargs="+", choices=("ASCII8", "ASCII8SRAM8", "ASCII16"),
                        default=("ASCII8", "ASCII16"))
    args = parser.parse_args()
    for machine, mapper, case in itertools.product(args.machines, args.mappers, args.cases):
        run_case(args.rom_dir.resolve(), args.output.resolve(), machine, mapper, case)
