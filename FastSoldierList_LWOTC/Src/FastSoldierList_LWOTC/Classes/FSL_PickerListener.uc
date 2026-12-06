// UIScreenListener.ScreenClass matches the exact class, and FastSoldierList overrides UIPersonnel_SquadSelect with
// FSL_UIPersonnel_SquadSelect, so the Workshop LWOTC's UIScreenListener_PersonnelSquadSelect (ScreenClass =
// UIPersonnel_SquadSelect) never fires for it. This forwards to that listener, which fires OnSoldierListItemUpdateDisabled for
// every row so LWOTC can grey out a second officer and soldiers in other squads. Later LWOTC builds (local lwotc-local, 9eee22f6)
// replaced that listener with a UIPersonnel_OnSortFinished listener that already accepts subclasses, so the class is loaded
// by name and the forward does nothing where it does not exist.
class FSL_PickerListener extends UIScreenListener;

`include(FastSoldierList_LWOTC\Classes\FastSoldierList_LWOTCDbg.uci)

var UIScreenListener Lwotc;
var bool bLooked;

function UIScreenListener L()
{
	local class<UIScreenListener> ListenerClass;

	if (!bLooked)
	{
		bLooked = true;
		ListenerClass = class<UIScreenListener>(DynamicLoadObject("LW_Overhaul.UIScreenListener_PersonnelSquadSelect", class'Class', true));
		if (ListenerClass != none)
			Lwotc = new ListenerClass;
		`FSLLWDbg("FSLLWDbg: LWOTC's UIScreenListener_PersonnelSquadSelect " $ (Lwotc != none ? "found, forwarding to it" : "not in this LWOTC, nothing to forward"));
	}
	return Lwotc;
}

event OnInit(UIScreen Screen)
{
	if (L() != none)
		Lwotc.OnInit(Screen);
}

event OnReceiveFocus(UIScreen Screen)
{
	if (L() != none)
		Lwotc.OnReceiveFocus(Screen);
}

defaultproperties
{
	ScreenClass = class'FSL_UIPersonnel_SquadSelect';
}
