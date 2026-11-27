# Geoscape Icon Click Fix

XCOM 2 WotC mod. Does not need LWOTC and overrides no classes.

On the Geoscape, a click on one map icon can open a neighbouring one, at any resolution. Each map item's Flash clip has a base-game child clip `theAnchor`: an invisible 50x50 hit box below the icon, with no art and no handlers. Where it overlaps a neighbour's 3D hologram, Flash takes the click and the hologram's own world pick is skipped. The mod hides every map item's `theAnchor` (`_visible=false`), which removes it from Flash hit-testing; icons still click and hover through their holograms. `GeoscapeIconClickFix_MapListener` is a `UIScreenListener` on `UIStrategyMap` that hides the clips when the map opens and then every `RecheckSeconds` on a timer owned by the map screen, which catches pins created later and stops with the screen.

| Setting (`Config/XComGeoscapeIconClickFix.ini`) | Default | Effect |
|---|---|---|
| `bFixAnchor` | `true` | `true` hides every map item's `theAnchor`; `false` leaves the Geoscape stock |
| `RecheckSeconds` | `0.5` | How often the open map re-hides `theAnchor` on pins created since the last pass |
