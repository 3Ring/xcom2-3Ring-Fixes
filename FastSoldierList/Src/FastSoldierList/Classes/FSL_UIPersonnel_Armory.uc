// Armory soldier list that reconciles its rows with the sorted data instead of destroying and respawning them.
// Base behaviour being replaced: UIPersonnel.UpdateList = m_kList.ClearItems + PopulateListInstantly (SrcOrig
// UIPersonnel.uc:373-374), then UIPersonnel_Armory.UpdateList disables soldiers on covert actions (UIPersonnel_Armory.uc:13-32).
class FSL_UIPersonnel_Armory extends UIPersonnel_Armory;

// History index the list was last built or reconciled at.
var int SeenIndex;

// What UIPersonnel.SortByStatus reads from a unit. Computed once per unit and sort: the base comparator calls
// GetPersonnelStatus for both units on every comparison (UIPersonnel.uc:608-617).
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

// Both calls: Smooth Scrolling's SetThumbAtPercent skips an unchanged percent and animates otherwise
// (SmoothScrolling_UIScrollbar.uc:52-55), SetPercent sets percent, start and goal at once (:93-98); the vanilla
// scrollbar calls the Flash thumb only from SetThumbAtPercent (UIScrollbar.uc:73-77, SetPercent :130-137).
simulated function ScrollTo(float Percent)
{
	if (m_kList.Scrollbar != none)
	{
		m_kList.Scrollbar.SetThumbAtPercent(Percent);
		m_kList.Scrollbar.SetPercent(Percent);
	}
}

// RefreshData ends with the UIPersonnel_OnSortFinished event (UIPersonnel.uc:319). LWOTC's listener on it
// (X2EventListener_Headquarters.uc:313-359, priority 90) calls SetThumbAtPercent(SelectedIndex / (ItemCount - 1)) on the
// list's scrollbar. The base UpdateList removes the scrollbar (UIList.ClearItems :226-230) and the rows added respawn
// one (UIList.ItemAdded :125, RealizeMaskAndScrollbar :744-748), which the listener then moves. In stock3.launch.log
// (run with WOTCFilteredMenus) the list ends at the top after a return or sort and the scrollbar object counter advances
// by 3 per variant (SmoothScrolling_UIScrollbar_2, _5, _8, _11 at :3901, :4428, :4782, :5141). WOTCFilteredMenus
// ReapplyFilters (X2FMA3UIPersonnelFilterReapplicationListener.uc:26, priority 50, same event) trims m_arrSoldiers and
// calls UpdateList again (UIFMA3PersonnelFilterPanel.ApplyFilters :52,:59), the likely reason the listener's move is discarded.
// Its first call on screen open finds no panel yet (:44-50 there), and the first-open scrollbar is at pct -0.0455 in
// stock3.launch.log:3561. A reconcile keeps its scrollbar, so the listener's move would stick: after the event the
// position is set again, to the saved percent on a return whose first UpdateList reconciled (bKept), else to the top.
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
				// bond read from the frame's own copy of the unit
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
	m_kList.SetSelectedIndex(-1); // as UIList.ClearItems sets SelectedIndex = -1 (:224)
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
		// as UIPersonnel.PopulateListInstantly (UIPersonnel.uc:391-405)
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

	// Put the rows in data order. SwapChildren also swaps the navigator's controls (UIPanel.uc:974-979).
	for (i = 0; i < CurrentData.Length; i++)
	{
		for (j = i; UIPersonnel_ListItem(m_kList.GetItem(j)).UnitRef.ObjectID != CurrentData[i].ObjectID; j++) {}
		if (j != i)
			m_kList.ItemContainer.SwapChildren(i, j);
	}
	m_kList.RealizeItems();

	// as UIPersonnel.UpdateList (UIPersonnel.uc:376-385)
	if ((SelIdx < 0 || SelIdx >= m_kList.itemCount) && m_kList.itemCount > 0 && `ISCONTROLLERACTIVE)
		SelIdx = 0;
	m_kList.SetSelectedIndex(SelIdx);
	m_kList.Navigator.SetSelected(m_kList.GetItem(SelIdx));
	Navigator.SetSelected(m_kList);

	// a reconcile outside RefreshData (a filter Apply: UIFMA3PersonnelFilterPanel.ApplyFilters(true) calls UpdateData,
	// SortData, UpdateList, no event) goes to the top, where the fresh scrollbar of a base rebuild starts
	// (UIList.ClearItems :226-230; pct 0.0000 on open, stock3.launch.log:3485)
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
