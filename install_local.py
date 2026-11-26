"""Copy the current FastSoldierList builds to the folder the Alternative Mod Launcher (AML) loads local mods from.

Builds and test runs write to the game's XComGame/Mods folder (including deliberately broken test builds), so AML
reads its own copy in LOCAL_MODS instead. Run this after a build you want to play with. The game must be closed.
"""
import shutil
import time
import subprocess
from pathlib import Path

BUILT = Path(r"D:\Program Files (x86)\Steam\steamapps\common\XCOM 2\XCom2-WarOfTheChosen\XComGame\Mods")
LOCAL_MODS = Path(r"D:\XCOM2-LocalMods")  # listed in AML's ModPaths (D:\Program Files (x86)\settings.json)
MODS = ["FastSoldierList", "FastSoldierList_LWOTC"]


def main():
    if "XCom2.exe" in subprocess.run(["tasklist"], capture_output=True, text=True).stdout:
        raise SystemExit("XCOM 2 is running; quit it first.")
    if input(f"\nCopy {', '.join(MODS)} from\n  {BUILT}\nto\n  {LOCAL_MODS}\nRun? [y/q] ").strip().lower() != "y":
        raise SystemExit("Stopped.")
    for mod in MODS:
        shutil.copytree(BUILT / mod, LOCAL_MODS / mod, dirs_exist_ok=True)
        script = LOCAL_MODS / mod / "Script" / f"{mod}.u"
        print(f"  {mod}: copied (script built {time.ctime(script.stat().st_mtime)})")
    print("\nDone. Restart AML if it is open so it rescans.")


if __name__ == "__main__":
    main()
