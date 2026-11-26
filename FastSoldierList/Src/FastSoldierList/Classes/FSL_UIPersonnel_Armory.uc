// Armory soldier list that reconciles its rows with the sorted data instead of destroying and respawning them.
// Base behaviour being replaced: UIPersonnel.UpdateList (CHL) = m_kList.ClearItems + PopulateListInstantly, then
// UIPersonnel_Armory.UpdateList disables soldiers on covert actions.
class FSL_UIPersonnel_Armory extends UIPersonnel_Armory;

// The unit state each row was built from or last refreshed from, keyed by unit ObjectID.
var array<int> RowIDs;
var array<XComGameState_Unit> RowStates;

simulated function UpdateList()
{
	local array<StateObjectReference> CurrentData;
	local UIPersonnel_ListItem Row;
	local XComGameState_Unit Unit;
	local bool bDisabled;
	local int i, j, SelIdx, Idx;

	CurrentData = GetCurrentData();
	if (m_kList.itemCount == 0 || CurrentData.Length == 0)
	{
		super.UpdateList();
		TrackRows();
		return;
	}

	SelIdx = m_kList.SelectedIndex;
	m_kList.SetSelectedIndex(-1); // the focused row loses focus, as in ClearItems
	HQState = class'UIUtilities_Strategy'.static.GetXComHQ();

	for (i = m_kList.itemCount - 1; i >= 0; i--)
	{
		Row = UIPersonnel_ListItem(m_kList.GetItem(i));
		if (CurrentData.Find('ObjectID', Row.UnitRef.ObjectID) == INDEX_NONE)
			Row.Remove();
	}

	for (i = 0; i < CurrentData.Length; i++)
	{
		Row = FindRow(CurrentData[i].ObjectID);
		Unit = XComGameState_Unit(`XCOMHISTORY.GetGameStateForObjectID(CurrentData[i].ObjectID));
		if (Row == none)
		{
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
			if (Unit.IsOnCovertAction())
				Row.SetDisabled(true);
		}
		else
		{
			bDisabled = Unit.IsOnCovertAction() || (IsSoldierList() && SoldierDisabled(CurrentData[i]));
			Idx = RowIDs.Find(CurrentData[i].ObjectID);
			if (Idx == INDEX_NONE || RowStates[Idx] != Unit)
			{
				Row.UpdateData();
				`XEVENTMGR.TriggerEvent('FSL_RowRefreshed', Row, self); // for tests
				Row.SetDisabled(bDisabled);
			}
			else if (Row.IsDisabled != bDisabled)
				Row.SetDisabled(bDisabled);
		}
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

	TrackRows();
}

simulated function bool IsSoldierList()
{
	return m_eListType == eUIPersonnel_Soldiers || m_eCurrentTab == eUIPersonnel_Soldiers;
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

simulated function TrackRows()
{
	local int i, ID;

	RowIDs.Length = 0;
	RowStates.Length = 0;
	for (i = 0; i < m_kList.itemCount; i++)
	{
		ID = UIPersonnel_ListItem(m_kList.GetItem(i)).UnitRef.ObjectID;
		RowIDs.AddItem(ID);
		RowStates.AddItem(XComGameState_Unit(`XCOMHISTORY.GetGameStateForObjectID(ID)));
	}
}
