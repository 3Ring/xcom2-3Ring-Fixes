// LWOTC's Squad Management list (UIPersonnel_SquadBarracks) with the FastSoldierList row reuse (FSL_ListReuse).
// Extends an LWOTC class, so this package ships as its own mod that requires LWOTC and FastSoldierList.
// Base behaviour being replaced: UIPersonnel_SquadBarracks.UpdateList = UIPersonnel.UpdateList (ClearItems +
// PopulateListInstantly), then a pass over every row that dims units not on the squad's mission (SetAlpha(30)) and
// disables units that cannot be transferred (UIPersonnel_SquadBarracks.uc:487-513).
class FSL_LW_SquadBarracks extends UIPersonnel_SquadBarracks;

`include(FastSoldierList_LWOTC\Classes\FastSoldierList_LWOTCDbg.uci)

var FSL_ListReuse Reuse;
// The squad selection and view the rows were built for: when they change the members change, so every row is rebuilt.
var int ListKey;

simulated function FSL_ListReuse R()
{
	if (Reuse == none)
	{
		Reuse = new class'FSL_ListReuse';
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

	Saved = R().BeginRefresh();
	super.RefreshData();
	R().EndRefresh(Saved);
}

function SortData()
{
	R().PrepareStatusKeys();
	super.SortData();
	R().StatusKeys.Length = 0;
}

// The base comparator reads each unit's status on every comparison (UIPersonnel.uc:608-617); with keys prepared, use those.
simulated function int SortByStatus(StateObjectReference A, StateObjectReference B)
{
	return R().StatusKeys.Length > 0 ? R().CompareStatus(A, B) : super.SortByStatus(A, B);
}

simulated function UpdateList()
{
	local UIPersonnel_ListItem Row;
	local XComGameState_LWPersistentSquad SquadState;
	local float RowAlpha;
	local bool RowDisabled;
	local int i, Key;

	Key = CurrentSquadSelection * 2 + (bViewUnassignedSoldiers ? 1 : 0);
	if (Key != ListKey)
	{
		`FSLLWDbg("FSLLWDbg: squad or view changed (ListKey " $ ListKey $ " -> " $ Key $ ") so the list gets a full rebuild");
		ListKey = Key;
		R().bForceFull = true;
	}
	if (!R().Reconcile())
	{
		`FSLLWDbg("FSLLWDbg: Reconcile returned false so the base full build runs (squad " $ CurrentSquadSelection $ ")");
		super.UpdateList(); // full build and the dimming pass, as base
		return;
	}

	// The base pass again, on rows that may carry the state of an earlier squad or view: set each row's target, only where it differs.
	SquadState = GetCurrentSquad();
	for (i = 0; i < m_kList.itemCount; i++)
	{
		Row = UIPersonnel_ListItem(m_kList.GetItem(i));
		RowAlpha = (SquadState != none && SquadState.IsDeployedOnMission() && !SquadState.IsSoldierOnMission(Row.UnitRef)) ? 30.0 : 100.0;
		RowDisabled = R().TutorialDisabled(Row.UnitRef) || !CanTransferSoldier(Row.UnitRef);
		if (Row.Alpha != RowAlpha)
			Row.SetAlpha(RowAlpha);
		if (Row.IsDisabled != RowDisabled)
			Row.SetDisabled(RowDisabled);
	}
}
