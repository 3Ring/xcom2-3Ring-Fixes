// UIScreenListener.ScreenClass matches the exact class, and FastSoldierList overrides UIPersonnel_Armory with
// FSL_UIPersonnel_Armory, so LWOTC's UIScreenListener_PersonnelLists (ScreenClass = UIPersonnel_Armory) never fires
// for it. This forwards to that listener so soldiers on covert actions stay selectable.
class FSL_ArmoryListener extends UIScreenListener;

`include(FastSoldierList_LWOTC\Classes\FastSoldierList_LWOTCDbg.uci)

var UIScreenListener_PersonnelLists Lwotc;

function Forward(UIScreen Screen)
{
	if (Lwotc == none)
		Lwotc = new class'UIScreenListener_PersonnelLists';
	`FSLLWDbg("FSLLWDbg: forwarding to UIScreenListener_PersonnelLists for screen class " $ Screen.Class.Name $ " (listener ScreenClass is FSL_UIPersonnel_Armory)");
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
	ScreenClass = class'FSL_UIPersonnel_Armory';
}
