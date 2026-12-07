// Squad Select At Any Time's soldier picker (SSAAT_UIPersonnel_Select, which it swaps in for Squad Select's own picker) with the
// 3RingFixes row reuse (TRF_ListReuse). Extends a Squad Select At Any Time class, so this package ships as its own mod that
// requires Squad Select At Any Time and 3RingFixes. Base behaviour being replaced: SSAAT_UIPersonnel_Select.UpdateList =
// UIPersonnel.UpdateList (ClearItems + PopulateListInstantly), then a pass that disables every row its slot's CanUnitBeSelectedFn
// rejects (SSAAT_UIPersonnel_Select.uc:28-48).
class TRF_SSAAT_Select extends SSAAT_UIPersonnel_Select;

`include(3RingFixes_SSAAT\Classes\3RingFixes_SSAATDbg.uci)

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

// Kept rows keep the state they had, including what other mods set on them after the build; rows spawned by the reconcile get the base pass.
simulated function UpdateList()
{
	local UIPersonnel_ListItem Row;
	local array<UIPersonnel_ListItem> Spawned;
	local delegate<SSAAT_SquadSelectConfiguration.CanUnitBeSelected> CanUnitBeSelectedFn;

	if (!class'TRF_Settings'.default.bFastLists)
	{
		super.UpdateList();
		return;
	}
	if (!R().Reconcile())
	{
		`TRFSADbg("Fast lists SSAAT: Reconcile fell back to the base full build (SSAAT picker UpdateList)");
		super.UpdateList(); // full build and the disabling pass, as base
		return;
	}
	// as SSAAT_UIPersonnel_Select.UpdateList (SSAAT_UIPersonnel_Select.uc:35-47)
	CanUnitBeSelectedFn = SlotConfig.CanUnitBeSelectedFn;
	Spawned = R().NewRows;
	foreach Spawned(Row)
	{
		if (!CanUnitBeSelectedFn(XComGameState_Unit(`XCOMHISTORY.GetGameStateForObjectID(Row.UnitRef.ObjectID)), SlotIndex))
			Row.SetDisabled(true);
	}
}
