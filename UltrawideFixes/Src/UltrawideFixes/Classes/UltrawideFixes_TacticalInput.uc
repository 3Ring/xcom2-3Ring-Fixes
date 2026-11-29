class UltrawideFixes_TacticalInput extends XComTacticalInput;

`include(UltrawideFixes\Classes\UltrawideFixesDbg.uci)

// Cached hook tuples, see the hooks at the end of this file
var XComLWTuple TupleConfirm, TupleClick, TupleFreeAim, TuplePathing, TupleHotKey, TupleHotName, TupleTarget, TupleActor, TupleLoot, TupleWaypoint, TupleEndTurn;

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
// Tuple Id = event name, Data[0].b = bOverride (listener sets true to skip vanilla), Data[1].o = context object, then per-event slots.
// Where the hooked function returns a value, its last slot is a bool holding it (true on entry) that the listener may change; it is read only when bOverride is set.
// Tuples are cached (one per hook) and reset per call, so listeners must not keep a reference.
// OverrideTargetingMouseConfirm, OverrideClickToPath, OverrideFreeAimUpdate, OverridePathingUpdate: see the README. Added for the squad planner:
//   OverrideTargetingMouseConfirm also fires for targeting methods that vanilla's mouse click ignores ([2] bool = vanilla would confirm); only for a world click, never a HUD click.
//   OverrideActivateAbilityByHotKey, OverrideActivateAbilityByName   context the ability container, [2] int ability index in it, [3] bool return. Release only, and only for an ability that exists.
//   OverrideTargetUnit            context XGUnit (not our team) clicked in the world, [2] bool return. Skips TargetUnit, so no targeting starts.
//   OverrideClickInteractiveLevelActor   context XComInteractiveLevelActor clicked, [2] bool return. Skips the direct targeting or activation.
//   OverrideActivateLoot          context active XGUnit, [2] int loot ability ObjectID, [3] int primary target ObjectID, [4] bool return. Skips the loot activation.
//   OverrideClickToAddOrRemoveWaypoint   context active XGUnit. Skips the waypoint edit (waypoint key + right click, waypoint hold, X key).
//   OverrideEndTurn               context this input; Back/End/Backspace release. Skips the targeting cancel and PerformEndTurn. The HUD button fires it too, from UltrawideFixes_MouseControls.

simulated function UITacticalHUD TacticalHUD()
{
	return XComPresentationLayer(XComTacticalController(Outer).Pres).GetTacticalHUD();
}

simulated function Prepare(out XComLWTuple Tuple, name EventId, Object Context, optional string ExtraKinds)
{
	if (Tuple == none)
		Tuple = class'UltrawideFixes_Hooks'.static.NewTuple(EventId, Context, ExtraKinds);
	Tuple.Data[0].b = false;
	Tuple.Data[1].o = Context;
}

simulated function bool Fire(XComLWTuple Tuple)
{
	`XEVENTMGR.TriggerEvent(Tuple.Id, Tuple, self);
	return Tuple.Data[0].b;
}

simulated function bool FireOverride(out XComLWTuple Tuple, name EventId, Object Context)
{
	Prepare(Tuple, EventId, Context);
	return Fire(Tuple);
}

// A hook with no slots but the return value, in [2]
simulated function bool FireReturning(out XComLWTuple Tuple, name EventId, Object Context)
{
	Prepare(Tuple, EventId, Context, "b");
	Tuple.Data[2].b = true;
	return Fire(Tuple);
}

simulated function bool MouseConfirmOverridden(int ActionMask)
{
	local X2TargetingMethod TargetingMethod;
	local bool bVanillaConfirm;

	if ((ActionMask & class'UIUtilities_Input'.const.FXS_ACTION_RELEASE) == 0)
		return false;
	TargetingMethod = TacticalHUD().GetTargetingMethod();
	if (TargetingMethod == none)
		return false;
	bVanillaConfirm = TargetingMethod.AllowMouseConfirm();
	if (!bVanillaConfirm && TestMouseConsumedByFlash())
		return false;
	Prepare(TupleConfirm, 'OverrideTargetingMouseConfirm', TargetingMethod, "b");
	TupleConfirm.Data[2].b = bVanillaConfirm;
	return Fire(TupleConfirm);
}

