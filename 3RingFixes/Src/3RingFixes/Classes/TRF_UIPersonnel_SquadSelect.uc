class TRF_UIPersonnel_SquadSelect extends UIPersonnel_SquadSelect;

`include(3RingFixes\Classes\3RingFixesDbg.uci)
`include(3RingFixes\Classes\TRF_ListReuseScreen.uci)

// Only spawned rows get the base pass: kept rows keep their state, including what other mods set on them after the build
// (LWOTC disables officers and soldiers in other squads).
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
		super.UpdateList();
		return;
	}
	Spawned = Reuse().NewRows;
	if (Spawned.Length == 0)
		return;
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
