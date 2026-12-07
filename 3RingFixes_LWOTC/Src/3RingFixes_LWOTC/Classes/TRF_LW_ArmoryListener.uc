// UIScreenListener.ScreenClass matches the exact class, and 3RingFixes overrides UIPersonnel_Armory with
// TRF_UIPersonnel_Armory, so LWOTC's UIScreenListener_PersonnelLists (ScreenClass = UIPersonnel_Armory) never fires
// for it. This forwards to that listener so soldiers on covert actions stay selectable.
class TRF_LW_ArmoryListener extends UIScreenListener;

`include(3RingFixes_LWOTC\Classes\3RingFixes_LWOTCDbg.uci)

var UIScreenListener_PersonnelLists Lwotc;

function Forward(UIScreen Screen)
{
	if (Lwotc == none)
		Lwotc = new class'UIScreenListener_PersonnelLists';
	`TRFLWDbg("Fast lists LWOTC: forwarding to UIScreenListener_PersonnelLists for screen class " $ Screen.Class.Name $ " (listener ScreenClass is TRF_UIPersonnel_Armory)");
	Lwotc.EnableButtonsForSoldiersOnMissions(Screen);
}

event OnInit(UIScreen Screen)
{
	Forward(Screen);
}

event OnReceiveFocus(UIScreen Screen)
{
	Forward(Screen);
}

defaultproperties
{
	ScreenClass = class'TRF_UIPersonnel_Armory';
}
