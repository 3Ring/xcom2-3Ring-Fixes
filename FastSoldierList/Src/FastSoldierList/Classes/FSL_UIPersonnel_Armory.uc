// Armory soldier list that reconciles its rows with the sorted data instead of destroying and respawning them
// (FSL_ListReuse). Base behaviour being replaced: UIPersonnel.UpdateList = m_kList.ClearItems + PopulateListInstantly
// (SrcOrig UIPersonnel.uc:373-374), then UIPersonnel_Armory.UpdateList disables soldiers on covert actions
// (UIPersonnel_Armory.uc:13-32).
class FSL_UIPersonnel_Armory extends UIPersonnel_Armory;

`include(FastSoldierList\Classes\FastSoldierListDbg.uci)

var FSL_ListReuse Reuse;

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
	`FSLDbg("FSLDbg: return detected (OnReceiveFocus)");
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
`if(`isdefined(debug))
	if (R().StatusKeys.Length == 0)
	{
		`FSLDbg("FSLDbg: status sort fell back to the base comparator (no keys prepared)");
	}
`endif
	return R().StatusKeys.Length > 0 ? R().CompareStatus(A, B) : super.SortByStatus(A, B);
}

simulated function UpdateList()
{
	local UIPersonnel_ListItem Row;
	local array<UIPersonnel_ListItem> Spawned;

	if (!R().Reconcile())
	{
		`FSLDbg("FSLDbg: Reconcile fell back to the base full build (Armory UpdateList)");
		super.UpdateList(); // full build, as base
		return;
	}
	Spawned = R().NewRows;
	foreach Spawned(Row)
	{
		if (XComGameState_Unit(`XCOMHISTORY.GetGameStateForObjectID(Row.UnitRef.ObjectID)).IsOnCovertAction())
			Row.SetDisabled(true);
	}
}
