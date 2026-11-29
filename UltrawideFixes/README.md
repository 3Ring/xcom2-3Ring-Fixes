# Ultrawide Fixes

XCOM 2 WotC mod. Does not need LWOTC. Replaces [WOTC Ultrawide](https://steamcommunity.com/sharedfiles/filedetails/?id=1322405739): disable that mod when you enable this one. Its whole config (`AspectRatioAxisConstraint=AspectRatio_MaintainYFOV` under `[Engine.LocalPlayer]`) ships here, so the aspect ratio behaves as it did with that mod. Credit for that setting goes to its author.

At non-16:9 wide resolutions (e.g. 3440x1440), `XComInputBase.TestMouseConsumedByFlash()` reports UI clicks as not consumed, so a hotbar ability click also clicks the world behind it. The mod replaces `XComTacticalInput` and `XComHeadquartersInput` and maps the mouse point into the space the native `TestHitPointToFlash` expects.

| Setting (`Config/XComUltrawideFixes.ini`) | Default | Effect |
|---|---|---|
| `bFixGate` | `true` | `true` uses the mapped hit test; `false` falls back to the stock `TestMouseConsumedByFlash()` |

## Hooks for other mods

The mod fires these events through `` `XEVENTMGR.TriggerEvent(Id, Tuple, Source) `` with an `XComLWTuple` (`Id` = event name). `Data[0].b` is `bOverride` (false on entry): a listener that sets it true makes the mod skip the vanilla code. `Data[1].o` is the context object. Where the hooked function returns a value, the last slot holds it (true on entry); the listener may change it, and it is read only when `bOverride` is set. Input hooks fire before vanilla from `UltrawideFixes_TacticalInput`; tuples there are reused between calls, so listeners must not keep a reference. They are candidates for the Highlander. To take an order before another mod's listener (e.g. TargetLockConfirm), register at a higher `ELD_Immediate` priority and have the other listener return when `Data[0].b` is already set.

| Event | Fires | Data | Overriding |
|---|---|---|---|
| `OverrideTargetingMouseConfirm` | Left mouse release in `UsingTargetingMethod` / `UsingSecondaryTargetingMethod` while a targeting method exists. For a method vanilla's click ignores (`AllowMouseConfirm()` false) only on a world click, never a HUD click | `[0]` bool bOverride, `[1]` object `X2TargetingMethod`, `[2]` bool vanilla would confirm (`AllowMouseConfirm()`) | Skips `m_kAbilityHUD.ConfirmAbility()` (when `[2]` is true); the click is consumed |
| `OverrideClickToPath` | Right mouse release in `ActiveUnit_Moving` that would call `ClickToPath()`. A move along waypoints is this same click | `[0]` bool bOverride, `[1]` object `XGUnit` active unit | Skips `ClickToPath()`; the right-mouse hold timer is reset |
| `OverrideClickToAddOrRemoveWaypoint` | `ClickToAddOrRemoveWaypoint()`: waypoint key + right click, the waypoint hold, the X key | `[0]` bool bOverride, `[1]` object `XGUnit` active unit | Skips the waypoint edit |
| `OverrideFreeAimUpdate` | Every frame in `Mouse_CheckForFreeAim` of both targeting states | `[0]` bool bOverride, `[1]` object `X2TargetingMethod` | Skips the cursor update, freezing the aim point |
| `OverridePathingUpdate` | Every frame in `Mouse_CheckForPathing` (called from `ActiveUnit_Moving`) | `[0]` bool bOverride, `[1]` object `XGUnit` active unit | Skips the cursor update, freezing the path preview |
| `OverrideActivateAbilityByHotKey` | Release of an ability hotkey (R, Y, V ...) that matches an ability | `[0]` bool bOverride, `[1]` object `UITacticalHUD_AbilityContainer`, `[2]` int ability index in the container, `[3]` bool return | Skips `ActivateAbilityByHotKey`, so the ability is neither selected nor confirmed |
| `OverrideActivateAbilityByName` | Release of the evac key (and other by-name routes) with an ability of that name | Same as above | Skips `ActivateAbilityByName` |
| `OverrideTargetUnit` | A world click on a unit not on the player's team, with an active unit (`TargetUnit`, from `ClickUnitToTarget`) | `[0]` bool bOverride, `[1]` object `XGUnit` clicked, `[2]` bool return | Skips `TargetUnit`: no default targeting ability is raised |
| `OverrideClickInteractiveLevelActor` | A world click on an `XComInteractiveLevelActor` (door, hackable object) | `[0]` bool bOverride, `[1]` object the actor, `[2]` bool return | Skips the direct targeting, or the activation when the ability is free |
| `OverrideActivateLoot` | A world click that would activate the loot ability | `[0]` bool bOverride, `[1]` object `XGUnit` active unit, `[2]` int loot ability ObjectID, `[3]` int primary target ObjectID, `[4]` bool return | Skips the loot activation |
| `OverrideEndTurn` | End Turn by the Back, End or Backspace key (release, `ActiveUnit_Moving`), or by the HUD End Turn button (from `UltrawideFixes_MouseControls`) | `[0]` bool bOverride, `[1]` object `XComTacticalInput` (key) or `UITacticalHUD_MouseControls` (button) | Skips the targeting cancel and `PerformEndTurn`. A listener ends the turn itself with `PerformEndTurn(ePlayerEndTurnType_PlayerInput)` |
| `OverrideConfirmAbility` | `UITacticalHUD_AbilityContainer.ConfirmAbility` (class override `UltrawideFixes_AbilityContainer`): the shot HUD fire button, ability icons, info panel, Enter/Space and mouse confirm, number keys, direct-target routes, vanilla's re-entry from its friendly-fire dialog | `[0]` bool bOverride, `[1]` object the container, `[2]` int ability ObjectID passed in (0 = none, the selected ability is used), `[3]` int `AvailableTargetCurrIndex` passed in, `[4]` bool return | Skips `ConfirmAbility`; returns `[4]` |

`OverrideConfirmAbility` is fired by `UltrawideFixes_Hooks.FireConfirmAbility`, which a patch mod calls from a container subclass the base-class override misses; LWOTC spawns `UITacticalHUD_AbilityContainer_LWExtended` and `UITacticalHUD_MouseControls_LWOfficerPack` explicitly (see `UltrawideFixes_LWOTC`). The tuple is made per call there.

The class overrides in `Config/XComEngine.ini` replace `UITacticalHUD_AbilityContainer` and `UITacticalHUD_MouseControls`; another mod that replaces either needs a patch like the LWOTC one.
