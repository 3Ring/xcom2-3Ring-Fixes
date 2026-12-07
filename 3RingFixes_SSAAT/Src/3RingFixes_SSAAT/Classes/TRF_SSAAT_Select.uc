// Squad Select At Any Time's soldier picker with fast-list row reuse (TRF_ListReuse); extends an SSAAT class, so it ships as an add-on.
// The base UpdateList rebuilds every row, then disables each one its slot's CanUnitBeSelectedFn rejects.
class TRF_SSAAT_Select extends SSAAT_UIPersonnel_Select;

`include(3RingFixes_SSAAT\Classes\3RingFixes_SSAATDbg.uci)
`include(3RingFixes\Classes\TRF_ListReuseScreen.uci)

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
	if (!Reuse().Reconcile())
	{
		`TRFSADbg("Fast lists SSAAT: Reconcile fell back to the base full build (SSAAT picker UpdateList)");
		super.UpdateList(); // full build and the disabling pass, as base
		return;
	}
	// as SSAAT_UIPersonnel_Select.UpdateList
	CanUnitBeSelectedFn = SlotConfig.CanUnitBeSelectedFn;
	Spawned = Reuse().NewRows;
	foreach Spawned(Row)
	{
		if (!CanUnitBeSelectedFn(XComGameState_Unit(`XCOMHISTORY.GetGameStateForObjectID(Row.UnitRef.ObjectID)), SlotIndex))
			Row.SetDisabled(true);
	}
}
