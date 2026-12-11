"""Use the tracked MSX2 machine profile and isolate emulator writes."""
import os
from pathlib import Path
import shutil
import subprocess


def run_openmsx(work, rom, script, mapper=None):
    profile = Path(__file__).resolve().parents[1] / "openmsx/machines/C-BIOS_MSX2_64K.xml"
    machines = work / "machines"
    machines.mkdir()
    shutil.copyfile(profile, machines / profile.name)

    installed = os.environ.get("OPENMSX_USER_DATA")
    if installed and (Path(installed) / "systemroms").is_dir():
        (work / "systemroms").symlink_to(Path(installed).resolve() / "systemroms")

    env = dict(os.environ, OPENMSX_USER_DATA=str(work), SDL_AUDIODRIVER="dummy")
    command = [os.environ.get("OPENMSX_BIN", "openmsx"), "-machine", profile.stem,
               "-cart", str(rom)]
    if mapper:
        command.extend(("-romtype", mapper))
    command.extend(("-script", str(script)))
    subprocess.run(["xvfb-run", "-a", *command], env=env, check=True, timeout=30)
