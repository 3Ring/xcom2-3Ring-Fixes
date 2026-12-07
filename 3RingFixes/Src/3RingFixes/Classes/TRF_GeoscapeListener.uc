// Geoscape icon fix. Each map item's Flash clip has a child clip theAnchor, an invisible 50x50 hit box below the icon that covers a neighbouring
// item's hologram, so a click there opens the neighbour. Hiding it removes it from Flash hit-testing; the hologram's 3D pick still clicks and hovers.
// Items spawn whenever an entity first needs one, also after the map opens, so a looping timer re-hides them every RecheckSeconds.
class TRF_GeoscapeListener extends UIScreenListener config(ThreeRingFixes);

`include(3RingFixes\Classes\3RingFixesDbg.uci)

var config float RecheckSeconds;

`if(`isdefined(debug))
// debug-log dedup state only
var bool DbgNoMap;
var string DbgLastSkip;
`endif

event OnInit(UIScreen Screen)
{
	if (!class'TRF_Settings'.default.bGeoscapeIcons)
	{
		`TRFDbg("Geoscape icons: the fix is off so no anchors are hidden");
		return;
	}
	HideAnchors();
	Screen.SetTimer(RecheckSeconds, true, nameof(HideAnchors), self);
}

function HideAnchors()
{
	local UIStrategyMap Map;
	local UIPanel Item;
`if(`isdefined(debug))
	local string DbgSkips;
`endif

	Map = `HQPRES.StrategyMap2D;
	if (Map == none || Map.ItemContainer == none)
	{
`if(`isdefined(debug))
		if (!DbgNoMap)
		{
			DbgNoMap = true;
			DbgLastSkip = "";
			`TRFDbg("Geoscape icons: no strategy map or item container so nothing to hide");
		}
`endif
		return;
	}
`if(`isdefined(debug))
	DbgNoMap = false;
`endif
	foreach Map.ItemContainer.ChildPanels(Item)
	{
		if (UIStrategyMapItem(Item) != none && Item.bIsInited)
			Item.Movie.SetVariableBool(string(Item.MCPath) $ ".theAnchor._visible", false);
		else
		{
`if(`isdefined(debug))
			DbgSkips $= (string(Item.MCName) $ "(map item=" $ (UIStrategyMapItem(Item) != none) $ " inited=" $ Item.bIsInited $ ") ");
`endif
		}
	}
`if(`isdefined(debug))
	if (DbgSkips != DbgLastSkip)
	{
		DbgLastSkip = DbgSkips;
		if (DbgSkips != "")
			`TRFDbg("Geoscape icons: skipped panels " $ DbgSkips);
	}
`endif
}

defaultproperties
{
	ScreenClass = class'UIStrategyMap'
}
