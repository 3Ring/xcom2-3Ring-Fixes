class DSLFR_SoldierListItem extends UIPersonnel_SoldierListItemDetailed config(DSLFastRows);
`include(DSLFastRows\Classes\DSLFastRowsDbg.uci)

// Profiling (bProfile=true in XComDSLFastRows.ini): inclusive ms (system clock, 1 ms resolution) and call counts per
// overridden function, accumulated on the class default object across rows. One summary per list build is logged when
// the last row's SetDisabled returns: a build starts at the first InitListItem and has N rows, N = the personnel
// screen's GetCurrentData().Length. Calls outside a build (in-place UpdateData) are not counted.
// Times are inclusive, so nested functions double-count in any sum across functions.
var config bool bProfile;
var bool bLogged; // one log line per session, not per row (class default is shared via the CDO)

// CDO-only state
var array<int> PMs, PCalls;
var bool PBuilding;
var int PInitCalls, POuterDis, PInitDepth, PDisDepth, PBuild;

const NFN = 16;

function string FnName(int i)
{
	switch (i)
	{
		case 0: return "InitListItem";
		case 1: return "UpdateData";
		case 2: return "AddAdditionalItems";
		case 3: return "UpdateAdditionalItems";
		case 4: return "SetUnitStats";
		case 5: return "SetPCSDetails";
		case 6: return "AddRankColumnIcons";
		case 7: return "AddNameColumnIcons";
		case 8: return "AddSpecColumnIcons";
		case 9: return "ShowDetailed";
		case 10: return "UpdateDisabled";
		case 11: return "UpdateItemsForFocus";
		case 12: return "RefreshTooltipText";
		case 13: return "SetDisabled";
		case 14: return "AddIconSlot";
		case 15: return "UpdateBondIconAndBar";
	}
	return "";
}

function DSLFR_SoldierListItem Cdo()
{
	return DSLFR_SoldierListItem(class'XComEngine'.static.GetClassDefaultObject(class'DSLFR_SoldierListItem'));
}

function int PStart()
{
	local int Year, Month, DayOfWeek, Day, Hour, Min, Sec, MSec;

	if (!bProfile)
		return 0;
	GetSystemTime(Year, Month, DayOfWeek, Day, Hour, Min, Sec, MSec);
	return (Min * 60 + Sec) * 1000 + MSec;
}

function PEnd(int Fn, int Start)
{
	local DSLFR_SoldierListItem C;
	local int Ms;

	if (!bProfile)
		return;
	C = Cdo();
	if (!C.PBuilding)
		return;
	Ms = PStart() - Start;
	if (Ms < 0)
		Ms += 3600000;
	C.PMs[Fn] += Ms;
	C.PCalls[Fn]++;
}

function int ExpectedRows()
{
	local UIPersonnel PersScreen;

	PersScreen = UIPersonnel(Movie.Pres.ScreenStack.GetCurrentScreen());
	return PersScreen != none ? PersScreen.GetCurrentData().Length : 0;
}

function PEmit(int Rows)
{
	local DSLFR_SoldierListItem C;
	local int i;

	C = Cdo();
	for (i = 0; i < NFN; i++)
		`log("PROF build=" $ C.PBuild @ "rows=" $ Rows @ "fn=" $ FnName(i) @ "calls=" $ C.PCalls[i] @ "ms=" $ C.PMs[i] @ "ms_per_row=" $ (float(C.PMs[i]) / Rows),, 'DSLFastRows');
	C.PBuilding = false;
	C.PBuild++;
}

function PReset()
{
	local DSLFR_SoldierListItem C;
	local int i;

	C = Cdo();
	C.PMs.Length = NFN;
	C.PCalls.Length = NFN;
	for (i = 0; i < NFN; i++)
	{
		C.PMs[i] = 0;
		C.PCalls[i] = 0;
	}
	C.PInitCalls = 0;
	C.POuterDis = 0;
	C.PInitDepth = 0;
	C.PDisDepth = 0;
	C.PBuilding = true;
}

