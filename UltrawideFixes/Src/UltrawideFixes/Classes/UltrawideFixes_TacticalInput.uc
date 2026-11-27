class UltrawideFixes_TacticalInput extends XComTacticalInput;

`include(UltrawideFixes\Classes\UltrawideFixesDbg.uci)

simulated function bool TestMouseConsumedByFlash()
{
	if (!class'UltrawideFixes_Gate'.default.bFixGate)
	{
		`UWFDbg("UWFDbg: TacticalInput bFixGate is off so the click gate falls through to super");
		return super.TestMouseConsumedByFlash();
	}
	if (m_bConsumedByFlashCached == false)
	{
		m_bConsumedByFlash = class'UltrawideFixes_Gate'.static.Consumed(self);
		m_bConsumedByFlashCached = true;
	}
	return m_bConsumedByFlash;
}
