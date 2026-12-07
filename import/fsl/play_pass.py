"""Manual play pass for FastSoldierList (Armory soldier list reuses rows on sort).

Runs XCOM 2 with the local Mods folder (local LWOTC build + FastSoldierList) and FastSoldierList enabled, then puts your config and existing saves back exactly as they were.
Saves you make during play are kept.
Steps ask y (run) / q (quit). Your ini files are restored even if you quit or the script fails.
"""
import filecmp
import shutil
import subprocess
import time
from pathlib import Path

GAME = Path(r"D:\Program Files (x86)\Steam\steamapps\common\XCOM 2\XCom2-WarOfTheChosen")
USER = Path(r"%USERPROFILE%\Documents\My Games\XCOM2 War of the Chosen\XComGame")
BACKUP = Path(r"D:\xcom-play-pass-backup") / time.strftime("%Y%m%d-%H%M%S")
LOCAL_MODS_LINE = f"ModRootDirs={GAME / 'XComGame' / 'Mods'}\\\r\n"

CONFIG = USER / "Config"
SAVES = USER / "SaveData"
INIS = [CONFIG / "XComModOptions.ini", CONFIG / "XComEngine.ini"]
ENGINE_INI = CONFIG / "XComEngine.ini"
MOD_OPTIONS = CONFIG / "XComModOptions.ini"
LOG = USER / "Logs" / "Launch.log"
MODS = ["FastSoldierList", "FastSoldierList_LWOTC"]

CHECKLIST = """
  Load a Geoscape save from your current campaign, go to the Armory soldier list.
    1. The list opens and looks as before (columns, icons, stats, tooltips).
    2. Sort by several columns, both directions, with the mouse: each sort is instant and the rows are right.
       Hover a row past the first page: its tooltip is right.
    3. Keyboard/controller: move up and down after a sort; the highlight is sensible. Controller X sort if you use one.
    4. Open a soldier, change nothing, back out: the list comes back instantly and unchanged.
    5. Open a soldier, attach a weapon upgrade or swap gear, back out: that soldier's stats show the change.
    6. WOTCFilteredMenus: apply a filter, then reset it: the right soldiers are listed.
    7. Scroll halfway, open a soldier, back out: the list stays exactly where it was (no scroll).
       Do it again after changing that soldier's gear, and with a WOTCFilteredMenus filter active.
    7b. Scroll down, then sort by a column (mouse and controller): the list snaps to the top, no animated scroll.
    7c. Apply a filter while scrolled down: the list goes to the top.
    8. Squad Select soldier list still works as before.
  Squad Management (Living Quarters > Squads, or from Squad Select), with the LWOTC add-on:
    9. Sort by several columns, both directions, on a squad and on Unassigned: each sort is instant, rows are right.
    10. Switch squads and back to Unassigned: the right soldiers each time.
    11. Transfer a soldier into a squad and back: lists update; greyed-out (not transferable) soldiers stay greyed.
    12. With a squad on a mission (infiltrating): soldiers not on the mission are dimmed, also after sorting.
    13. Scroll down in Unassigned, open a soldier, back out: the list stays put; sort: it snaps to the top.
  New saves you make are kept; saves that existed before are put back as they were.
"""


def banner(text):
    print(f"\n=== {text} ===")


def ask(step):
    answer = input(f"\n{step}\n  Run this step? [y/q] ").strip().lower()
    if answer != "y":
        raise SystemExit("Stopped.")


def main():
    originals = {ini: ini.read_bytes() for ini in INIS}
    try:
        ask("Step 1: back up your ini files and SaveData folder to " + str(BACKUP))
        (BACKUP / "Config").mkdir(parents=True)
        for ini in INIS:
            shutil.copy2(ini, BACKUP / "Config")
        shutil.copytree(SAVES, BACKUP / "SaveData")
        print(f"  Backed up {len(list(SAVES.iterdir()))} save files.")

        ask("Step 2: point the game at the local Mods folder (after the Workshop one) and enable " + " and ".join(MODS))
        text = ENGINE_INI.read_bytes().decode()
        section = "[Engine.DownloadableContentEnumerator]\r\n"
        end = text.index("\r\n\r\n", text.index(section)) + 2
        ENGINE_INI.write_bytes((text[:end] + LOCAL_MODS_LINE + text[end:]).encode())
        print("  Added: " + LOCAL_MODS_LINE.strip())
        options = MOD_OPTIONS.read_bytes().decode()
        section = "[Engine.XComModOptions]\r\n"
        for mod in MODS:
            if f"ActiveMods={mod}\r\n" not in options:
                options = options.replace(section, section + f"ActiveMods={mod}\r\n", 1)
        MOD_OPTIONS.write_bytes(options.encode())
        print("  Enabled: " + ", ".join(MODS))

        ask("Step 3: launch XCOM 2 and play. This window waits until you quit the game.")
        print(CHECKLIST)
        LOG.unlink(missing_ok=True)
        subprocess.run([str(GAME / "Binaries" / "Win64" / "XCom2.exe"), "-nostartupmovies", "-noRedScreens"])  # same as the mod launcher, which hides redscreen popups
        build = [line for line in LOG.read_text(errors="replace").splitlines() if "(LWOTC) version" in line]
        print("  Game log: " + (build[0].split("Log: ", 1)[-1] if build else "no LWOTC version line found"))
        if build and "built" not in build[0]:
            print("  WARNING: no build date, so this was the Workshop LWOTC, not the local build.")
    finally:
        banner("Restoring your ini files")
        for ini, data in originals.items():
            ini.write_bytes(data)
            print(f"  {ini.name}: {'identical to before' if ini.read_bytes() == data else 'DIFFERS, copy it from ' + str(BACKUP)}")

    banner("Putting your saves back")
    before = BACKUP / "SaveData"
    for save in sorted(SAVES.iterdir()):
        old = before / save.name
        if not old.exists():
            print(f"  new during play, kept:            {save.name}")
        elif not filecmp.cmp(save, old, shallow=False):
            shutil.copy2(old, save)
            print(f"  changed during play, restored:    {save.name}")
    missing = [p.name for p in before.iterdir() if not (SAVES / p.name).exists()]
    for name in missing:
        shutil.copy2(before / name, SAVES / name)
        print(f"  deleted during play, restored:    {name}")
    print(f"\nDone. Backup kept at {BACKUP}; delete it once you are happy.")


if __name__ == "__main__":
    main()