simulated function InitListItem(StateObjectReference initUnitRef)
{
	local DSLFR_SoldierListItem C;
	local int T;

	C = Cdo();
	if (!C.bLogged)
	{
		C.bLogged = true;
		`DSLFRDbg("DSLFR row class active");
	}
	if (bProfile)
	{
		if (!C.PBuilding)
			PReset();
		C.PInitCalls++;
		C.PInitDepth++;
	}
	T = PStart();
	super.InitListItem(initUnitRef);
	PEnd(0, T);
	if (bProfile)
		C.PInitDepth--;
}

simulated function UIButton SetDisabled(bool disabled, optional string TooltipText)
{
	local DSLFR_SoldierListItem C;
	local UIButton Result;
	local int T, N;

	if (!bProfile)
		return super.SetDisabled(disabled, TooltipText);
	C = Cdo();
	C.PDisDepth++;
	T = PStart();
	Result = super.SetDisabled(disabled, TooltipText);
	PEnd(13, T);
	C.PDisDepth--;
	if (C.PBuilding && C.PInitDepth == 0 && C.PDisDepth == 0)
	{
		C.POuterDis++;
		N = ExpectedRows();
		if (N > 0 && C.PInitCalls == N && C.POuterDis >= N)
			PEmit(N);
	}
	return Result;
}

simulated function UpdateData()
{
	local int T;

	T = PStart();
	super.UpdateData();
	PEnd(1, T);
}

simulated function AddAdditionalItems(XComGameState_Unit Unit, UIPersonnel_SoldierListItemDetailed ListItem)
{
	local int T;

	T = PStart();
	super.AddAdditionalItems(Unit, ListItem);
	PEnd(2, T);
}

function UpdateAdditionalItems(UIPersonnel_SoldierListItem ListItem)
{
	local int T;

	T = PStart();
	super.UpdateAdditionalItems(ListItem);
	PEnd(3, T);
}

simulated function SetUnitStats(XComGameState_Unit Unit)
{
	local int T;

	T = PStart();
	super.SetUnitStats(Unit);
	PEnd(4, T);
}

simulated function SetPCSDetails(XComGameState_Unit Unit)
{
	local int T;

	T = PStart();
	super.SetPCSDetails(Unit);
	PEnd(5, T);
}

function AddRankColumnIcons(XComGameState_Unit Unit, UIPersonnel_SoldierListItem ListItem)
{
	local int T;

	T = PStart();
	super.AddRankColumnIcons(Unit, ListItem);
	PEnd(6, T);
}

function AddNameColumnIcons(XComGameState_Unit Unit, UIPersonnel_SoldierListItem ListItem)
{
	local int T;

	T = PStart();
	super.AddNameColumnIcons(Unit, ListItem);
	PEnd(7, T);
}

function AddSpecColumnIcons(XComGameState_Unit Unit, UIPersonnel_SoldierListItem ListItem)
{
	local int T;

	T = PStart();
	super.AddSpecColumnIcons(Unit, ListItem);
	PEnd(8, T);
}

function ShowDetailed(bool IsDetailed)
{
	local int T;

	T = PStart();
	super.ShowDetailed(IsDetailed);
	PEnd(9, T);
}

simulated function UpdateDisabled()
{
	local int T;

	T = PStart();
	super.UpdateDisabled();
	PEnd(10, T);
}

simulated function UpdateItemsForFocus(bool Focussed)
{
	local int T;

	T = PStart();
	super.UpdateItemsForFocus(Focussed);
	PEnd(11, T);
}

simulated function RefreshTooltipText()
{
	local int T;

	T = PStart();
	super.RefreshTooltipText();
	PEnd(12, T);
}

function AddIconSlot(out UIIcon Icon_Slot, string Slot_Number, string BGColour, string ImagePath)
{
	local int T;

	T = PStart();
	super.AddIconSlot(Icon_Slot, Slot_Number, BGColour, ImagePath);
	PEnd(14, T);
}

function UpdateBondIconAndBar(XComGameState_Unit Unit, out int BondLevel)
{
	local int T;

	T = PStart();
	super.UpdateBondIconAndBar(Unit, BondLevel);
	PEnd(15, T);
}
