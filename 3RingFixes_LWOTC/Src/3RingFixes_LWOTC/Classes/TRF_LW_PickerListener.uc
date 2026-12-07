// UIScreenListener.ScreenClass matches the exact class, and 3RingFixes overrides UIPersonnel_SquadSelect with
// TRF_UIPersonnel_SquadSelect, so the Workshop LWOTC's UIScreenListener_PersonnelSquadSelect (ScreenClass =
// UIPersonnel_SquadSelect) never fires for it. This forwards to that listener, which fires OnSoldierListItemUpdateDisabled for
// every row so LWOTC can grey out a second officer and soldiers in other squads. Later LWOTC builds (local lwotc-local, 9eee22f6)
// replaced that listener with a UIPersonnel_OnSortFinished listener that already accepts subclasses, so the class is loaded
// by name and the forward does nothing where it does not exist.
class TRF_LW_PickerListener extends UIScreenListener;

`include(3RingFixes_LWOTC\Classes\3RingFixes_LWOTCDbg.uci)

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
		`TRFLWDbg("Fast lists LWOTC: LWOTC's UIScreenListener_PersonnelSquadSelect " $ (Lwotc != none ? "found, forwarding to it" : "not in this LWOTC, nothing to forward"));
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
	ScreenClass = class'TRF_UIPersonnel_SquadSelect';
}
