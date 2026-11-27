class UIClickFix_TacticalInput extends XComTacticalInput;

simulated function bool TestMouseConsumedByFlash()
{
	if (!class'UIClickFix_Gate'.default.bFixGate)
		return super.TestMouseConsumedByFlash();
	if (m_bConsumedByFlashCached == false)
	{
		m_bConsumedByFlash = class'UIClickFix_Gate'.static.Consumed(self);
		m_bConsumedByFlashCached = true;
	}
	return m_bConsumedByFlash;
}
