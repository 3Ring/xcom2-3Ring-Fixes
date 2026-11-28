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
// Stat sources gathered once per SetUnitStats (see GatherStatSources)
var bool bGathered;
var array<SoldierClassAbilityType> StatSoldierAbilities;
var array<X2AbilityTemplate> StatAbilityTemplates;
var array<XComGameState_Item> StatItems;
var array<X2EquipmentTemplate> StatItemTemplates;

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

// bOptimize: DSL's SetUnitStats makes 14 GetUnitStatsValue calls, and each perk/gear add makes CHL's
// GetUIStatFromAbilities / GetUIStatFromInventory rebuild the earned abilities, the HQ unlock templates and the
// inventory with their template lookups. The sources are gathered once per SetUnitStats and each stat sums
// GetUIStatMarkup over them; the code of GetUIStatFromAbilities / GetUIStatFromInventory (CHL) is copied here, and the
// CHL AddArmoryUIStatMarkups hook (Issue #1605) is still called once per stat.

simulated function SetUnitStats(XComGameState_Unit Unit)
{
	if (bOptimize)
	{
		GatherStatSources(Unit);
	}
	super.SetUnitStats(Unit);
	bGathered = false;
}

simulated function GatherStatSources(XComGameState_Unit Unit)
{
	local X2AbilityTemplateManager AbilityTemplateManager;
	local X2AbilityTemplate AbilityTemplate;
	local X2SoldierAbilityUnlockTemplate AbilityUnlockTemplate;
	local array<X2SoldierUnlockTemplate> UnlockTemplates;
	local array<XComGameState_Item> CurrentInventory;
	local XComGameState_HeadquartersXCom HQ;
	local X2EquipmentTemplate EquipmentTemplate;
	local int i;

	StatAbilityTemplates.Length = 0;
	StatItems.Length = 0;
	StatItemTemplates.Length = 0;

	AbilityTemplateManager = class'X2AbilityTemplateManager'.static.GetAbilityTemplateManager();
	StatSoldierAbilities = Unit.GetEarnedSoldierAbilities();
	for (i = 0; i < StatSoldierAbilities.Length; ++i)
	{
		AbilityTemplate = AbilityTemplateManager.FindAbilityTemplate(StatSoldierAbilities[i].AbilityName);
		if (AbilityTemplate != none)
		{
			StatAbilityTemplates.AddItem(AbilityTemplate);
		}
	}
	HQ = XComGameState_HeadquartersXCom(`XCOMHISTORY.GetSingleGameStateObjectForClass(class'XComGameState_HeadquartersXCom', true));
	if (HQ != none)
	{
		UnlockTemplates = HQ.GetActivatedSoldierUnlockTemplates();
		for (i = 0; i < UnlockTemplates.Length; ++i)
		{
			AbilityUnlockTemplate = X2SoldierAbilityUnlockTemplate(UnlockTemplates[i]);
			if (AbilityUnlockTemplate != none && AbilityUnlockTemplate.UnlockAppliesToUnit(Unit))
			{
				AbilityTemplate = AbilityTemplateManager.FindAbilityTemplate(AbilityUnlockTemplate.AbilityName);
				if (AbilityTemplate != none)
				{
					StatAbilityTemplates.AddItem(AbilityTemplate);
				}
			}
		}
	}

	CurrentInventory = Unit.GetAllInventoryItems();
	for (i = 0; i < CurrentInventory.Length; ++i)
	{
		EquipmentTemplate = X2EquipmentTemplate(CurrentInventory[i].GetMyTemplate());
		if (EquipmentTemplate != none && class'UISoldierHeader'.default.EquipmentExcludedFromStatBoosts.Find(EquipmentTemplate.DataName) == INDEX_NONE)
		{
			StatItems.AddItem(CurrentInventory[i]);
			StatItemTemplates.AddItem(EquipmentTemplate);
		}
	}
	bGathered = true;
}

simulated function int GetUnitStatsValue(XComGameState_Unit Unit, ECharStatType Stat, bool bAddPerk, bool bAddGear, optional bool bIsMax)
{
	local int StatValue, i, Bonus;
	local array<X2DownloadableContentInfo> DLCInfos;

	if (!bGathered)
	{
		return super.GetUnitStatsValue(Unit, Stat, bAddPerk, bAddGear, bIsMax);
	}

	if (Stat == eStat_ArmorMitigation )	{ StatValue = int(Unit.GetArmorMitigationForUnitFlag()); }
	else	 { StatValue = bIsMax ? int(Unit.GetMaxStat(Stat)) : int(Unit.GetCurrentStat(Stat)); }

	if (bAddPerk)
	{
		for (i = 0; i < StatAbilityTemplates.Length; ++i)
		{
			StatValue += StatAbilityTemplates[i].GetUIStatMarkup(Stat);
		}
		DLCInfos = `DLCHOOKMGR.GetDLCInfos('AddArmoryUIStatMarkups');
		for (i = 0; i < DLCInfos.Length; ++i)
		{
			if (DLCInfos[i].AddArmoryUIStatMarkups(Stat, Bonus, StatSoldierAbilities, Unit))
			{
				StatValue += Bonus;
			}
		}
	}
	if (bAddGear)
	{
		for (i = 0; i < StatItems.Length; ++i)
		{
			StatValue += StatItemTemplates[i].GetUIStatMarkup(Stat, StatItems[i]);
		}
	}
	return StatValue;
}
