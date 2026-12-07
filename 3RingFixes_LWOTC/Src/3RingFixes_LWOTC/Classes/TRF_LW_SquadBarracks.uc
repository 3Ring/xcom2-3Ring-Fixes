// LWOTC's Squad Management list with fast-list row reuse (TRF_ListReuse); extends an LWOTC class, so it ships as an add-on.
// The base UpdateList rebuilds every row, then dims units not on the squad's mission and disables units that cannot be transferred.
class TRF_LW_SquadBarracks extends UIPersonnel_SquadBarracks;

`include(3RingFixes_LWOTC\Classes\3RingFixes_LWOTCDbg.uci)

// The squad selection and view the rows were built for: when they change the members change, so every row is rebuilt.
var int ListKey;

`include(3RingFixes\Classes\TRF_ListReuseScreen.uci)

simulated function UpdateList()
{
	local UIPersonnel_ListItem Row;
	local XComGameState_LWPersistentSquad SquadState;
	local float RowAlpha;
	local bool RowDisabled;
	local int i, Key;

	if (!class'TRF_Settings'.default.bFastLists)
	{
		super.UpdateList();
		return;
	}
	Key = CurrentSquadSelection * 2 + (bViewUnassignedSoldiers ? 1 : 0);
	if (Key != ListKey)
	{
		`TRFLWDbg("Fast lists LWOTC: squad or view changed (ListKey " $ ListKey $ " -> " $ Key $ ") so the list gets a full rebuild");
		ListKey = Key;
		Reuse().bForceFull = true;
	}
	if (!Reuse().Reconcile())
	{
		`TRFLWDbg("Fast lists LWOTC: Reconcile returned false so the base full build runs (squad " $ CurrentSquadSelection $ ")");
		super.UpdateList(); // full build and the dimming pass, as base
		return;
	}

	// The base pass again, on rows that may carry the state of an earlier squad or view: set each row's target, only where it differs.
	SquadState = GetCurrentSquad();
	for (i = 0; i < m_kList.itemCount; i++)
	{
		Row = UIPersonnel_ListItem(m_kList.GetItem(i));
		RowAlpha = (SquadState != none && SquadState.IsDeployedOnMission() && !SquadState.IsSoldierOnMission(Row.UnitRef)) ? 30.0 : 100.0;
		RowDisabled = Reuse().TutorialDisabled(Row.UnitRef) || !CanTransferSoldier(Row.UnitRef);
		if (Row.Alpha != RowAlpha)
			Row.SetAlpha(RowAlpha);
		if (Row.IsDisabled != RowDisabled)
			Row.SetDisabled(RowDisabled);
	}
}
