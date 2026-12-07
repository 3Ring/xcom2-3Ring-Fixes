# 3Ring's Bugfixes and Optimizations

TL;DR: Fixes for things that bugged me

## Overview
A collection of fixes and optimizations I add to as I go. Everything is off until you turn it on in Mod Config Menu.

## Requirements
- [X2WOTC Community Highlander](https://steamcommunity.com/sharedfiles/filedetails/?id=1134256495)
- [Mod Config Menu](https://steamcommunity.com/sharedfiles/filedetails/?id=667104300)

## Install / uninstall
- Subscribe, enable, then pick your fixes in Mod Config Menu.
- Safe to add or remove mid-campaign.

## Features
- **HUD click fix**: on ultrawide, a click on the HUD no longer also clicks the map behind it.
- **Ultrawide view**: the view widens at the sides instead of cropping top and bottom.
- **Geoscape icon click fix**: clicking a map icon opens that icon, not its neighbour.
- **Fast soldier lists**: sorting no longer rebuilds the whole list. A 25-row sort drops from ~90 ms to 3 ms.
- **MCM tooltip fix**: setting tooltips show the first time, wrap wider, and stop cutting off.

## Add-ons
- [**- LWOTC**](https://steamcommunity.com/sharedfiles/filedetails/?id=3852223279): fast Squad Management, and the modder hooks on LWOTC's ability bar.
- [**- SSAAT**](https://steamcommunity.com/sharedfiles/filedetails/?id=3852223408): fast lists in Squad Select At Any Time's picker.

## Compatibility
- Overrides `XComTacticalInput`, `XComHeadquartersInput`, `UITacticalHUD_AbilityContainer`, `UITacticalHUD_MouseControls`, `UIPersonnel_Armory` and `UIPersonnel_SquadSelect`, even with fixes off. Another mod overriding one of those conflicts.
- LWOTC: add the LWOTC add-on. The main menu warns if it's missing.
- Modders: the tactical input fires override events you can listen on. Details on request or view the code: https://github.com/3Ring/xcom2-3Ring-Fixes

## Known issues
- Ultrawide is tested at 3440x1440 and 1920x1080 only. If clicks still go through at your resolution, comment below with it.
- Fast lists favour speed: a row redraws only when its soldier changes, so another mod's marker can lag. Close and reopen the list. [LWOTC](https://steamcommunity.com/sharedfiles/filedetails/?id=2683996590) is handled.
- Still broken? Turn that fix off to confirm, then comment below.
