// Replaces UITacticalHUD_MouseControls (config ModClassOverrides) to give other mods OverrideEndTurn on the HUD End Turn button.
class UltrawideFixes_MouseControls extends UITacticalHUD_MouseControls;

simulated function bool OnAccept()
{
	if (class'UltrawideFixes_Hooks'.static.FireEndTurnClick(self))
		return true;
	return super.OnAccept();
}
