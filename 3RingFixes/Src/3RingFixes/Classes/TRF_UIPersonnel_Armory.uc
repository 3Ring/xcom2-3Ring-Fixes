class TRF_UIPersonnel_Armory extends UIPersonnel_Armory;

`include(TRF_Dbg.uci)
`include(TRF_ListReuseScreen.uci)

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
		super.UpdateList();
		return;
	}
	Spawned = Reuse().NewRows;
	foreach Spawned(Row)
	{
		if (XComGameState_Unit(`XCOMHISTORY.GetGameStateForObjectID(Row.UnitRef.ObjectID)).IsOnCovertAction())
		{
			Row.SetDisabled(true);
		}
	}
}
