class TRF_ListReuse extends Object;

`include(TRF_Dbg.uci)

var UIPersonnel Screen;

var int SeenIndex;

// Computed once per unit and sort: the base comparator calls GetPersonnelStatus for both units on every comparison.
struct StatusKey
{
	var int ObjectID;
	var string Status;
	var bool bShaken;
	var int MentalState;
};
var array<StatusKey> StatusKeys;

const MAX_RETURN_FRAMES = 100;
var bool bReturning;
var bool bForceFull;

var bool bRefreshing;
// Only the first Reconcile of a RefreshData is the base's; later ones come from UIPersonnel_OnSortFinished listeners.
var int UpdateCalls;
// Set when the first Reconcile of a RefreshData kept the rows, so the scrollbar is still the one the user scrolled.
var bool bKept;
var array<UIPersonnel_ListItem> NewRows;

// Both calls are needed: Smooth Scrolling animates SetThumbAtPercent and needs SetPercent to land at once; the vanilla scrollbar moves its thumb only from SetThumbAtPercent.
function ScrollTo(float Percent)
{
	if (Screen.m_kList.Scrollbar != none)
	{
		Screen.m_kList.Scrollbar.SetThumbAtPercent(Percent);
		Screen.m_kList.Scrollbar.SetPercent(Percent);
	}
}

// RefreshData ends with the UIPersonnel_OnSortFinished event, on which LWOTC's listener moves the scrollbar and WOTCFilteredMenus
// re-applies its filters. A base rebuild makes a fresh scrollbar, so stock ends at the top; a reconcile keeps its scrollbar, so the
// position has to be set again after the event.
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
	`TRFDbg("Fast lists: scroll " $ ((bReturning && bKept) ? "kept at " $ Saved : "reset to top") $ " after refresh (bReturning=" $ bReturning $ " bKept=" $ bKept $ ")");
	ScrollTo((bReturning && bKept) ? Saved : 0.0);
}

