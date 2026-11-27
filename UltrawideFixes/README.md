# Ultrawide Fixes

XCOM 2 WotC mod. Does not need LWOTC. Replaces [WOTC Ultrawide](https://steamcommunity.com/sharedfiles/filedetails/?id=1322405739): disable that mod when you enable this one. Its whole config (`AspectRatioAxisConstraint=AspectRatio_MaintainYFOV` under `[Engine.LocalPlayer]`) ships here, so the aspect ratio behaves as it did with that mod. Credit for that setting goes to its author.

At non-16:9 wide resolutions (e.g. 3440x1440), `XComInputBase.TestMouseConsumedByFlash()` reports UI clicks as not consumed, so a hotbar ability click also clicks the world behind it. The mod replaces `XComTacticalInput` and `XComHeadquartersInput` and maps the mouse point into the space the native `TestHitPointToFlash` expects.

| Setting (`Config/XComUltrawideFixes.ini`) | Default | Effect |
|---|---|---|
| `bFixGate` | `true` | `true` uses the mapped hit test; `false` falls back to the stock `TestMouseConsumedByFlash()` |
