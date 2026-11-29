# UltrawideFixes_LWOTC

Patch mod for [UltrawideFixes](../xcom-ui-click-fix) (branch `planner-hooks`) on LWOTC. LWOTC spawns two HUD classes by name, so UltrawideFixes' `ModClassOverrides` of their base classes never apply under LWOTC. This mod overrides the LWOTC classes with the same hooks, so a listener (the squad planner) needs no LWOTC knowledge.
Requires LWOTC and UltrawideFixes.

| LWOTC class | Spawned by | Override here | Event |
|---|---|---|---|
| `UITacticalHUD_AbilityContainer_LWExtended` | `UIScreenListener_TacticalHUD_LW.OnInit` (`LW_PerkPack_Integrated`) when `bDefaultTacticalAbilityContainer` is false; it removes the base container and spawns this one | `UltrawideFixes_AbilityContainer_LWExtended`: `ConfirmAbility` (LWExtended inherits it unchanged) | `OverrideConfirmAbility` |
| `UITacticalHUD_MouseControls_LWOfficerPack` | `UIScreenListener_TacticalHUD_LWOfficerPack.UpdateMouseControls` (`LW_OfficerPack_Integrated`): replaces the base panel | `UltrawideFixes_MouseControls_LWOfficerPack`: `OnAccept` (the End Turn button) | `OverrideEndTurn` |

The tuples and slots are UltrawideFixes' (`UltrawideFixes_Hooks`); see its README, "Hooks for other mods". LWOTC's `ModClassOverrides` (`LongWarOfTheChosen/Config/XComEngine.ini`) override neither base container nor panel.

## Build

```
export XCOM2SDKPATH='D:\Program Files (x86)\Steam\steamapps\common\XCOM 2 War of the Chosen SDK'
export XCOM2GAMEPATH='D:\Program Files (x86)\Steam\steamapps\common\XCOM 2\XCom2-WarOfTheChosen'
export LWOTC_BSWS_SRC='<lwotc-checkout>\BetterSecondWaveSupport\Src'
powershell -Command "& '<repo>/build-lwotc.bat'"
```

Compiles against the Workshop LWOTC `Src` (`LWOTC_SRC`, default the Workshop item 2683996590), `LWOTC_BSWS_SRC` (needed: the Workshop `Src` omits `BetterSecondWaveSupport`) and the UltrawideFixes `Src` with the hooks (`UWF_SRC`, default `../xcom-ui-click-fix-planner/UltrawideFixes/Src`). The game must not be running. The script (`.scripts/build-lwotc.ps1`) parks the SDK's `Mods/LongWarOfTheChosen` during the build and strips the build-only `+ModEditPackages` lines from the installed ini. The build cleans LWOTC's compiled SDK scripts; re-run LWOTC's `build-lwotc.bat -config compiletest` before testing LWOTC itself.

The load order must put UltrawideFixes before this mod's package (the Highlander's `CHModDependency` requires both mods enabled).