// GetGameStateFromHistory(i)'s defaults (eReturnType_Reference, bDelta=true) return the delta state holding just the objects frame i changed.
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
		`TRFDbg("Fast lists: too many history frames since last refresh (" $ (History.GetCurrentHistoryIndex() - SeenIndex) $ " > " $ MAX_RETURN_FRAMES $ ") so a full rebuild is needed");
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
				// the frame's own copy: a bond broken since then still refreshes the former partner's row
				if (Unit.HasSoldierBond(BondRef))
				{
					Changed.AddItem(BondRef.ObjectID);
				}
			}
			else if (XComGameState_Item(Obj) != none)
			{
				Changed.AddItem(XComGameState_Item(Obj).OwnerStateObject.ObjectID);
			}
			else if (Obj.OwningObjectId > 0)
			{
				Changed.AddItem(Obj.OwningObjectId);
			}
		}
	}
	n = Changed.Length;
	for (i = 0; i < n; i++)
	{
		Unit = XComGameState_Unit(History.GetGameStateForObjectID(Changed[i]));
		if (Unit != none && Unit.HasSoldierBond(BondRef))
		{
			Changed.AddItem(BondRef.ObjectID);
		}
	}
	return true;
}

// Array.Sort calls the delegate in the screen's own context, so the comparator has to be a function of the screen.
function PrepareStatusKeys()
{
	local array<StateObjectReference> Data;
	local StateObjectReference Ref;
	local StatusKey Key;
	local XComGameState_Unit Unit;

	StatusKeys.Length = 0;
	if (!class'TRF_Settings'.default.bFastLists || Screen.m_eSortType != ePersonnelSoldierSortType_Status)
	{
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

// Must order as UIPersonnel.SortByStatus does.
function int CompareStatus(StateObjectReference A, StateObjectReference B)
{
	local StatusKey KeyA, KeyB;
	local int Sign;

	KeyA = StatusKeys[StatusKeys.Find('ObjectID', A.ObjectID)];
	KeyB = StatusKeys[StatusKeys.Find('ObjectID', B.ObjectID)];
	Sign = Screen.m_bFlipSort ? -1 : 1;
	if (KeyA.bShaken != KeyB.bShaken)
	{
		return KeyA.bShaken ? Sign : -Sign;
	}
	if (KeyA.MentalState != KeyB.MentalState)
	{
		return KeyA.MentalState > KeyB.MentalState ? Sign : -Sign;
	}
	if (KeyA.Status < KeyB.Status)
	{
		return Sign;
	}
	if (KeyA.Status > KeyB.Status)
	{
		return -Sign;
	}
	return 0;
}

// False means the screen must run its base full build. On true, NewRows still need the per-row pass the screen's base UpdateList gives.
function bool Reconcile()
{
	local array<StateObjectReference> CurrentData;
	local array<int> Changed;
	local UIPersonnel_ListItem Row;
	local int i, j, SelIdx;
	local bool bFull;
	local class<UIPersonnel_ListItem> RowClass;

	CurrentData = Screen.GetCurrentData();
	if (bRefreshing)
	{
		UpdateCalls++;
	}
	bFull = bForceFull || Screen.m_kList.itemCount == 0 || CurrentData.Length == 0 || (bReturning && !GetChangedUnits(Changed));
	`TRFDbg("Fast lists: Reconcile full=" $ bFull $ " (bForceFull=" $ bForceFull $ " itemCount=" $ Screen.m_kList.itemCount $ " dataLength=" $ CurrentData.Length $ " bReturning=" $ bReturning $ " changedUnits=" $ Changed.Length $ ")");
	bForceFull = false;
	NewRows.Length = 0;
	SeenIndex = `XCOMHISTORY.GetCurrentHistoryIndex();
	if (bFull)
	{
		return false;
	}
	bKept = bKept || (bRefreshing && UpdateCalls == 1);

	SelIdx = Screen.m_kList.SelectedIndex;
	Screen.m_kList.SetSelectedIndex(-1);
	Screen.HQState = class'UIUtilities_Strategy'.static.GetXComHQ();

	for (i = Screen.m_kList.itemCount - 1; i >= 0; i--)
	{
		Row = UIPersonnel_ListItem(Screen.m_kList.GetItem(i));
		if (CurrentData.Find('ObjectID', Row.UnitRef.ObjectID) == INDEX_NONE || Changed.Find(Row.UnitRef.ObjectID) != INDEX_NONE)
		{
			Row.Remove();
		}
	}

	for (i = 0; i < CurrentData.Length; i++)
	{
		if (FindRow(CurrentData[i].ObjectID) != none)
		{
			continue;
		}
		if (Screen.m_eListType == eUIPersonnel_Soldiers || Screen.m_eCurrentTab == eUIPersonnel_Soldiers)
		{
			RowClass = class'UIPersonnel_SoldierListItem';
		}
		else if (Screen.m_eListType == eUIPersonnel_Deceased || Screen.m_eCurrentTab == eUIPersonnel_Deceased)
		{
			RowClass = class'UIPersonnel_DeceasedListItem';
		}
		else
		{
			RowClass = class'UIPersonnel_ListItem';
		}
		Row = Screen.Spawn(RowClass, Screen.m_kList.itemContainer);
		Row.InitListItem(CurrentData[i]);
		if (RowClass == class'UIPersonnel_SoldierListItem')
		{
			Row.SetDisabled(TutorialDisabled(CurrentData[i]));
		}
		NewRows.AddItem(Row);
	}

	// SwapChildren also swaps the navigator's controls.
	for (i = 0; i < CurrentData.Length; i++)
	{
		for (j = i; UIPersonnel_ListItem(Screen.m_kList.GetItem(j)).UnitRef.ObjectID != CurrentData[i].ObjectID; j++) {}
		if (j != i)
		{
			Screen.m_kList.ItemContainer.SwapChildren(i, j);
		}
	}
	Screen.m_kList.RealizeItems();

	if ((SelIdx < 0 || SelIdx >= Screen.m_kList.itemCount) && Screen.m_kList.itemCount > 0 && `ISCONTROLLERACTIVE)
	{
		SelIdx = 0;
	}
	Screen.m_kList.SetSelectedIndex(SelIdx);
	Screen.m_kList.Navigator.SetSelected(Screen.m_kList.GetItem(SelIdx));
	Screen.Navigator.SetSelected(Screen.m_kList);

	// a reconcile outside RefreshData (a WOTCFilteredMenus filter Apply) goes to the top, where a base rebuild's fresh scrollbar starts
	if (!bRefreshing)
	{
		`TRFDbg("Fast lists: scroll reset to top (reconcile outside RefreshData)");
		ScrollTo(0.0);
	}
	return true;
}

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
		{
			return Row;
		}
	}
	return none;
}
