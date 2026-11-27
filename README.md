# UI Click Fix

Local XCOM 2 WotC mod. Source only; built with X2ModBuildCommon (`build.bat`, needs `XCOM2SDKPATH` and `XCOM2GAMEPATH`). Does not need LWOTC.

## Gate fix

At non-16:9 wide resolutions (e.g. 3440x1440 with the WOTC Ultrawide mod), `XComInputBase.TestMouseConsumedByFlash()` reports UI clicks as not consumed, so a hotbar ability click also clicks the world behind it. The mod replaces the tactical and headquarters input classes and maps the mouse point into the space the native `TestHitPointToFlash` expects.

| Setting (`Config/XComUIClickFix.ini`) | Default | Effect |
|---|---|---|
| `bFixGate` | `true` | `true` uses the mapped hit test; `false` falls back to the stock `TestMouseConsumedByFlash()` |

## Geoscape overlapping icons

On the Geoscape, a click on one map icon can open a neighbouring one, at any resolution. Each map item's Flash clip has a base-game child clip `theAnchor`: an invisible 50x50 hit box below the icon, with no art and no handlers. Where it overlaps a neighbour's 3D hologram, Flash takes the click and the hologram's own world pick is skipped. The mod hides every map item's `theAnchor` (`_visible=false`), which removes it from Flash hit-testing; icons still click and hover through their holograms. No class is overridden: `UIClickFix_MapListener` is a `UIScreenListener` on `UIStrategyMap` that hides the clips when the map opens and then every `RecheckSeconds` on a timer owned by the map screen. The timer catches pins created later (new missions, each new map entry) without depending on any game event; it stops with the screen.

| Setting (`Config/XComUIClickFix.ini`) | Default | Effect |
|---|---|---|
| `bFixAnchor` | `true` | `true` hides every map item's `theAnchor`; `false` leaves the Geoscape stock |
| `RecheckSeconds` | `0.5` | How often the open map re-hides `theAnchor` on pins created since the last pass |
