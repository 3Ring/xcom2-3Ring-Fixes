class DSLFR_SoldierListItem extends UIPersonnel_SoldierListItemDetailed config(DSLFastRows);
`include(DSLFastRows\Classes\DSLFastRowsDbg.uci)

// bOptimize (XComDSLFastRows.ini, the kill switch): DSL's InitListItem runs UpdateData (via the base class) before
// AddAdditionalItems has built the slots, so UpdateData's tail (UpdateAdditionalItems + 2x RefreshTooltipText) acts on
// None slots. Its writes are dropped and re-issued by the UpdateAdditionalItems and RefreshTooltipText calls later in
// InitListItem, and SetDisabled redoes most tooltip calls. The init-time UpdateAdditionalItems and the second
// RefreshTooltipText are skipped. The first RefreshTooltipText still runs: skipping both, or running one at the end of
// InitListItem instead, leaves other tooltip entries after init than DSL does (bond icon entry).
var config bool bOptimize;
var bool bSkipTail, bTipRan;

`if(`isdefined(debug))
var bool bLogged; // class default, shared by all rows: one "active" line per session

function DSLFR_SoldierListItem Cdo()
{
	return DSLFR_SoldierListItem(class'XComEngine'.static.GetClassDefaultObject(class'DSLFR_SoldierListItem'));
}
`endif

simulated function InitListItem(StateObjectReference initUnitRef)
{
`if(`isdefined(debug))
	if (!Cdo().bLogged)
	{
		Cdo().bLogged = true;
		`DSLFRDbg("DSLFR row class active");
	}
`endif
	super.InitListItem(initUnitRef);
}

simulated function UpdateData()
{
	if (bOptimize && Icon_Slot2 == none)
	{
		`DSLFRDbg("optimize: init-time UpdateData, slots not built, skipping its tail");
		bSkipTail = true;
		bTipRan = false;
		super.UpdateData();
		bSkipTail = false;
	}
	else
	{
		`DSLFRDbg("optimize: UpdateData runs unchanged, optimize=" $ bOptimize $ " slotsBuilt=" $ (Icon_Slot2 != none));
		super.UpdateData();
	}
}

function UpdateAdditionalItems(UIPersonnel_SoldierListItem ListItem)
{
	if (bSkipTail)
	{
		`DSLFRDbg("optimize: skipped UpdateAdditionalItems");
		return;
	}
	super.UpdateAdditionalItems(ListItem);
}

simulated function RefreshTooltipText()
{
	if (bSkipTail)
	{
		if (bTipRan)
		{
			`DSLFRDbg("optimize: skipped second RefreshTooltipText");
			return;
		}
		bTipRan = true;
	}
	super.RefreshTooltipText();
}
