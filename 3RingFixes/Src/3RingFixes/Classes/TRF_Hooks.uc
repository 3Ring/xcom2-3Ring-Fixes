// Shared with 3RingFixes_LWOTC so every class that fires an event fires the same tuple.
// Tuple convention: Id = event name, Data[0].b = bOverride (a listener sets it to skip vanilla), Data[1].o = context, then per-event slots.
// Where the hooked function returns a value, its last slot holds it (true on entry); it is read only when bOverride is set.
class TRF_Hooks extends Object;

// ExtraKinds has one letter per slot after slot 1: b bool, i int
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
	{
		Tuple.Data[2 + i].Kind = Mid(ExtraKinds, i, 1) == "b" ? XComLWTVBool : XComLWTVInt;
	}
	return Tuple;
}

// A fresh tuple per call is affordable: this route fires on a click or key, not per frame.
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

// Fires only where vanilla's OnAccept would PerformEndTurn: with the shot HUD up the same slot is Cancel Shot.
static function bool FireEndTurnClick(UITacticalHUD_MouseControls Panel)
{
	local XComLWTuple Tuple;

	if (Panel.m_iCurrentSelection != Panel.m_optEndTurn || UITacticalHUD(Panel.screen).m_isMenuRaised
		|| Panel.ButtonItems[Panel.m_iCurrentSelection].UIState != eUIState_Normal)
	{
		return false;
	}
	Tuple = NewTuple('OverrideEndTurn', Panel, "");
	`XEVENTMGR.TriggerEvent('OverrideEndTurn', Tuple, Panel);
	return Tuple.Data[0].b;
}
