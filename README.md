# 3Ring's Bugfixes and Optimizations

XCOM 2 WotC mod `3RingFixes`, plus three add-ons for other mods' screens. Every fix ships off; the player turns each on in the Mod Config Menu page "3Ring's Bugfixes and Optimizations". The hook events other mods listen on (Target Lock Confirm, Squad Planner) always fire.

| Package | What | Requires |
|---|---|---|
| `3RingFixes` | The fixes below, the MCM page, the hook events | X2WOTC Community Highlander, Mod Config Menu |
| `3RingFixes_LWOTC` | Fast Squad Management list; the hooks on LWOTC's ability bar and End Turn button | `3RingFixes`, LWOTC |
| `3RingFixes_SSAAT` | Fast lists for Squad Select At Any Time's picker | `3RingFixes`, Squad Select At Any Time |
| `3RingFixes_DSL` | Fast Detailed Soldier Lists rows (replaces DSL's row override; must load after DSL) | `3RingFixes`, Detailed Soldier Lists Redux |

## Settings

`TRF_Settings` (`Config/XComThreeRingFixes.ini`, all `false`) holds the toggles every fix reads. `TRF_MCM` saves the page to the player's `XComThreeRingFixesSettings.ini` and `Apply` copies it over `TRF_Settings` on every screen init (`TRF_Listener`).

| Toggle | Fix | Where |
|---|---|---|
| `bClickFix` | At non-16:9 wide resolutions `TestMouseConsumedByFlash()` misses the HUD, so a hotbar click also clicks the world; the mouse point is mapped into the space the native `TestHitPointToFlash` expects | `TRF_Gate`, `TRF_TacticalInput`, `TRF_HQInput` |
| `bUltrawideView` | The local player's `AspectRatioAxisConstraint` is set to `MaintainYFOV` at runtime (WOTC Ultrawide's ini setting); off restores the ini value | `TRF_Settings.ApplyView` |
| `bGeoscapeIcons` | Each map item's invisible `theAnchor` hit box is hidden so a click reaches the icon's own hologram, not a neighbour's | `TRF_GeoscapeListener` (`RecheckSeconds`) |
| `bFastLists` | Armory, Squad Select, Squad Management and SSAAT picker lists reconcile their rows on sort and return instead of rebuilding them | `TRF_ListReuse` and its users |
| `bFastDSLRows` | Detailed Soldier Lists rows skip init-time work DSL repeats and gather stat sources once | `3RingFixes_DSL` `TRF_DSL_SoldierListItem` |
| `bMCMTooltips` | MCM setting tooltips show on a page's first display and after re-enable, wrap at `TooltipWidth`, and escape a stray `<` | `TRF_MCMTooltipWatcher` |

