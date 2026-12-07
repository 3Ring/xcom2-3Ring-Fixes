// The hook events other mods listen on (TRF_TacticalInput, TRF_Hooks) are not fixes, so no setting gates them.
class TRF_Settings extends Object config(ThreeRingFixes);

var config bool bClickFix;
var config bool bUltrawideView;
var config bool bGeoscapeIcons;
var config bool bFastLists;
var config bool bFastDSLRows;
var config bool bMCMTooltips;

static function bool IsModActive(name DLC)
{
	local XComOnlineEventMgr EventMgr;
	local int i;

	EventMgr = `ONLINEEVENTMGR;
	for (i = 0; i < EventMgr.GetNumDLC(); i++)
	{
		if (EventMgr.GetDLCNames(i) == DLC)
		{
			return true;
		}
	}
	return false;
}

// The FOV constraint in [Engine.LocalPlayer] is read only at startup, so the live local player is set; the class default keeps the ini's value.
static function ApplyView()
{
	local Engine Eng;
	local LocalPlayer Player;
	local EAspectRatioAxisConstraint Wanted;

	Eng = class'Engine'.static.GetEngine();
	if (Eng.GamePlayers.Length == 0 || Eng.GamePlayers[0] == none)
	{
		return;
	}
	Player = Eng.GamePlayers[0];
	Wanted = default.bUltrawideView ? AspectRatio_MaintainYFOV : class'LocalPlayer'.default.AspectRatioAxisConstraint;
	if (Player.AspectRatioAxisConstraint != Wanted)
	{
		Player.AspectRatioAxisConstraint = Wanted;
	}
}
