// Main-menu popup when DSLFR_DLCInfo found DSL loading after this mod. Same timing and dialog as the Highlander's
// dependency popups. ScreenClass stays none (filtered in OnInit) so launchers don't count it as a UIShell override.
class DSLFR_ShellWarning extends UIScreenListener;

var bool bLoadOrderWrong; // set on the class default object by DSLFR_DLCInfo
var localized string strLoadOrderTitle, strLoadOrderText;

static function DSLFR_ShellWarning Cdo()
{
	return DSLFR_ShellWarning(class'XComEngine'.static.GetClassDefaultObject(class'DSLFR_ShellWarning'));
}

event OnInit(UIScreen Screen)
{
	if (Cdo().bLoadOrderWrong && UIShell(Screen) != none && UIShell(Screen).DebugMenuContainer == none)
	{
		Cdo().bLoadOrderWrong = false; // once per session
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
