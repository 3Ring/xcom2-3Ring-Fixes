// Extends an SSAAT class, so it ships as an add-on.
class TRF_SSAAT_Select extends SSAAT_UIPersonnel_Select;

`include(3RingFixes_SSAAT\Classes\3RingFixes_SSAATDbg.uci)
`include(3RingFixes\Classes\TRF_ListReuseScreen.uci)

// Only spawned rows get the base pass: kept rows keep their state, including what other mods set on them after the build.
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
		super.UpdateList();
		return;
	}
	CanUnitBeSelectedFn = SlotConfig.CanUnitBeSelectedFn;
	Spawned = Reuse().NewRows;
	foreach Spawned(Row)
	{
		if (!CanUnitBeSelectedFn(XComGameState_Unit(`XCOMHISTORY.GetGameStateForObjectID(Row.UnitRef.ObjectID)), SlotIndex))
			Row.SetDisabled(true);
	}
}