simulated function bool FreeAimOverridden()
{
	return FireOverride(TupleFreeAim, 'OverrideFreeAimUpdate', TacticalHUD().GetTargetingMethod());
}

simulated function bool HotbarOverridden(out XComLWTuple Tuple, name EventId, int ActionMask, int AbilityIndex)
{
	if ((ActionMask & class'UIUtilities_Input'.const.FXS_ACTION_RELEASE) == 0 || AbilityIndex == INDEX_NONE)
		return false;
	Prepare(Tuple, EventId, TacticalHUD().m_kAbilityHUD, "ib");
	Tuple.Data[2].i = AbilityIndex;
	Tuple.Data[3].b = true;
	return Fire(Tuple);
}

simulated function bool ActivateAbilityByHotKey(int ActionMask, int KeyCode)
{
	if (HotbarOverridden(TupleHotKey, 'OverrideActivateAbilityByHotKey', ActionMask, TacticalHUD().m_kAbilityHUD.GetAbilityIndexByHotKey(KeyCode)))
		return TupleHotKey.Data[3].b;
	return super.ActivateAbilityByHotKey(ActionMask, KeyCode);
}

simulated function bool ActivateAbilityByName(int ActionMask, name AbilityName)
{
	if (HotbarOverridden(TupleHotName, 'OverrideActivateAbilityByName', ActionMask, TacticalHUD().m_kAbilityHUD.GetAbilityIndexByName(AbilityName)))
		return TupleHotName.Data[3].b;
	return super.ActivateAbilityByName(ActionMask, AbilityName);
}

simulated function bool TargetUnit(XGUnit kTargetedUnit)
{
	// Vanilla bails with no active unit and for our own team; the hook fires only where it would go on to target
	if (GetActiveUnit() != none && kTargetedUnit.m_eTeam != XComTacticalController(Outer).m_XGPlayer.m_eTeam
		&& FireReturning(TupleTarget, 'OverrideTargetUnit', kTargetedUnit))
		return TupleTarget.Data[2].b;
	return super.TargetUnit(kTargetedUnit);
}

simulated function bool ClickInterativeLevelActor(IMouseInteractionInterface MouseTarget)
{
	if (XComInteractiveLevelActor(MouseTarget) != none
		&& FireReturning(TupleActor, 'OverrideClickInteractiveLevelActor', XComInteractiveLevelActor(MouseTarget)))
		return TupleActor.Data[2].b;
	return super.ClickInterativeLevelActor(MouseTarget);
}

// The ActivateAbility call at both success points of ActiveUnit_Moving.ClickLoot (target index 0 for a world click, -1 for a pawn click, as vanilla), which vanilla follows with SetSendGameState(false) and a true return
simulated function bool ActivateLoot(AvailableAction Action, XComGameStateContext LootContext, int TargetObjectID, int TargetIndex)
{
	local bool bResult;

	bResult = true;
	Prepare(TupleLoot, 'OverrideActivateLoot', GetActiveUnit(), "iib");
	TupleLoot.Data[2].i = Action.AbilityObjectRef.ObjectID;
	TupleLoot.Data[3].i = TargetObjectID;
	TupleLoot.Data[4].b = true;
	if (Fire(TupleLoot))
		bResult = TupleLoot.Data[4].b;
	else
		class'XComGameStateContext_Ability'.static.ActivateAbility(Action, TargetIndex);
	LootContext.SetSendGameState(false);
	return bResult;
}

