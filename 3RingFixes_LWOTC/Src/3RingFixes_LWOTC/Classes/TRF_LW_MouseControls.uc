// LWOTC replaces the HUD mouse controls with UITacticalHUD_MouseControls_LWOfficerPack (spawned explicitly), so 3RingFixes' override
// of the base panel misses it. Same OverrideEndTurn hook on the End Turn button: see TRF_MouseControls and TRF_Hooks.
class TRF_LW_MouseControls extends UITacticalHUD_MouseControls_LWOfficerPack;

simulated function bool OnAccept()
{
	if (class'TRF_Hooks'.static.FireEndTurnClick(self))
		return true;
	return super.OnAccept();
}
