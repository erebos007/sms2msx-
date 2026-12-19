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
    if installed:
        user_data = Path(installed).resolve()
        if (user_data / "systemroms").is_dir():
            (work / "systemroms").symlink_to(user_data / "systemroms")
        for name in ("cbios_main_msx2.rom", "cbios_logo_msx2.rom", "cbios_sub.rom"):
            bios = user_data / "machines" / name
            if bios.is_file():
                (machines / name).symlink_to(bios)

    env = dict(os.environ, OPENMSX_USER_DATA=str(work), SDL_AUDIODRIVER="dummy")
    command = [os.environ.get("OPENMSX_BIN", "openmsx"), "-machine", profile.stem,
               "-cart", str(rom)]
    if mapper:
        command.extend(("-romtype", mapper))
    command.extend(("-script", str(script)))
    # Opt-in headless SDL for Tcl routes that explicitly use renderer none.
    # Keep Xvfb as default for screenshot/visual tests.
    if env.get("SMS2MSX_OPENMSX_HEADLESS") == "1":
        env["SDL_VIDEODRIVER"] = "dummy"
    else:
        command = ["xvfb-run", "-a", *command]
    subprocess.run(command, env=env, check=True, timeout=30)
