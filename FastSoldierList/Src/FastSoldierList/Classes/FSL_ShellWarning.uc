// Main-menu popup when FSL_DLCInfo found LWOTC active without FastSoldierList_LWOTC. Same timing and dialog as the
// Highlander's dependency popups. ScreenClass stays none (filtered in OnInit) so launchers don't count it as a UIShell override.
class FSL_ShellWarning extends UIScreenListener;

var bool bAddOnMissing; // set on the class default object by FSL_DLCInfo
var localized string strAddOnTitle, strAddOnText;

static function FSL_ShellWarning Cdo()
{
	return FSL_ShellWarning(class'XComEngine'.static.GetClassDefaultObject(class'FSL_ShellWarning'));
}

event OnInit(UIScreen Screen)
{
	if (Cdo().bAddOnMissing && UIShell(Screen) != none && UIShell(Screen).DebugMenuContainer == none)
	{
		Cdo().bAddOnMissing = false; // once per session
		Screen.SetTimer(2.8f, false, nameof(ShowAddOnPopup), self);
	}
}

simulated function ShowAddOnPopup()
{
	local TDialogueBoxData kDialogData;

	kDialogData.eType = eDialog_Warning;
	kDialogData.strTitle = strAddOnTitle;
	kDialogData.strText = strAddOnText;
	kDialogData.strAccept = class'UIUtilities_Text'.default.m_strGenericAccept;
	`PRESBASE.UIRaiseDialog(kDialogData);
}

defaultproperties
{
	ScreenClass = none
}
