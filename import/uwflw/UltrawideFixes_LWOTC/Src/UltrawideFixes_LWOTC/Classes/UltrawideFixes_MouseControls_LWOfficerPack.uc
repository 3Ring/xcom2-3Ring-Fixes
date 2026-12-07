// LWOTC replaces the HUD mouse controls with UITacticalHUD_MouseControls_LWOfficerPack (spawned explicitly), so UltrawideFixes' override
// of the base panel misses it. Same OverrideEndTurn hook on the End Turn button: see UltrawideFixes_MouseControls and UltrawideFixes_Hooks.
class UltrawideFixes_MouseControls_LWOfficerPack extends UITacticalHUD_MouseControls_LWOfficerPack;

simulated function bool OnAccept()
{
	if (class'UltrawideFixes_Hooks'.static.FireEndTurnClick(self))
		return true;
	return super.OnAccept();
}
