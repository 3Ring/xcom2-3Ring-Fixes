// Hook helpers shared by the container and HUD overrides here and by 3RingFixes_LWOTC, so every class that fires an event fires the same tuple.
// Tuple convention: Id = event name, Data[0].b = bOverride (a listener sets it to skip vanilla), Data[1].o = context, then per-event slots.
// Where the hooked function returns a value, its last slot holds it (true on entry); it is read only when bOverride is set.
class TRF_Hooks extends Object;

// Extra slots follow slot 1; ExtraKinds has one letter each: b bool, i int
static function XComLWTuple NewTuple(name EventId, Object Context, string ExtraKinds)
{
	local XComLWTuple Tuple;
	local int i;

	Tuple = new class'XComLWTuple';
	Tuple.Id = EventId;
	Tuple.Data.Add(2 + Len(ExtraKinds));
	Tuple.Data[0].Kind = XComLWTVBool;
	Tuple.Data[1].Kind = XComLWTVObject;
	Tuple.Data[1].o = Context;
	for (i = 0; i < Len(ExtraKinds); i++)
		Tuple.Data[2 + i].Kind = Mid(ExtraKinds, i, 1) == "b" ? XComLWTVBool : XComLWTVInt;
	return Tuple;
}

// OverrideConfirmAbility, fired before UITacticalHUD_AbilityContainer.ConfirmAbility: [2] int ability ObjectID passed in (0 = none, vanilla then
// uses the selected ability), [3] int AvailableTargetCurrIndex passed in, [4] bool the return value ConfirmAbility gives when a listener sets bOverride (true on entry).
// The caller returns Data[4].b when Data[0].b is set. A tuple is made per call (the route is a click or key, not per frame).
static function XComLWTuple FireConfirmAbility(UITacticalHUD_AbilityContainer Container, AvailableAction Info)
{
	local XComLWTuple Tuple;

	Tuple = NewTuple('OverrideConfirmAbility', Container, "iib");
	Tuple.Data[2].i = Info.AbilityObjectRef.ObjectID;
	Tuple.Data[3].i = Info.AvailableTargetCurrIndex;
	Tuple.Data[4].b = true;
	`XEVENTMGR.TriggerEvent('OverrideConfirmAbility', Tuple, Container);
	return Tuple;
}

// OverrideEndTurn from the HUD End Turn button: true when a listener took the click. Same conditions as vanilla's OnAccept before PerformEndTurn
// (the button is enabled, the shot HUD is not up, where the same slot is Cancel Shot). Context = the mouse-controls panel.
static function bool FireEndTurnClick(UITacticalHUD_MouseControls Panel)
{
	local XComLWTuple Tuple;

	if (Panel.m_iCurrentSelection != Panel.m_optEndTurn || UITacticalHUD(Panel.screen).m_isMenuRaised
		|| Panel.ButtonItems[Panel.m_iCurrentSelection].UIState != eUIState_Normal)
		return false;
	Tuple = NewTuple('OverrideEndTurn', Panel, "");
	`XEVENTMGR.TriggerEvent('OverrideEndTurn', Tuple, Panel);
	return Tuple.Data[0].b;
}
