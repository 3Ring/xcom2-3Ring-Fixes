// Squad Select's soldier picker that reconciles its rows with the sorted data instead of destroying and respawning them
// (TRF_ListReuse), as TRF_UIPersonnel_Armory does for the Armory list. Base behaviour being replaced:
// UIPersonnel.UpdateList = m_kList.ClearItems + PopulateListInstantly (SrcOrig UIPersonnel.uc:373-374), then
// UIPersonnel_SquadSelect.UpdateList disables soldiers already in the squad, unable to go on the mission, or outside its
// rank limits (UIPersonnel_SquadSelect.uc:18-49). Squad Select At Any Time swaps in its own picker class, which
// 3RingFixes_SSAAT covers.
class TRF_UIPersonnel_SquadSelect extends UIPersonnel_SquadSelect;

`include(3RingFixes\Classes\3RingFixesDbg.uci)

var TRF_ListReuse Reuse;

simulated function TRF_ListReuse R()
{
	if (Reuse == none)
	{
		Reuse = new class'TRF_ListReuse';
		Reuse.Screen = self;
	}
	return Reuse;
}

simulated function OnReceiveFocus()
{
	R().bReturning = true;
	super.OnReceiveFocus();
	R().bReturning = false;
}

simulated function RefreshData()
{
	local float Saved;

	if (!class'TRF_Settings'.default.bFastLists)
	{
		super.RefreshData();
		return;
	}
	Saved = R().BeginRefresh();
	super.RefreshData();
	R().EndRefresh(Saved);
}

function SortData()
{
	if (!class'TRF_Settings'.default.bFastLists)
	{
		super.SortData();
		return;
	}
	R().PrepareStatusKeys();
	super.SortData();
	R().StatusKeys.Length = 0;
}

// The base comparator reads each unit's status on every comparison (UIPersonnel.uc:608-617); with keys prepared, use those.
simulated function int SortByStatus(StateObjectReference A, StateObjectReference B)
{
	return R().StatusKeys.Length > 0 ? R().CompareStatus(A, B) : super.SortByStatus(A, B);
}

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
	if (!R().Reconcile())
	{
		`TRFDbg("Fast lists: Reconcile fell back to the base full build (Squad Select picker UpdateList)");
		super.UpdateList(); // full build and the disabling pass, as base
		return;
	}
	Spawned = R().NewRows;
	if (Spawned.Length == 0)
		return;
	// as UIPersonnel_SquadSelect.UpdateList (UIPersonnel_SquadSelect.uc:31-48)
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
