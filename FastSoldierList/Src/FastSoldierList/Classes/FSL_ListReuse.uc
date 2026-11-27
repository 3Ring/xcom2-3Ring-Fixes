// Row reuse for a UIPersonnel soldier list: reconciles the rows with the sorted data instead of destroying and
// respawning them, and keeps the scroll position the way the base list's rebuild would not. One instance per screen
// (FSL_UIPersonnel_Armory and the FastSoldierList - LWOTC add-on's squad screen call it from their overrides).
// Base behaviour being replaced: UIPersonnel.UpdateList = m_kList.ClearItems + PopulateListInstantly (SrcOrig
// UIPersonnel.uc:373-374).
class FSL_ListReuse extends Object;

`include(FastSoldierList\Classes\FastSoldierListDbg.uci)

var UIPersonnel Screen;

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
// True when the next Reconcile must rebuild every row (the screen's membership changed).
var bool bForceFull;

// True while RefreshData runs (open, return, sort).
var bool bRefreshing;
// Reconcile calls so far in this RefreshData (the first is the base's, later ones come from the event).
var int UpdateCalls;
// True if the first Reconcile of this RefreshData reconciled the rows, so the scrollbar is the one the user scrolled.
var bool bKept;
// Rows the last Reconcile spawned.
var array<UIPersonnel_ListItem> NewRows;

// Both calls: Smooth Scrolling's SetThumbAtPercent skips an unchanged percent and animates otherwise
// (SmoothScrolling_UIScrollbar.uc:52-55), SetPercent sets percent, start and goal at once (:93-98); the vanilla
// scrollbar calls the Flash thumb only from SetThumbAtPercent (UIScrollbar.uc:73-77, SetPercent :130-137).
function ScrollTo(float Percent)
{
	if (Screen.m_kList.Scrollbar != none)
	{
		Screen.m_kList.Scrollbar.SetThumbAtPercent(Percent);
		Screen.m_kList.Scrollbar.SetPercent(Percent);
	}
}

// Call before the base RefreshData; pass the result to EndRefresh.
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
// position is set again, to the saved percent on a return whose first Reconcile reconciled (bKept), else to the top.
function float BeginRefresh()
{
	bKept = false;
	UpdateCalls = 0;
	bRefreshing = true;
	return Screen.m_kList.Scrollbar != none ? Screen.m_kList.Scrollbar.percent : 0.0;
}

function EndRefresh(float Saved)
{
	bRefreshing = false;
	`FSLDbg("FSLDbg: scroll " $ ((bReturning && bKept) ? "kept at " $ Saved : "reset to top") $ " after refresh (bReturning=" $ bReturning $ " bKept=" $ bKept $ ")");
	ScrollTo((bReturning && bKept) ? Saved : 0.0);
}

// Units whose rows may be stale after history frames SeenIndex+1 .. Now: units in a frame, owners of items and other
// components in a frame, and the bondmates of all of those. Frames are read with GetGameStateFromHistory(i), whose
// defaults (eReturnType_Reference, bDelta=true) return the delta state holding just the objects frame i changed.
function bool GetChangedUnits(out array<int> Changed)
{
	local XComGameStateHistory History;
	local XComGameState Frame;
	local XComGameState_BaseObject Obj;
	local XComGameState_Unit Unit;
	local StateObjectReference BondRef;
	local int i, n;

	History = `XCOMHISTORY;
	if (History.GetCurrentHistoryIndex() - SeenIndex > MAX_RETURN_FRAMES)
	{
		`FSLDbg("FSLDbg: too many history frames since last refresh (" $ (History.GetCurrentHistoryIndex() - SeenIndex) $ " > " $ MAX_RETURN_FRAMES $ ") so a full rebuild is needed");
		return false;
	}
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

