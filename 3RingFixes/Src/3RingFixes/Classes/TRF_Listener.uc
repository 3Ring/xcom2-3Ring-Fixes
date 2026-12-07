// Runs on every screen: copies saved Mod Config Menu settings over TRF_Settings and applies the view setting. On the Mod Config Menu screen it
// adds this mod's page (TRF_MCM) and, when that fix is on, the tooltip watcher (TRF_MCMTooltipWatcher).
class TRF_Listener extends UIScreenListener;

event OnInit(UIScreen Screen)
{
	local TRF_MCM Page;

	class'TRF_MCM'.static.Apply();
	class'TRF_Settings'.static.ApplyView();
	if (MCM_API(Screen) != none)
	{
		Page = new class'TRF_MCM';
		Page.Init(Screen);
		if (class'TRF_Settings'.default.bMCMTooltips)
			Screen.Spawn(class'TRF_MCMTooltipWatcher', Screen);
	}
}
