// LWOTC's Squad Management list (UIPersonnel_SquadBarracks) with the FastSoldierList row reuse (FSL_ListReuse).
// Extends an LWOTC class, so this package ships as its own mod that requires LWOTC and FastSoldierList.
// Base behaviour being replaced: UIPersonnel_SquadBarracks.UpdateList = UIPersonnel.UpdateList (ClearItems +
// PopulateListInstantly), then a pass over every row that dims units not on the squad's mission (SetAlpha(30)) and
// disables units that cannot be transferred (UIPersonnel_SquadBarracks.uc:487-513).
class FSL_LW_SquadBarracks extends UIPersonnel_SquadBarracks;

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
	local int i, Key;

	Key = CurrentSquadSelection * 2 + (bViewUnassignedSoldiers ? 1 : 0);
	if (Key != ListKey)
	{
		ListKey = Key;
		R().bForceFull = true;
	}
	if (!R().Reconcile())
	{
		super.UpdateList(); // full build and the dimming pass, as base
		return;
	}

	// The base pass again, on rows that may carry the state of an earlier squad or view: reset, then apply.
	SquadState = GetCurrentSquad();
	for (i = 0; i < m_kList.itemCount; i++)
	{
		Row = UIPersonnel_ListItem(m_kList.GetItem(i));
		Row.SetAlpha(100);
		Row.SetDisabled(R().TutorialDisabled(Row.UnitRef));
		if (SquadState != none && SquadState.IsDeployedOnMission() && !SquadState.IsSoldierOnMission(Row.UnitRef))
			Row.SetAlpha(30);
		if (!CanTransferSoldier(Row.UnitRef))
			Row.SetDisabled(true);
	}
}
