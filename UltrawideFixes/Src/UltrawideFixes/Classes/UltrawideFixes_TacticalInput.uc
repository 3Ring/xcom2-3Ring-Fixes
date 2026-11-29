class UltrawideFixes_TacticalInput extends XComTacticalInput;

`include(UltrawideFixes\Classes\UltrawideFixesDbg.uci)

// Cached hook tuples, see the hooks at the end of this file
var XComLWTuple TupleConfirm, TupleClick, TupleFreeAim, TuplePathing;

`if(`isdefined(debug))
var config bool DbgOffLogged; // debug-log dedup only
`endif

simulated function bool TestMouseConsumedByFlash()
{
	if (!class'UltrawideFixes_Gate'.default.bFixGate)
	{
`if(`isdefined(debug))
		if (!default.DbgOffLogged)
		{
			default.DbgOffLogged = true;
			`UWFDbg("UWFDbg: TacticalInput bFixGate is off so the click gate falls through to super");
		}
`endif
		return super.TestMouseConsumedByFlash();
	}
	if (m_bConsumedByFlashCached == false)
	{
		m_bConsumedByFlash = class'UltrawideFixes_Gate'.static.Consumed(self);
		m_bConsumedByFlashCached = true;
	}
	return m_bConsumedByFlash;
}

// Hooks for other mods, named and shaped like Highlander override events so they could move into it unchanged.
// Tuple Id = event name, Data[0].b = bOverride (listener sets true to skip vanilla), Data[1].o = context object.
// Tuples are cached (one per hook) and reset per call, so listeners must not keep a reference to them.

simulated function bool FireOverride(out XComLWTuple Tuple, name EventId, Object Context)
{
	if (Tuple == none)
	{
		Tuple = new class'XComLWTuple';
		Tuple.Id = EventId;
		Tuple.Data.Add(2);
		Tuple.Data[0].Kind = XComLWTVBool;
		Tuple.Data[1].Kind = XComLWTVObject;
	}
	Tuple.Data[0].b = false;
	Tuple.Data[1].o = Context;
	`XEVENTMGR.TriggerEvent(EventId, Tuple, self);
	return Tuple.Data[0].b;
}

simulated function bool MouseConfirmOverridden(int ActionMask)
{
	local X2TargetingMethod TargetingMethod;

	if ((ActionMask & class'UIUtilities_Input'.const.FXS_ACTION_RELEASE) == 0)
		return false;
	TargetingMethod = XComPresentationLayer(XComTacticalController(Outer).Pres).GetTacticalHUD().GetTargetingMethod();
	return TargetingMethod != none && TargetingMethod.AllowMouseConfirm()
		&& FireOverride(TupleConfirm, 'OverrideTargetingMouseConfirm', TargetingMethod);
}

simulated function bool FreeAimOverridden()
{
	return FireOverride(TupleFreeAim, 'OverrideFreeAimUpdate', XComPresentationLayer(XComTacticalController(Outer).Pres).GetTacticalHUD().GetTargetingMethod());
}

state UsingSecondaryTargetingMethod
{
	simulated function bool LMouse(int ActionMask)
	{
		if (MouseConfirmOverridden(ActionMask))
			return true;
		return super.LMouse(ActionMask);
	}

	simulated function Mouse_CheckForFreeAim()
	{
		if (!FreeAimOverridden())
			super.Mouse_CheckForFreeAim();
	}
}

state UsingTargetingMethod
{
	simulated function bool LMouse(int ActionMask)
	{
		if (MouseConfirmOverridden(ActionMask))
			return true;
		return super.LMouse(ActionMask);
	}

	simulated function Mouse_CheckForFreeAim()
	{
		if (!FreeAimOverridden())
			super.Mouse_CheckForFreeAim();
	}
}

state ActiveUnit_Moving
{
	function bool RMouse(int ActionMask)
	{
		// Same condition as vanilla's ClickToPath() branch on release; a swallowed click also drops the hold timer
		if ((ActionMask & class'UIUtilities_Input'.const.FXS_ACTION_RELEASE) != 0 && !IsKeyPressed(eTBC_Waypoint)
			&& m_fRightMouseHoldTime > 0.0 && FireOverride(TupleClick, 'OverrideClickToPath', GetActiveUnit()))
		{
			m_fRightMouseHoldTime = 0.0;
			return true;
		}
		return super.RMouse(ActionMask);
	}
}

simulated function Mouse_CheckForPathing()
{
	if (!FireOverride(TuplePathing, 'OverridePathingUpdate', GetActiveUnit()))
		super.Mouse_CheckForPathing();
}
