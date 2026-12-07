// Extends an LWOTC class, so it ships as an add-on.
class TRF_LW_SquadBarracks extends UIPersonnel_SquadBarracks;

`include(3RingFixes_LWOTC\Classes\3RingFixes_LWOTCDbg.uci)

// A change of squad or view changes the members, so every row is rebuilt.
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
		super.UpdateList();
		return;
	}

	// Every row gets the base pass again, since a kept row may carry the state of an earlier squad or view.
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
