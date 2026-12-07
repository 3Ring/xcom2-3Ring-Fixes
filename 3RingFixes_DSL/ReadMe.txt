# 3Ring's Bugfixes and Optimizations - DSL

TL;DR: Faster Detailed Soldier Lists rows.

## Overview
An add-on for [3Ring's Bugfixes and Optimizations](https://steamcommunity.com/sharedfiles/filedetails/?id=3852212355): Detailed Soldier Lists Redux rows build with less repeated work. A 23-soldier list builds in ~48 ms instead of ~63. Paired with Fast soldier lists this only happens when first opening the list. Turn it on with Fast DSL rows in Mod Config Menu.

## Requirements
- [3Ring's Bugfixes and Optimizations](https://steamcommunity.com/sharedfiles/filedetails/?id=3852212355)
- [Detailed Soldier Lists Redux](https://steamcommunity.com/sharedfiles/filedetails/?id=2832773856)

## Install / uninstall
- Subscribe and enable alongside the main mod.
- Safe to add or remove mid-campaign.

## Load order
This add-on must load after Detailed Soldier Lists Redux. If it loads first, the main menu says so and DSL's own rows stay in use. Nothing breaks.
- Subscribing to both on the Workshop gives the right order.
- It goes wrong when DSL comes from a mod path listed below this add-on's path in your launcher, such as a local copy of DSL. Move DSL's path above it, or use the Workshop copies of both.

## Compatibility
- Replaces DSL's row class with a faster subclass of it. Another mod overriding `UIPersonnel_SoldierListItem` conflicts.

## Credits
- RustyDios' [Detailed Soldier Lists Redux](https://steamcommunity.com/sharedfiles/filedetails/?id=2832773856), whose rows this builds on.
- The [Community Highlander](https://steamcommunity.com/sharedfiles/filedetails/?id=1134256495) (MIT), whose stat code is copied into the row's stat sums.
