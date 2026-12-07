class TRF_MouseControls extends UITacticalHUD_MouseControls;

simulated function bool OnAccept()
{
	if (class'TRF_Hooks'.static.FireEndTurnClick(self))
	{
		return true;
	}
	return super.OnAccept();
}
