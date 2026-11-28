class UltrawideFixes_TacticalInput extends XComTacticalInput;

`include(UltrawideFixes\Classes\UltrawideFixesDbg.uci)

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
