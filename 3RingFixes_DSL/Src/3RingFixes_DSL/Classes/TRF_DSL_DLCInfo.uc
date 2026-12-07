// Load-order check. Config/XComEngine.ini removes DSL's ModClassOverrides line and adds ours, but the removal only works
// when DSL's ini merged first (mod paths load in order, mod folders alphabetically within each). If DSL's line is still
// there, DSL's row class wins and this mod does nothing. The engine has already read the overrides by now, so they can't
// be fixed here; TRF_DSL_ShellWarning tells the player at the main menu instead.
class TRF_DSL_DLCInfo extends X2DownloadableContentInfo;

static event OnPostTemplatesCreated()
{
	local Engine Eng;
	local int i;

	Eng = class'Engine'.static.GetEngine();
	for (i = 0; i < Eng.ModClassOverrides.Length; i++)
	{
		if (Eng.ModClassOverrides[i].BaseGameClass == 'UIPersonnel_SoldierListItem'
			&& string(Eng.ModClassOverrides[i].ModClass) ~= "WOTC_DSL_Rusty.UIPersonnel_SoldierListItemDetailed")
		{
			`log("load order: DSL's override is still active, so this mod is inactive",, '3RingFixes_DSL');
			class'TRF_DSL_ShellWarning'.static.Cdo().bLoadOrderWrong = true;
			return;
		}
	}
}
