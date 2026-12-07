// Geoscape overlap fix. Each map item's Flash clip (GeoscapeEntity_<id>) has a base-game child clip theAnchor: an invisible 50x50 hit box
// below the icon with no art and no handlers. It hit-tests over a neighbouring item's 3D hologram, so the click gate says "consumed" and the
// click opens the neighbour instead. Hiding it (_visible=false) removes it from Flash hit-testing; the hologram's 3D pick still clicks and hovers.
// Items are spawned whenever an entity first needs one (UIStrategyMap.GetMapItem), including after the map opens, and each map entry spawns a
// new UIStrategyMap; a looping timer on the map screen re-hides every item's theAnchor, so new items are caught within RecheckSeconds.
class GeoscapeIconClickFix_MapListener extends UIScreenListener config(GeoscapeIconClickFix);

`include(GeoscapeIconClickFix\Classes\GeoscapeIconClickFixDbg.uci)

var config bool bFixAnchor;
var config float RecheckSeconds;

`if(`isdefined(debug))
// debug-log dedup state only
var bool DbgNoMap;
var string DbgLastSkip;
`endif

event OnInit(UIScreen Screen)
{
	if (!bFixAnchor)
	{
		`GICFDbg("GICFDbg: bFixAnchor is off so no anchors are hidden");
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
			`GICFDbg("GICFDbg: no strategy map or item container so nothing to hide");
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
			`GICFDbg("GICFDbg: skipped panels " $ DbgSkips);
	}
`endif
}

defaultproperties
{
	ScreenClass = class'UIStrategyMap'
}
