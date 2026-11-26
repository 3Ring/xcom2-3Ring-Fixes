// Armory soldier list that reconciles its rows with the sorted data instead of destroying and respawning them.
// Base behaviour being replaced: UIPersonnel.UpdateList (CHL) = m_kList.ClearItems + PopulateListInstantly, then
// UIPersonnel_Armory.UpdateList disables soldiers on covert actions.
class FSL_UIPersonnel_Armory extends UIPersonnel_Armory;

// History index the list was last built or reconciled at.
var int SeenIndex;

// What UIPersonnel.SortByStatus reads from a unit. Computed once per unit and sort: the base comparator calls
// GetPersonnelStatus (string building plus CHL override events) for both units on every comparison.
struct StatusKey
{
	var int ObjectID;
	var string Status;
	var bool bShaken;
	var int MentalState;
};
var array<StatusKey> StatusKeys;

// More history frames than this since the last refresh: rebuild everything instead of scanning the frames.
const MAX_RETURN_FRAMES = 100;
// True while OnReceiveFocus runs (return from another screen): only then are history changes looked at.
var bool bReturning;

// True while RefreshData runs (open, return, sort).
var bool bRefreshing;
// UpdateList calls so far in this RefreshData (the first is the base's, later ones come from the event).
var int UpdateCalls;
// True if the first UpdateList of this RefreshData reconciled the rows, so the scrollbar is the one the user scrolled.
var bool bKept;

simulated function OnReceiveFocus()
{
	bReturning = true;
	super.OnReceiveFocus();
	bReturning = false;
}

// Both calls: Smooth Scrolling's SetThumbAtPercent skips an unchanged percent and animates otherwise, and the vanilla
// scrollbar moves its thumb only through it; SetPercent sets position and goal at once and cancels an animation.
simulated function ScrollTo(float Percent)
{
	if (m_kList.Scrollbar != none)
	{
		m_kList.Scrollbar.SetThumbAtPercent(Percent);
		m_kList.Scrollbar.SetPercent(Percent);
	}
}

// RefreshData ends with the UIPersonnel_OnSortFinished event, whose LWOTC listener
// (X2EventListener_Headquarters.OnUIPersonnelDataRefreshed) scrolls the list to the selected row with
// SetThumbAtPercent(SelectedIndex / (ItemCount - 1)). In stock, CHL's UpdateList respawns the scrollbar at once
// (ClearItems, then rows added: UIList.RealizeMaskAndScrollbar) and the listener moves it; stock ends at the top only
// because WOTCFilteredMenus ReapplyFilters (priority 50, inside the same event) rebuilds the list again and discards
// that scrollbar (two scrollbars spawn per return or sort in stock3.launch.log). On first open, with no filter panel
// yet, the listener's move lasts (pct -0.0455 in stock3.launch.log). A reconcile keeps its scrollbar, so the move would
// stick: after the event the position is set again, to the saved percent on a return whose first UpdateList reconciled
// (bKept), else to the top, as the stock rebuild ends.
simulated function RefreshData()
{
	local float Saved;

	Saved = m_kList.Scrollbar != none ? m_kList.Scrollbar.percent : 0.0;
	bKept = false;
	UpdateCalls = 0;
	bRefreshing = true;
	super.RefreshData();
	bRefreshing = false;
	ScrollTo((bReturning && bKept) ? Saved : 0.0);
}

// Units whose rows may be stale after history frames SeenIndex+1 .. Now: units in a frame, owners of items and other
// components in a frame, and the bondmates of all of those. Frames are read with GetGameStateFromHistory(i), whose
// defaults (eReturnType_Reference, bDelta=true) return the delta state holding just the objects frame i changed.
simulated function bool GetChangedUnits(out array<int> Changed)
{
	local XComGameStateHistory History;
	local XComGameState Frame;
	local XComGameState_BaseObject Obj;
	local XComGameState_Unit Unit;
	local StateObjectReference BondRef;
	local int i, n;

	History = `XCOMHISTORY;
	if (History.GetCurrentHistoryIndex() - SeenIndex > MAX_RETURN_FRAMES)
		return false;
	for (i = SeenIndex + 1; i <= History.GetCurrentHistoryIndex(); i++)
	{
		Frame = History.GetGameStateFromHistory(i);
		foreach Frame.IterateByClassType(class'XComGameState_BaseObject', Obj)
		{
			Unit = XComGameState_Unit(Obj);
			if (Unit != none)
			{
				Changed.AddItem(Obj.ObjectID);
				// the frame's own copy: a dismissed unit is gone from the current state, and FireUnit edits the survivor's bonds without a frame
				if (Unit.HasSoldierBond(BondRef))
					Changed.AddItem(BondRef.ObjectID);
			}
			else if (XComGameState_Item(Obj) != none)
				Changed.AddItem(XComGameState_Item(Obj).OwnerStateObject.ObjectID);
			else if (Obj.OwningObjectId > 0)
				Changed.AddItem(Obj.OwningObjectId);
		}
	}
	n = Changed.Length;
	for (i = 0; i < n; i++)
	{
		Unit = XComGameState_Unit(History.GetGameStateForObjectID(Changed[i]));
		if (Unit != none && Unit.HasSoldierBond(BondRef))
			Changed.AddItem(BondRef.ObjectID);
	}
	return true;
}

function SortData()
{
	local array<StateObjectReference> Data;
	local StateObjectReference Ref;
	local StatusKey Key;
	local XComGameState_Unit Unit;

	if (m_eSortType != ePersonnelSoldierSortType_Status)
	{
		super.SortData();
		return;
	}
	StatusKeys.Length = 0;
	Data = GetCurrentData();
	foreach Data(Ref)
	{
		Unit = XComGameState_Unit(`XCOMHISTORY.GetGameStateForObjectID(Ref.ObjectID));
		Key.ObjectID = Ref.ObjectID;
		Key.Status = class'UIUtilities_Strategy'.static.GetPersonnelStatus(Unit);
		Key.bShaken = Unit.bIsShaken;
		Key.MentalState = Unit.GetMentalState();
		StatusKeys.AddItem(Key);
	}
	SortCurrentData(SortByStatusKeys);
	StatusKeys.Length = 0;
	m_bDirtySortHeaders = false;
	UpdateSortHeaders();
}