// For the screen's SortData, before the base's: with the Status sort, computes each unit's key once. The screen's SortByStatus
// override then compares through CompareStatus. (Array.Sort calls the delegate in the screen's own context, so the comparator
// has to be a function of the screen.)
function PrepareStatusKeys()
{
	local array<StateObjectReference> Data;
	local StateObjectReference Ref;
	local StatusKey Key;
	local XComGameState_Unit Unit;

	StatusKeys.Length = 0;
	if (Screen.m_eSortType != ePersonnelSoldierSortType_Status)
	{
		`FSLDbg("FSLDbg: no status keys prepared because the sort type is not Status (" $ int(Screen.m_eSortType) $ ")");
		return;
	}
	Data = Screen.GetCurrentData();
	foreach Data(Ref)
	{
		Unit = XComGameState_Unit(`XCOMHISTORY.GetGameStateForObjectID(Ref.ObjectID));
		Key.ObjectID = Ref.ObjectID;
		Key.Status = class'UIUtilities_Strategy'.static.GetPersonnelStatus(Unit);
		Key.bShaken = Unit.bIsShaken;
		Key.MentalState = Unit.GetMentalState();
		StatusKeys.AddItem(Key);
	}
}

// Same ordering as UIPersonnel.SortByStatus.
function int CompareStatus(StateObjectReference A, StateObjectReference B)
{
	local StatusKey KeyA, KeyB;

	KeyA = StatusKeys[StatusKeys.Find('ObjectID', A.ObjectID)];
	KeyB = StatusKeys[StatusKeys.Find('ObjectID', B.ObjectID)];
	if (KeyA.bShaken != KeyB.bShaken)
	{
		if (KeyA.bShaken)
			return Screen.m_bFlipSort ? -1 : 1;
		return Screen.m_bFlipSort ? 1 : -1;
	}
	if (KeyA.MentalState != KeyB.MentalState)
	{
		if (KeyA.MentalState > KeyB.MentalState)
			return Screen.m_bFlipSort ? -1 : 1;
		return Screen.m_bFlipSort ? 1 : -1;
	}
	if (KeyA.Status < KeyB.Status)
		return Screen.m_bFlipSort ? -1 : 1;
	if (KeyA.Status > KeyB.Status)
		return Screen.m_bFlipSort ? 1 : -1;
	return 0;
}

