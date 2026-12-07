// LWOTC spawns UITacticalHUD_MouseControls_LWOfficerPack explicitly, so 3RingFixes' override of the base panel misses it.
class TRF_LW_MouseControls extends UITacticalHUD_MouseControls_LWOfficerPack;

simulated function bool OnAccept()
{
	if (class'TRF_Hooks'.static.FireEndTurnClick(self))
	{
		return true;
	}
	return super.OnAccept();
}
