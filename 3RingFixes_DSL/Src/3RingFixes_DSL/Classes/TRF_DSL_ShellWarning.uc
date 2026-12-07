// Timing and dialog match the Highlander's dependency popups. ScreenClass stays none (filtered in OnInit) so launchers don't count
// it as a UIShell override.
class TRF_DSL_ShellWarning extends UIScreenListener;

var bool bLoadOrderWrong;
var localized string strLoadOrderTitle, strLoadOrderText;

static function TRF_DSL_ShellWarning Cdo()
{
	return TRF_DSL_ShellWarning(class'XComEngine'.static.GetClassDefaultObject(class'TRF_DSL_ShellWarning'));
}

event OnInit(UIScreen Screen)
{
	if (Cdo().bLoadOrderWrong && UIShell(Screen) != none && UIShell(Screen).DebugMenuContainer == none)
	{
		Cdo().bLoadOrderWrong = false;
		Screen.SetTimer(2.8f, false, nameof(ShowLoadOrderPopup), self);
	}
}

simulated function ShowLoadOrderPopup()
{
	local TDialogueBoxData kDialogData;

	kDialogData.eType = eDialog_Warning;
	kDialogData.strTitle = strLoadOrderTitle;
	kDialogData.strText = strLoadOrderText;
	kDialogData.strAccept = class'UIUtilities_Text'.default.m_strGenericAccept;
	`PRESBASE.UIRaiseDialog(kDialogData);
}

defaultproperties
{
	ScreenClass = none
}