The class overrides stay installed with a toggle off; each overridden function then passes straight to the stock one. A listener on exactly `UIPersonnel_Armory` or `UIPersonnel_SquadSelect` misses the overrides; the core forwards LWOTC's two (`TRF_LWListenerForward`), another mod's would need the same. Main-menu popups: `TRF_ShellWarning` when LWOTC runs without `3RingFixes_LWOTC` (no fast Squad Management, hooks miss LWOTC's HUD classes), `TRF_DSL_ShellWarning` when DSL's override still wins (load order).

## Hooks for other mods

3RingFixes fires these events through `` `XEVENTMGR.TriggerEvent(Id, Tuple, Source) `` with an `XComLWTuple` (`Id` = event name). `Data[0].b` is `bOverride` (false on entry): a listener that sets it true makes the mod skip the vanilla code. `Data[1].o` is the context object. Where the hooked function returns a value, the last slot holds it (true on entry); the listener may change it, and it is read only when `bOverride` is set. Input hooks fire before vanilla from `TRF_TacticalInput`; tuples there are reused between calls, so listeners must not keep a reference. They are candidates for the Highlander. To take an order before another mod's listener (e.g. TargetLockConfirm), register at a higher `ELD_Immediate` priority and have the other listener return when `Data[0].b` is already set.

| Event | Fires | Data | Overriding |
|---|---|---|---|
| `OverrideTargetingMouseConfirm` | Left mouse release in `UsingTargetingMethod` / `UsingSecondaryTargetingMethod` while a targeting method exists. For a method vanilla's click ignores (`AllowMouseConfirm()` false) only on a world click, never a HUD click | `[0]` bool bOverride, `[1]` object `X2TargetingMethod`, `[2]` bool vanilla would confirm (`AllowMouseConfirm()`) | Skips `m_kAbilityHUD.ConfirmAbility()` (when `[2]` is true); the click is consumed |
| `OverrideClickToPath` | Right mouse release in `ActiveUnit_Moving` that would call `ClickToPath()`. A move along waypoints is this same click | `[0]` bool bOverride, `[1]` object `XGUnit` active unit | Skips `ClickToPath()`; the right-mouse hold timer is reset |
| `OverrideClickToAddOrRemoveWaypoint` | `ClickToAddOrRemoveWaypoint()`: waypoint key + right click, the waypoint hold, the X key | `[0]` bool bOverride, `[1]` object `XGUnit` active unit | Skips the waypoint edit |
| `OverrideFreeAimUpdate` | Every frame in `Mouse_CheckForFreeAim` of both targeting states | `[0]` bool bOverride, `[1]` object `X2TargetingMethod` | Skips the cursor update, freezing the aim point |
| `OverridePathingUpdate` | Every frame in `Mouse_CheckForPathing` (called from `ActiveUnit_Moving`) | `[0]` bool bOverride, `[1]` object `XGUnit` active unit | Skips the cursor update, freezing the path preview |
| `OverrideActivateLoot` | A world click that would activate the loot ability | `[0]` bool bOverride, `[1]` object `XGUnit` active unit, `[2]` int loot ability ObjectID, `[3]` int primary target ObjectID, `[4]` bool return | Skips the loot activation |
| `OverrideEndTurn` | End Turn by the Back, End or Backspace key (release, `ActiveUnit_Moving`), or by the HUD End Turn button (from `TRF_MouseControls`) | `[0]` bool bOverride, `[1]` object `XComTacticalInput` (key) or `UITacticalHUD_MouseControls` (button) | Skips the targeting cancel and `PerformEndTurn`. A listener ends the turn itself with `PerformEndTurn(ePlayerEndTurnType_PlayerInput)` |
| `OverrideConfirmAbility` | `UITacticalHUD_AbilityContainer.ConfirmAbility` (class override `TRF_AbilityContainer`): the shot HUD fire button, ability icons, info panel, Enter/Space and mouse confirm, number keys, direct-target routes, vanilla's re-entry from its friendly-fire dialog | `[0]` bool bOverride, `[1]` object the container, `[2]` int ability ObjectID passed in (0 = none, the selected ability is used), `[3]` int `AvailableTargetCurrIndex` passed in, `[4]` bool return | Skips `ConfirmAbility`; returns `[4]` |

`OverrideConfirmAbility` is fired by `TRF_Hooks.FireConfirmAbility`, which an add-on calls from a container subclass the base-class override misses; LWOTC spawns `UITacticalHUD_AbilityContainer_LWExtended` and `UITacticalHUD_MouseControls_LWOfficerPack` explicitly (see `3RingFixes_LWOTC`). The tuple is made per call there.

The class overrides in `Config/XComEngine.ini` replace `UITacticalHUD_AbilityContainer` and `UITacticalHUD_MouseControls`; another mod that replaces either needs an add-on like the LWOTC one.

## Build

`build.bat -mods core|lwotc|ssaat|dsl|all` (`build-debug.bat` for the `*Dbg` log macros), with `XCOM2SDKPATH` and `XCOM2GAMEPATH` set; `X2MBC_MODS_ROOT=<folder>` sends the builds there instead of the game's `Mods`. Clone with `--recurse-submodules` (the build scripts are the [X2ModBuildCommon](https://github.com/X2CommunityCore/X2ModBuildCommon) submodule). The add-ons compile against `3RingFixes/Src` and their target mod's sources: LWOTC from the checkout `LWOTC_REPO` points at, SSAAT and DSL from their Workshop folders.

## Workshop

Each mod folder's `ReadMe.txt` is its Workshop description: it ships with the mod (AML shows it in its ReadMe tab), and `python .scripts/workshop_bbcode.py <mod>/ReadMe.txt` prints the BBCode to paste into the Workshop page's description (ModBuddy's first upload leaves it empty). Upload from `3RingFixes.XCOM_sln` in ModBuddy (Tools > Publish Mod) after a `build.bat` release build. ModBuddy sends `<SDK>/XComGame/Mods/<title without spaces>`, so link that name to the staged `<SDK>/XComGame/Mods/<mod>` for the upload and remove the link before the next build.
