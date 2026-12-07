// Armory soldier list with fast-list row reuse (TRF_ListReuse). The base UpdateList rebuilds every row, then disables soldiers on covert actions.
class TRF_UIPersonnel_Armory extends UIPersonnel_Armory;

`include(3RingFixes\Classes\3RingFixesDbg.uci)
`include(3RingFixes\Classes\TRF_ListReuseScreen.uci)

simulated function UpdateList()
{
	local UIPersonnel_ListItem Row;
	local array<UIPersonnel_ListItem> Spawned;

	if (!class'TRF_Settings'.default.bFastLists)
	{
		super.UpdateList();
		return;
	}
	if (!Reuse().Reconcile())
	{
		`TRFDbg("Fast lists: Reconcile fell back to the base full build (Armory UpdateList)");
		super.UpdateList(); // full build, as base
		return;
	}
	Spawned = Reuse().NewRows;
	foreach Spawned(Row)
	{
		if (XComGameState_Unit(`XCOMHISTORY.GetGameStateForObjectID(Row.UnitRef.ObjectID)).IsOnCovertAction())
			Row.SetDisabled(true);
	}
}