// Same ordering as UIPersonnel.SortByStatus.
simulated function int SortByStatusKeys(StateObjectReference A, StateObjectReference B)
{
	local StatusKey KeyA, KeyB;

	KeyA = StatusKeys[StatusKeys.Find('ObjectID', A.ObjectID)];
	KeyB = StatusKeys[StatusKeys.Find('ObjectID', B.ObjectID)];
	if (KeyA.bShaken != KeyB.bShaken)
	{
		if (KeyA.bShaken)
			return m_bFlipSort ? -1 : 1;
		return m_bFlipSort ? 1 : -1;
	}
	if (KeyA.MentalState != KeyB.MentalState)
	{
		if (KeyA.MentalState > KeyB.MentalState)
			return m_bFlipSort ? -1 : 1;
		return m_bFlipSort ? 1 : -1;
	}
	if (KeyA.Status < KeyB.Status)
		return m_bFlipSort ? -1 : 1;
	if (KeyA.Status > KeyB.Status)
		return m_bFlipSort ? 1 : -1;
	return 0;
}

simulated function UpdateList()
{
	local array<StateObjectReference> CurrentData;
	local array<int> Changed;
	local UIPersonnel_ListItem Row;
	local int i, j, SelIdx;

	CurrentData = GetCurrentData();
	if (bRefreshing)
		UpdateCalls++;
	if (m_kList.itemCount == 0 || CurrentData.Length == 0 || (bReturning && !GetChangedUnits(Changed)))
	{
		super.UpdateList(); // full build, as base
		SeenIndex = `XCOMHISTORY.GetCurrentHistoryIndex();
		return;
	}
	bKept = bKept || (bRefreshing && UpdateCalls == 1);
	SeenIndex = `XCOMHISTORY.GetCurrentHistoryIndex();

	SelIdx = m_kList.SelectedIndex;
	m_kList.SetSelectedIndex(-1); // the focused row loses focus, as in ClearItems
	HQState = class'UIUtilities_Strategy'.static.GetXComHQ();

	for (i = m_kList.itemCount - 1; i >= 0; i--)
	{
		Row = UIPersonnel_ListItem(m_kList.GetItem(i));
		if (CurrentData.Find('ObjectID', Row.UnitRef.ObjectID) == INDEX_NONE || Changed.Find(Row.UnitRef.ObjectID) != INDEX_NONE)
			Row.Remove(); // changed units are respawned below
	}

	for (i = 0; i < CurrentData.Length; i++)
	{
		if (FindRow(CurrentData[i].ObjectID) != none)
			continue;
		// as CHL PopulateListInstantly
		if (m_eListType == eUIPersonnel_Soldiers || m_eCurrentTab == eUIPersonnel_Soldiers)
		{
			Row = Spawn(class'UIPersonnel_SoldierListItem', m_kList.itemContainer);
			Row.InitListItem(CurrentData[i]);
			Row.SetDisabled(SoldierDisabled(CurrentData[i]));
		}
		else if (m_eListType == eUIPersonnel_Deceased || m_eCurrentTab == eUIPersonnel_Deceased)
		{
			Row = Spawn(class'UIPersonnel_DeceasedListItem', m_kList.itemContainer);
			Row.InitListItem(CurrentData[i]);
		}
		else
		{
			Row = Spawn(class'UIPersonnel_ListItem', m_kList.itemContainer);
			Row.InitListItem(CurrentData[i]);
		}
		if (XComGameState_Unit(`XCOMHISTORY.GetGameStateForObjectID(CurrentData[i].ObjectID)).IsOnCovertAction())
			Row.SetDisabled(true);
	}

	// Put the rows in data order. SwapChildren also swaps the navigator's controls (CHL issue 47).
	for (i = 0; i < CurrentData.Length; i++)
	{
		for (j = i; UIPersonnel_ListItem(m_kList.GetItem(j)).UnitRef.ObjectID != CurrentData[i].ObjectID; j++) {}
		if (j != i)
			m_kList.ItemContainer.SwapChildren(i, j);
	}
	m_kList.RealizeItems();

	// as CHL UpdateList
	if ((SelIdx < 0 || SelIdx >= m_kList.itemCount) && m_kList.itemCount > 0 && `ISCONTROLLERACTIVE)
		SelIdx = 0;
	m_kList.SetSelectedIndex(SelIdx);
	m_kList.Navigator.SetSelected(m_kList.GetItem(SelIdx));
	Navigator.SetSelected(m_kList);

	// a reconcile outside RefreshData (a filter Apply or Reset) goes to the top, as the base rebuild does
	if (!bRefreshing)
		ScrollTo(0.0);
}

simulated function bool SoldierDisabled(StateObjectReference Ref)
{
	return !class'XComGameState_HeadquartersXCom'.static.IsObjectiveCompleted('T0_M2_WelcomeToArmory') && Ref != HQState.TutorialSoldier;
}

simulated function UIPersonnel_ListItem FindRow(int UnitID)
{
	local UIPersonnel_ListItem Row;
	local int i;

	for (i = 0; i < m_kList.itemCount; i++)
	{
		Row = UIPersonnel_ListItem(m_kList.GetItem(i));
		if (Row.UnitRef.ObjectID == UnitID)
			return Row;
	}
	return none;
}
