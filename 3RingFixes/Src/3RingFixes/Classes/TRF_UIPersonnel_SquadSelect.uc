// Squad Select's soldier picker with fast-list row reuse (TRF_ListReuse). The base UpdateList rebuilds every row, then disables soldiers
// already in the squad, unable to go, or outside the rank limits. Squad Select At Any Time's own picker is covered by 3RingFixes_SSAAT.
class TRF_UIPersonnel_SquadSelect extends UIPersonnel_SquadSelect;

`include(3RingFixes\Classes\3RingFixesDbg.uci)
`include(3RingFixes\Classes\TRF_ListReuseScreen.uci)

// Kept rows keep the state they had, including what other mods set on them after the build (LWOTC disables officers and
// soldiers in other squads); rows spawned by the reconcile get the base pass.
simulated function UpdateList()
{
	local UIPersonnel_ListItem Row;
	local array<UIPersonnel_ListItem> Spawned;
	local XComGameState_Unit Unit;
	local XComGameState_MissionSite MissionState;
	local bool bAllowWounded, bHasRankLimits;
	local int MinRank, MaxRank;

	if (!class'TRF_Settings'.default.bFastLists)
	{
		super.UpdateList();
		return;
	}
	if (!Reuse().Reconcile())
	{
		`TRFDbg("Fast lists: Reconcile fell back to the base full build (Squad Select picker UpdateList)");
		super.UpdateList(); // full build and the disabling pass, as base
		return;
	}
	Spawned = Reuse().NewRows;
	if (Spawned.Length == 0)
		return;
	// as UIPersonnel_SquadSelect.UpdateList
	bAllowWounded = HQState.GetGeneratedMissionData(HQState.MissionRef.ObjectID).Mission.AllowDeployWoundedUnits;
	MissionState = XComGameState_MissionSite(`XCOMHISTORY.GetGameStateForObjectID(HQState.MissionRef.ObjectID));
	bHasRankLimits = MissionState.HasRankLimits(MinRank, MaxRank);
	foreach Spawned(Row)
	{
		Unit = XComGameState_Unit(`XCOMHISTORY.GetGameStateForObjectID(Row.UnitRef.ObjectID));
		if (HQState.IsUnitInSquad(Row.UnitRef) || !Unit.CanGoOnMission(bAllowWounded) || (bHasRankLimits && (Unit.GetRank() < MinRank || Unit.GetRank() > MaxRank)))
			Row.SetDisabled(true);
	}
}
