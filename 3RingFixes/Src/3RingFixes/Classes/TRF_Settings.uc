// Which fixes are on. Each fix ships off (Config/XComThreeRingFixes.ini) and is turned on from the Mod Config Menu page (TRF_MCM), so the mod is opt-in.
// The hook events other mods listen on (TRF_TacticalInput, TRF_Hooks) are not fixes and always fire.
class TRF_Settings extends Object config(ThreeRingFixes);

var config bool bClickFix;      // TRF_Gate: HUD clicks at ultrawide resolutions stay on the HUD
var config bool bUltrawideView; // ApplyView: the view keeps its height and widens at the sides
var config bool bGeoscapeIcons; // TRF_GeoscapeListener: a Geoscape icon click opens that icon, not a neighbour
var config bool bFastLists;     // TRF_ListReuse users: soldier lists keep their rows on sort and return
var config bool bFastDSLRows;   // 3RingFixes_DSL: Detailed Soldier Lists rows skip redundant work
var config bool bMCMTooltips;   // TRF_MCMTooltipWatcher: Mod Config Menu tooltips show every time, and wider

// Whether a mod (an add-on, by its DLC name) is active this session
static function bool IsModActive(name DLC)
{
	local XComOnlineEventMgr EventMgr;
	local int i;

	EventMgr = `ONLINEEVENTMGR;
	for (i = 0; i < EventMgr.GetNumDLC(); i++)
		if (EventMgr.GetDLCNames(i) == DLC)
			return true;
	return false;
}

// The FOV constraint in [Engine.LocalPlayer] is read only at startup, so the local player's live value is set: MaintainYFOV when on,
// the ini's value (the class default) when off.
static function ApplyView()
{
	local Engine Eng;
	local LocalPlayer Player;
	local EAspectRatioAxisConstraint Wanted;

	Eng = class'Engine'.static.GetEngine();
	if (Eng.GamePlayers.Length == 0 || Eng.GamePlayers[0] == none)
		return;
	Player = Eng.GamePlayers[0];
	Wanted = default.bUltrawideView ? AspectRatio_MaintainYFOV : class'LocalPlayer'.default.AspectRatioAxisConstraint;
	if (Player.AspectRatioAxisConstraint != Wanted)
		Player.AspectRatioAxisConstraint = Wanted;
}