function ClickToAddOrRemoveWaypoint()
{
	if (!FireOverride(TupleWaypoint, 'OverrideClickToAddOrRemoveWaypoint', GetActiveUnit()))
		super.ClickToAddOrRemoveWaypoint();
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
		// Same condition as vanilla's ClickToPath() branch on release; a swallowed click also drops the hold timer.
		// A move along waypoints is this same click (the path pawn holds the waypoints); the waypoint-key release only edits waypoints, see OverrideClickToAddOrRemoveWaypoint
		if ((ActionMask & class'UIUtilities_Input'.const.FXS_ACTION_RELEASE) != 0 && !IsKeyPressed(eTBC_Waypoint)
			&& m_fRightMouseHoldTime > 0.0 && FireOverride(TupleClick, 'OverrideClickToPath', GetActiveUnit()))
		{
			m_fRightMouseHoldTime = 0.0;
			return true;
		}
		return super.RMouse(ActionMask);
	}

	function bool Back_Button(int ActionMask)
	{
		if ((ActionMask & class'UIUtilities_Input'.const.FXS_ACTION_RELEASE) != 0 && FireOverride(TupleEndTurn, 'OverrideEndTurn', self))
			return true;
		return super.Back_Button(ActionMask);
	}

	// Vanilla's ClickLoot with ActivateAbility replaced by ActivateLoot
	function bool ClickLoot(IMouseInteractionInterface MouseTarget)
	{
		local XComUnitPawn kPawn;
		local XComGameState_Unit ActiveUnitState, LootUnitState;
		local GameRulesCache_Unit LooterRules;
		local AvailableAction Action;
		local XComGameStateContext LootAbilityContext;
		local XComGameState_Ability LootAbility;
		local AvailableTarget Target;
		local bool bFoundLootAbility;
		local Actor HitActor;
		local Vector vHitLocation, vHitNormal;
		local TTile HitTile;
		local Lootable LootableObj;
		local XComGameState_BaseObject TestObject;

		ActiveUnitState = XComGameState_Unit(`XCOMHISTORY.GetGameStateForObjectID(GetActiveUnit().ObjectID));
		if (`TACTICALRULES.GetGameRulesCache_Unit(ActiveUnitState.GetReference(), LooterRules))
		{
			foreach LooterRules.AvailableActions(Action)
			{
				LootAbility = XComGameState_Ability(`XCOMHISTORY.GetGameStateForObjectID(Action.AbilityObjectRef.ObjectID));
				if (LootAbility != none && LootAbility.IsLootAbility())
				{
					LootAbilityContext = LootAbility.GetParentGameState().GetContext();
					LootAbilityContext.SetSendGameState(true);
					bFoundLootAbility = true;
					break;
				}
			}
			if (bFoundLootAbility && Action.AvailableCode == 'AA_Success')
			{
				kPawn = XComUnitPawn(MouseTarget);
				if (kPawn == none)
				{
					HitActor = `XTRACEMGR.XTrace(eXTrace_AllActors, vHitLocation, vHitNormal,
									  GetXComHUD().CachedMouseWorldOrigin + (GetXComHUD().CachedMouseWorldDirection * 100000.0f),
									  GetXComHUD().CachedMouseWorldOrigin, vect(0,0,0));
					if (HitActor != none)
					{
						foreach `XCOMHISTORY.IterateByClassType(class'XComGameState_BaseObject', TestObject)
						{
							LootableObj = Lootable(TestObject);
							if (LootableObj != none)
							{
								HitTile = LootableObj.GetLootLocation();
								vHitNormal = `XWORLD.GetPositionFromTileCoordinates(HitTile);
								if (VSize(vHitNormal - `XWORLD.GetPositionFromTileCoordinates(ActiveUnitState.TileLocation))
									<= class'X2Ability_DefaultAbilitySet'.default.LOOT_RANGE)
								{
									foreach Action.AvailableTargets(Target)
									{
										if (Target.PrimaryTarget.ObjectID == XComGameState_BaseObject(LootableObj).ObjectID)
											return ActivateLoot(Action, LootAbilityContext, Target.PrimaryTarget.ObjectID, 0);
									}
								}
							}
						}
					}
				}
				else
				{
					LootUnitState = XComGameState_Unit(`XCOMHISTORY.GetGameStateForObjectID(kPawn.GetGameUnit().ObjectID));
					foreach Action.AvailableTargets(Target)
					{
						if (Target.PrimaryTarget.ObjectID == LootUnitState.ObjectID)
							return ActivateLoot(Action, LootAbilityContext, Target.PrimaryTarget.ObjectID, -1);
					}
				}
			}
		}
		return false;
	}
}

simulated function Mouse_CheckForPathing()
{
	if (!FireOverride(TuplePathing, 'OverridePathingUpdate', GetActiveUnit()))
		super.Mouse_CheckForPathing();
}
