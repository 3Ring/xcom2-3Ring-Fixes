"""Copy the FastSoldierList builds to the folder the Alternative Mod Launcher (AML) loads local mods from.

Builds and test runs write to the game's XComGame/Mods folder (including deliberately broken test builds), so AML
reads its own copy in LOCAL_MODS instead. Run this after a build you want to play with. The game must be closed.
MODE "release" copies the game's XComGame/Mods builds; "debug" copies the staged debug builds in ~/XCOM2-Builds/debug/<Mod>/.
"""
import shutil
import time
import subprocess
from pathlib import Path

MODE = "release"  # "release" or "debug"
BUILT = Path(r"D:\Program Files (x86)\Steam\steamapps\common\XCOM 2\XCom2-WarOfTheChosen\XComGame\Mods")
LOCAL_MODS = Path(r"D:\XCOM2-LocalMods")  # a mod path in AML's Settings (AML in use: C:\xcom2)
MODS = ["FastSoldierList", "FastSoldierList_LWOTC"]
SOURCE = Path.home() / "XCOM2-Builds" / "debug" if MODE == "debug" else BUILT


def build_mode(mod):
    marker = LOCAL_MODS / mod / "BUILD_MODE"
    return marker.read_text().splitlines()[0].strip() if marker.exists() else "release (no marker)"


def main():
    if "XCom2.exe" in subprocess.run(["tasklist"], capture_output=True, text=True).stdout:
        raise SystemExit("XCOM 2 is running; quit it first.")
    if input(f"\nCopy {', '.join(MODS)} ({MODE}) from\n  {SOURCE}\nto\n  {LOCAL_MODS}\nRun? [y/q] ").strip().lower() != "y":
        raise SystemExit("Stopped.")
    for mod in MODS:
        if not (SOURCE / mod).is_dir():
            raise SystemExit(f"Missing source {SOURCE / mod}; nothing was deleted or copied.")
    for mod in MODS:
        shutil.rmtree(LOCAL_MODS / mod, ignore_errors=True)  # exact copy: no stale files (e.g. the other BUILD_MODE) survive
        shutil.copytree(SOURCE / mod, LOCAL_MODS / mod, dirs_exist_ok=True)
        script = LOCAL_MODS / mod / "Script" / f"{mod}.u"
        print(f"  {mod}: {MODE} copied (script built {time.ctime(script.stat().st_mtime)}); mode: {build_mode(mod)}")
    print("\nDone. Restart AML if it is open so it rescans.")
    print("After playing, run: python the tools folderarchive_play_logs.py")


if __name__ == "__main__":
    main()