// The screen's UpdateList: true if the rows were reconciled (new rows are in NewRows; the screen finishes them as its base
// would), false if the screen must do the base's full build (the history index is recorded either way).
function bool Reconcile()
{
	local array<StateObjectReference> CurrentData;
	local array<int> Changed;
	local UIPersonnel_ListItem Row;
	local int i, j, SelIdx;
	local bool bFull;

	CurrentData = Screen.GetCurrentData();
	if (bRefreshing)
		UpdateCalls++;
	bFull = bForceFull || Screen.m_kList.itemCount == 0 || CurrentData.Length == 0 || (bReturning && !GetChangedUnits(Changed));
	`FSLDbg("FSLDbg: Reconcile full=" $ bFull $ " (bForceFull=" $ bForceFull $ " itemCount=" $ Screen.m_kList.itemCount $ " dataLength=" $ CurrentData.Length $ " bReturning=" $ bReturning $ " changedUnits=" $ Changed.Length $ ")");
	bForceFull = false;
	NewRows.Length = 0;
	if (bFull)
	{
		SeenIndex = `XCOMHISTORY.GetCurrentHistoryIndex();
		return false;
	}
	bKept = bKept || (bRefreshing && UpdateCalls == 1);
	SeenIndex = `XCOMHISTORY.GetCurrentHistoryIndex();

	SelIdx = Screen.m_kList.SelectedIndex;
	Screen.m_kList.SetSelectedIndex(-1); // as UIList.ClearItems sets SelectedIndex = -1 (:224)
	Screen.HQState = class'UIUtilities_Strategy'.static.GetXComHQ();

	for (i = Screen.m_kList.itemCount - 1; i >= 0; i--)
	{
		Row = UIPersonnel_ListItem(Screen.m_kList.GetItem(i));
		if (CurrentData.Find('ObjectID', Row.UnitRef.ObjectID) == INDEX_NONE || Changed.Find(Row.UnitRef.ObjectID) != INDEX_NONE)
			Row.Remove(); // changed units are respawned below
	}

	for (i = 0; i < CurrentData.Length; i++)
	{
		if (FindRow(CurrentData[i].ObjectID) != none)
			continue;
		// as UIPersonnel.PopulateListInstantly (UIPersonnel.uc:391-405)
		if (Screen.m_eListType == eUIPersonnel_Soldiers || Screen.m_eCurrentTab == eUIPersonnel_Soldiers)
		{
			Row = Screen.Spawn(class'UIPersonnel_SoldierListItem', Screen.m_kList.itemContainer);
			Row.InitListItem(CurrentData[i]);
			Row.SetDisabled(TutorialDisabled(CurrentData[i]));
		}
		else if (Screen.m_eListType == eUIPersonnel_Deceased || Screen.m_eCurrentTab == eUIPersonnel_Deceased)
		{
			Row = Screen.Spawn(class'UIPersonnel_DeceasedListItem', Screen.m_kList.itemContainer);
			Row.InitListItem(CurrentData[i]);
		}
		else
		{
			Row = Screen.Spawn(class'UIPersonnel_ListItem', Screen.m_kList.itemContainer);
			Row.InitListItem(CurrentData[i]);
		}
		NewRows.AddItem(Row);
	}

	// Put the rows in data order. SwapChildren also swaps the navigator's controls (UIPanel.uc:974-979).
	for (i = 0; i < CurrentData.Length; i++)
	{
		for (j = i; UIPersonnel_ListItem(Screen.m_kList.GetItem(j)).UnitRef.ObjectID != CurrentData[i].ObjectID; j++) {}
		if (j != i)
			Screen.m_kList.ItemContainer.SwapChildren(i, j);
	}
	Screen.m_kList.RealizeItems();

	// as UIPersonnel.UpdateList (UIPersonnel.uc:376-385)
	if ((SelIdx < 0 || SelIdx >= Screen.m_kList.itemCount) && Screen.m_kList.itemCount > 0 && `ISCONTROLLERACTIVE)
		SelIdx = 0;
	Screen.m_kList.SetSelectedIndex(SelIdx);
	Screen.m_kList.Navigator.SetSelected(Screen.m_kList.GetItem(SelIdx));
	Screen.Navigator.SetSelected(Screen.m_kList);

	// a reconcile outside RefreshData (a filter Apply: UIFMA3PersonnelFilterPanel.ApplyFilters(true) calls UpdateData,
	// SortData, UpdateList, no event) goes to the top, where the fresh scrollbar of a base rebuild starts
	// (UIList.ClearItems :226-230; pct 0.0000 on open, stock3.launch.log:3485)
	if (!bRefreshing)
	{
		`FSLDbg("FSLDbg: scroll reset to top (reconcile outside RefreshData)");
		ScrollTo(0.0);
	}
	return true;
}

// The disabled state UIPersonnel.PopulateListInstantly gives a soldier row (UIPersonnel.uc:401).
function bool TutorialDisabled(StateObjectReference Ref)
{
	return !class'XComGameState_HeadquartersXCom'.static.IsObjectiveCompleted('T0_M2_WelcomeToArmory') && Ref != Screen.HQState.TutorialSoldier;
}

function UIPersonnel_ListItem FindRow(int UnitID)
{
	local UIPersonnel_ListItem Row;
	local int i;

	for (i = 0; i < Screen.m_kList.itemCount; i++)
	{
		Row = UIPersonnel_ListItem(Screen.m_kList.GetItem(i));
		if (Row.UnitRef.ObjectID == UnitID)
			return Row;
	}
	return none;
}
