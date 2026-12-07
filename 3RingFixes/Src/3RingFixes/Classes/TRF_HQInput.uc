class TRF_HQInput extends XComHeadquartersInput;

`include(3RingFixes\Classes\3RingFixesDbg.uci)

`if(`isdefined(debug))
var config bool DbgOffLogged; // debug-log dedup only
`endif

simulated function bool TestMouseConsumedByFlash()
{
	if (!class'TRF_Settings'.default.bClickFix)
	{
`if(`isdefined(debug))
		if (!default.DbgOffLogged)
		{
			default.DbgOffLogged = true;
			`TRFDbg("Click fix: HQInput click fix is off so the click gate falls through to super");
		}
`endif
		return super.TestMouseConsumedByFlash();
	}
	if (m_bConsumedByFlashCached == false)
	{
		m_bConsumedByFlash = class'TRF_Gate'.static.Consumed(self);
		m_bConsumedByFlashCached = true;
	}
	return m_bConsumedByFlash;
}
