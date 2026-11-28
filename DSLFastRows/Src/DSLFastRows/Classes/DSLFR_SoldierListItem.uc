class DSLFR_SoldierListItem extends UIPersonnel_SoldierListItemDetailed config(DSLFastRows);
`include(DSLFastRows\Classes\DSLFastRowsDbg.uci)

// Profiling (bProfile=true in XComDSLFastRows.ini): inclusive ms (system clock, 1 ms resolution) and call counts per
// overridden function, accumulated on the class default object across rows. One summary per list build is logged when
// the last row's SetDisabled returns: a build starts at the first InitListItem and has N rows, N = the personnel
// screen's GetCurrentData().Length. Calls outside a build (in-place UpdateData) are not counted.
// Times are inclusive, so nested functions double-count in any sum across functions.
var config bool bProfile;

// bOptimize: DSL's InitListItem runs UpdateData (via the base class) before AddAdditionalItems has built the slots, so
// that UpdateData's tail (UpdateAdditionalItems + 2x RefreshTooltipText) runs on None slots and is redone by DSL's own
// UpdateAdditionalItems at the end of InitListItem. The init-time tail is skipped; every Flash write keeps its order.
// bFingerprint: one `FP row` line per row (UnrealScript and Flash-side state) after InitListItem, `FP rowdis` after SetDisabled.
var config bool bOptimize, bFingerprint;
var bool bSkipTail;
var string FlashOrder; // fingerprint: U = AS_UpdateDataSoldier (writes name/nickname/rank/class to Flash), A = AddAdditionalItems (overrides them)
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
	if (bFingerprint)
	{
		FPLog("FP row");
		SetTimer(3.0, false, 'FPFlash');
	}
}

simulated function AS_UpdateDataSoldier(string UnitName, string UnitNickname, string UnitRank, string UnitRankPath, string UnitClass, string UnitClassPath, string UnitStatus, string UnitStatusValue, string UnitLocation, string UnitCountryFlagPath, bool bIsDisabled, bool bPromote, bool bPsiPromote, string UnitMentalState, int BondLevel)
{
	FlashOrder $= "U";
	super.AS_UpdateDataSoldier(UnitName, UnitNickname, UnitRank, UnitRankPath, UnitClass, UnitClassPath, UnitStatus, UnitStatusValue, UnitLocation, UnitCountryFlagPath, bIsDisabled, bPromote, bPsiPromote, UnitMentalState, BondLevel);
}

simulated function UIButton SetDisabled(bool disabled, optional string TooltipText)
{
	local DSLFR_SoldierListItem C;
	local UIButton Result;
	local int T, N;

	if (!bProfile)
	{
		Result = super.SetDisabled(disabled, TooltipText);
		if (bFingerprint)
			FPLog("FP rowdis");
		return Result;
	}
	C = Cdo();
	C.PDisDepth++;
	T = PStart();
	Result = super.SetDisabled(disabled, TooltipText);
	PEnd(13, T);
	C.PDisDepth--;
	if (bFingerprint)
		FPLog("FP rowdis");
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
	local bool bInit;

	T = PStart();
	if (bOptimize && Icon_Slot2 == none)
	{
		`DSLFRDbg("optimize: init-time UpdateData, slots not built, skipping its tail");
		bSkipTail = true;
		super.UpdateData();
		bSkipTail = false;
	}
	else
	{
		`DSLFRDbg("optimize: UpdateData runs unchanged, optimize=" $ bOptimize $ " slotsBuilt=" $ (Icon_Slot2 != none));
		bInit = Icon_Slot2 == none;
		super.UpdateData();
		if (bFingerprint && !bInit)
			FPLog("FP upd");
	}
	PEnd(1, T);
}

simulated function AddAdditionalItems(XComGameState_Unit Unit, UIPersonnel_SoldierListItemDetailed ListItem)
{
	local int T;

	FlashOrder $= "A";
	T = PStart();
	super.AddAdditionalItems(Unit, ListItem);
	PEnd(2, T);
}

function UpdateAdditionalItems(UIPersonnel_SoldierListItem ListItem)
{
	local int T;

	if (bSkipTail)
	{
		`DSLFRDbg("optimize: skipped UpdateAdditionalItems");
		return;
	}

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

	if (bSkipTail)
	{
		`DSLFRDbg("optimize: skipped RefreshTooltipText");
		return;
	}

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

// Fingerprint helpers: values only, fixed order, no pointers or timestamps.
function string FPS(string V)
{
	return "[" $ Repl(V, "\n", "|") $ "]";
}

function string FPPanel(UIPanel P)
{
	if (P == none)
		return "none";
	return (P.bIsVisible ? "1" : "0") $ "," $ P.Alpha $ "," $ P.X $ "," $ P.Y;
}

function string FPText(UIText T)
{
	return T == none ? "none" : FPPanel(T) $ "," $ FPS(T.Text) $ "," $ FPS(T.HtmlText);
}

function string FPImage(UIImage I)
{
	return I == none ? "none" : FPPanel(I) $ "," $ FPS(I.ImagePath) $ "," $ I.ImageScale;
}

function string FPIcon(UIIcon I)
{
	return I == none ? "none" : FPPanel(I) $ "," $ FPS(I.ImagePath) $ "," $ FPS(I.BGColor) $ "," $ FPS(I.ForegroundColor) $ "," $ I.BGVisible $ "," $ I.IsDisabled;
}

function string FPIcons(array<UIIcon> Icons)
{
	local UIIcon I;
	local string R;

	foreach Icons(I)
		R $= FPIcon(I) $ ";";
	return Icons.Length $ ":" $ R;
}

function string FPTooltip()
{
	local int i;
	local UITextTooltip TT;

	TT = Movie.Pres.m_kTooltipMgr.TextTooltip;
	for (i = 0; i < TT.TextTooltipData.Length; i++)
		if (TT.TextTooltipData[i].ID == CachedTooltipID)
			return FPS(TT.TextTooltipData[i].sBody) $ "," $ FPS(TT.TextTooltipData[i].targetPath == string(MCPath) ? "self" : "other");
	return "none";
}

function string FPFlashS(string Field)
{
	return FPS(Movie.GetVariableString(string(MCPath) $ "." $ Field));
}

function string FPFlashN(string Field)
{
	return string(Movie.GetVariableNumber(string(MCPath) $ "." $ Field));
}

function string FPFlashB(string Field)
{
	return Movie.GetVariableBool(string(MCPath) $ "." $ Field) ? "1" : "0";
}

function FPLog(string Prefix)
{
	local string L;

	L = Prefix @ "unit=" $ UnitRef.ObjectID;
	L @= "disabled=" $ IsDisabled @ "detailed=" $ bShouldShowDetailed @ "focus=" $ bIsFocussed @ "hideBonds=" $ bShouldHideBonds @ "showBar=" $ bShouldShowBondProgressBar @ "attention=" $ bNeedsAttention @ "rpgo=" $ bRPGODetected;
	L @= "name=" $ FPS(strUnitName) @ "class=" $ FPS(strClassName) @ "disTip=" $ FPS(DisabledToolTipText);
	L @= "stats=" $ FPS(statsRPGO $ "|" $ statsAP $ "|" $ statsHealth $ "|" $ statsMobility $ "|" $ statsDodge $ "|" $ statsDefense $ "|" $ statsHack $ "|" $ statsPsi $ "|" $ statsAim $ "|" $ statsWill $ "|" $ statsArmor $ "|" $ statsShields $ "|" $ statsMissions $ "|" $ statsXP $ "|" $ statsKills);
	L @= "pcs=" $ FPS(PCSStats $ "|" $ PCSImage $ "|" $ PCSName $ "|" $ int(PCSState)) @ "hp=" $ int(HPState) @ "apt=" $ intAptitude @ "loadout=" $ FPS(LoadoutImageP $ "|" $ LoadoutImageS);
	L @= "slot1=" $ FPIcon(Icon_Slot1) @ "slotR=" $ FPIcon(Icon_SlotR);
	L @= "flagTopN=" $ FPIcon(Icon_FlagTopNrm) @ "flagTopD=" $ FPIcon(Icon_FlagTopDis) @ "flagBotN=" $ FPIcon(Icon_FlagBotNrm) @ "flagBotD=" $ FPIcon(Icon_FlagBotDis);
	L @= "img2=" $ FPImage(Icon_Slot2) @ "img3=" $ FPImage(Icon_Slot3) @ "img4=" $ FPImage(Icon_Slot4) @ "img5=" $ FPImage(Icon_Slot5) @ "img6=" $ FPImage(Icon_Slot6) @ "img7=" $ FPImage(Icon_Slot7) @ "img8=" $ FPImage(Icon_Slot8) @ "img9=" $ FPImage(Icon_Slot9) @ "imgP=" $ FPImage(Icon_SlotP) @ "imgS=" $ FPImage(Icon_SlotS);
	L @= "txt1=" $ FPText(Text_Slot1) @ "txtR=" $ FPText(Text_SlotR) @ "txt2=" $ FPText(Text_Slot2) @ "txt3=" $ FPText(Text_Slot3) @ "txt4=" $ FPText(Text_Slot4) @ "txt5=" $ FPText(Text_Slot5) @ "txt6=" $ FPText(Text_Slot6) @ "txt7=" $ FPText(Text_Slot7) @ "txt8=" $ FPText(Text_Slot8) @ "txt9=" $ FPText(Text_Slot9);
	L @= "bondIcon=" $ (BondIcon == none ? "none" : FPPanel(BondIcon) $ "," $ BondIcon.BondLevel $ "," $ BondIcon.bIsInited) @ "bar=" $ (BondProgressBar == none ? "none" : FPPanel(BondProgressBar) $ "," $ BondProgressBar.Percent $ "," $ FPS(BondProgressBar.FillColor));
	L @= "traitPanel=" $ FPPanel(BadTraitPanel) @ "traits=" $ FPIcons(BadTraitIcons) @ "awcPanel=" $ FPPanel(BonusAbilityPanel) @ "awc=" $ FPIcons(BonusAbilityIcons);
	L @= "tooltip=" $ FPTooltip() @ "flashOrder=" $ FlashOrder;
	`log(L,, 'DSLFastRows');
}

