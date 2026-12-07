class TRF_DSL_SoldierListItem extends UIPersonnel_SoldierListItemDetailed;
`include(3RingFixes_DSL\Classes\3RingFixes_DSLDbg.uci)

// bFastDSLRows: DSL's InitListItem runs UpdateData before its slots exist, so UpdateData's tail (UpdateAdditionalItems and two
// RefreshTooltipText calls) works on None slots and InitListItem redoes it later. The init-time UpdateAdditionalItems and second
// RefreshTooltipText are skipped; the first RefreshTooltipText still runs, since without it the bond icon's tooltip entry differs from DSL's.
var bool bSkipTail, bTipRan;
// Stat sources gathered once per SetUnitStats (see GatherStatSources)
var bool bGathered;
var array<SoldierClassAbilityType> StatSoldierAbilities;
var array<X2AbilityTemplate> StatAbilityTemplates;
var array<XComGameState_Item> StatItems;
var array<X2EquipmentTemplate> StatItemTemplates;

`if(`isdefined(debug))
var bool bLogged; // class default, shared by all rows: one "active" line per session

function TRF_DSL_SoldierListItem Cdo()
{
	return TRF_DSL_SoldierListItem(class'XComEngine'.static.GetClassDefaultObject(class'TRF_DSL_SoldierListItem'));
}
`endif

simulated function InitListItem(StateObjectReference initUnitRef)
{
`if(`isdefined(debug))
	if (!Cdo().bLogged)
	{
		Cdo().bLogged = true;
		`TRFDSLDbg("Fast DSL rows: row class active");
	}
`endif
	super.InitListItem(initUnitRef);
}

simulated function UpdateData()
{
	if (class'TRF_Settings'.default.bFastDSLRows && Icon_Slot2 == none)
	{
		`TRFDSLDbg("optimize: init-time UpdateData, slots not built, skipping its tail");
		bSkipTail = true;
		bTipRan = false;
	}
	super.UpdateData();
	bSkipTail = false;
}

function UpdateAdditionalItems(UIPersonnel_SoldierListItem ListItem)
{
	if (bSkipTail)
	{
		`TRFDSLDbg("optimize: skipped UpdateAdditionalItems");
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
			`TRFDSLDbg("optimize: skipped second RefreshTooltipText");
			return;
		}
		bTipRan = true;
	}
	super.RefreshTooltipText();
}

// bFastDSLRows: DSL's SetUnitStats makes 12 GetUnitStatsValue calls, each rebuilding the unit's abilities, HQ unlocks and inventory
// (CHL's GetUIStatFromAbilities / GetUIStatFromInventory). Those sources are gathered once per SetUnitStats and each stat sums over
// them (that CHL code, copied); CHL's AddArmoryUIStatMarkups hook still runs once per stat.

simulated function SetUnitStats(XComGameState_Unit Unit)
{
	if (class'TRF_Settings'.default.bFastDSLRows)
		GatherStatSources(Unit);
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
			StatAbilityTemplates.AddItem(AbilityTemplate);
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
					StatAbilityTemplates.AddItem(AbilityTemplate);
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
		return super.GetUnitStatsValue(Unit, Stat, bAddPerk, bAddGear, bIsMax);

	if (Stat == eStat_ArmorMitigation)
		StatValue = int(Unit.GetArmorMitigationForUnitFlag());
	else
		StatValue = bIsMax ? int(Unit.GetMaxStat(Stat)) : int(Unit.GetCurrentStat(Stat));

	if (bAddPerk)
	{
		for (i = 0; i < StatAbilityTemplates.Length; ++i)
			StatValue += StatAbilityTemplates[i].GetUIStatMarkup(Stat);
		DLCInfos = `DLCHOOKMGR.GetDLCInfos('AddArmoryUIStatMarkups');
		for (i = 0; i < DLCInfos.Length; ++i)
		{
			if (DLCInfos[i].AddArmoryUIStatMarkups(Stat, Bonus, StatSoldierAbilities, Unit))
				StatValue += Bonus;
		}
	}
	if (bAddGear)
	{
		for (i = 0; i < StatItems.Length; ++i)
			StatValue += StatItemTemplates[i].GetUIStatMarkup(Stat, StatItems[i]);
	}
	return StatValue;
}
