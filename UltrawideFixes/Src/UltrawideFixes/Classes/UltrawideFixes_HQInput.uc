class UltrawideFixes_HQInput extends XComHeadquartersInput;

simulated function bool TestMouseConsumedByFlash()
{
	if (!class'UltrawideFixes_Gate'.default.bFixGate)
		return super.TestMouseConsumedByFlash();
	if (m_bConsumedByFlashCached == false)
	{
		m_bConsumedByFlash = class'UltrawideFixes_Gate'.static.Consumed(self);
		m_bConsumedByFlashCached = true;
	}
	return m_bConsumedByFlash;
}
