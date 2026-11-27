# UI Click Fix

Local XCOM 2 WotC mod. Source only; built with X2ModBuildCommon (`build.bat`, needs `XCOM2SDKPATH` and `XCOM2GAMEPATH`). Does not need LWOTC.

## Gate fix

At non-16:9 wide resolutions (e.g. 3440x1440 with the WOTC Ultrawide mod), `XComInputBase.TestMouseConsumedByFlash()` reports UI clicks as not consumed, so a hotbar ability click also clicks the world behind it. The mod replaces the tactical and headquarters input classes and maps the mouse point into the space the native `TestHitPointToFlash` expects.

| Setting (`Config/XComUIClickFix.ini`) | Default | Effect |
|---|---|---|
| `bFixGate` | `true` | `true` uses the mapped hit test; `false` falls back to the stock `TestMouseConsumedByFlash()` |

## Geoscape overlapping icons

Placeholder: second part, to be designed by another agent. No code yet.
