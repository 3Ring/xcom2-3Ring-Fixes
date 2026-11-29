# Ultrawide Fixes

XCOM 2 WotC mod. Does not need LWOTC. Replaces [WOTC Ultrawide](https://steamcommunity.com/sharedfiles/filedetails/?id=1322405739): disable that mod when you enable this one. Its whole config (`AspectRatioAxisConstraint=AspectRatio_MaintainYFOV` under `[Engine.LocalPlayer]`) ships here, so the aspect ratio behaves as it did with that mod. Credit for that setting goes to its author.

At non-16:9 wide resolutions (e.g. 3440x1440), `XComInputBase.TestMouseConsumedByFlash()` reports UI clicks as not consumed, so a hotbar ability click also clicks the world behind it. The mod replaces `XComTacticalInput` and `XComHeadquartersInput` and maps the mouse point into the space the native `TestHitPointToFlash` expects.

| Setting (`Config/XComUltrawideFixes.ini`) | Default | Effect |
|---|---|---|
| `bFixGate` | `true` | `true` uses the mapped hit test; `false` falls back to the stock `TestMouseConsumedByFlash()` |

## Hooks for other mods

`UltrawideFixes_TacticalInput` fires these events through `` `XEVENTMGR.TriggerEvent(Id, Tuple, InputObject) `` with an `XComLWTuple` (`Id` = event name). `Data[0].b` is `bOverride` (false on entry): a listener that sets it true makes the mod skip the vanilla code. Tuples are reused between calls, so listeners must not keep a reference. They are candidates for the Highlander.

| Event | Fires | Data | Overriding |
|---|---|---|---|
| `OverrideTargetingMouseConfirm` | Left mouse release in `UsingTargetingMethod` / `UsingSecondaryTargetingMethod`, after `AllowMouseConfirm()` passes | `[0]` bool bOverride, `[1]` object `X2TargetingMethod` | Skips `m_kAbilityHUD.ConfirmAbility()`; the click is consumed |
| `OverrideClickToPath` | Right mouse release in `ActiveUnit_Moving` that would call `ClickToPath()` (not the waypoint-key branch) | `[0]` bool bOverride, `[1]` object `XGUnit` active unit | Skips `ClickToPath()`; the right-mouse hold timer is reset |
| `OverrideFreeAimUpdate` | Every frame in `Mouse_CheckForFreeAim` of both targeting states | `[0]` bool bOverride, `[1]` object `X2TargetingMethod` | Skips the cursor update, freezing the aim point |
| `OverridePathingUpdate` | Every frame in `Mouse_CheckForPathing` (called from `ActiveUnit_Moving`) | `[0]` bool bOverride, `[1]` object `XGUnit` active unit | Skips the cursor update, freezing the path preview |
