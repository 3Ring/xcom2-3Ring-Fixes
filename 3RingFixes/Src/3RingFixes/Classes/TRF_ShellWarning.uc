// Timing and dialog match the Highlander's dependency popups. ScreenClass stays none (filtered in OnInit) so launchers don't count
// it as a UIShell override.
class TRF_ShellWarning extends UIScreenListener;

var bool bAddOnMissing;
var localized string strAddOnTitle, strAddOnText;

static function TRF_ShellWarning Cdo()
{
	return TRF_ShellWarning(class'XComEngine'.static.GetClassDefaultObject(class'TRF_ShellWarning'));
}

event OnInit(UIScreen Screen)
{
	if (Cdo().bAddOnMissing && UIShell(Screen) != none && UIShell(Screen).DebugMenuContainer == none)
	{
		Cdo().bAddOnMissing = false;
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