// The row's Flash clip does not exist until the UI ticks (bIsInited is false inside InitListItem), so the Flash reads run from a timer.
function FPFlash()
{
	local string L;

	if (!bIsInited)
	{
		`log("FP flash unit=" $ UnitRef.ObjectID @ "not-inited",, 'DSLFastRows');
		return;
	}
	L = "FP flash unit=" $ UnitRef.ObjectID;
	L @= "fl.name=" $ FPFlashS("NameFieldContainer.NameField.htmlText") @ "fl.nameY=" $ FPFlashN("NameFieldContainer.NameField._y") @ "fl.nick=" $ FPFlashS("NicknameFieldContainer.NicknameField.htmlText") @ "fl.nickVis=" $ FPFlashB("NicknameFieldContainer.NicknameField._visible");
	L @= "fl.rankY=" $ FPFlashN("RankFieldContainer._y") @ "fl.classY=" $ FPFlashN("ClassFieldContainer._y") @ "fl.flagY=" $ FPFlashN("FlagIconMC.imageTarget._y") @ "fl.rankIconY=" $ FPFlashN("RankMC.iconTarget._y") @ "fl.classIconX=" $ FPFlashN("ClassMC.iconTarget._x") @ "fl.classIconY=" $ FPFlashN("ClassMC.iconTarget._y");
	L @= "fl.facOff=" $ FPFlashN("FactionLogoMC.ImageOffset") @ "fl.facSetUp=" $ FPFlashB("FactionLogoMC.bHasBeenSetUp");
	L @= "fl.rank=" $ FPFlashS("RankFieldContainer.RankField.htmlText") @ "fl.class=" $ FPFlashS("ClassFieldContainer.ClassField.htmlText") @ "fl.status=" $ FPFlashS("StatusFieldContainer.StatusField.htmlText");
	`log(L,, 'DSLFastRows');
}
