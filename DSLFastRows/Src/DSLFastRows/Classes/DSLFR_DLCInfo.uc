// Load-order warning. Config/XComEngine.ini removes DSL's ModClassOverrides line and adds ours, but the removal only works
// when DSL's ini merged first (mod folders load alphabetically within each mod directory). If DSL's line is still there,
// DSL's row class wins and this mod does nothing. The engine has already read the overrides by now, so they can't be
// fixed here; instead this DLCInfo takes the DLCIdentifier DSLFastRowsLoadOrder, whose CHModDependency (XComGame.ini)
// lists a made-up required mod named for the fix, and the Highlander's main-menu dependency popup reports it.
class DSLFR_DLCInfo extends X2DownloadableContentInfo;

static event OnPostTemplatesCreated()
{
	local X2DownloadableContentInfo DLCInfo;
	local array<X2DownloadableContentInfo> DLCInfos;
	local Engine Eng;
	local int i;

	Eng = class'Engine'.static.GetEngine();
	for (i = 0; i < Eng.ModClassOverrides.Length; i++)
	{
		if (Eng.ModClassOverrides[i].BaseGameClass == 'UIPersonnel_SoldierListItem'
			&& string(Eng.ModClassOverrides[i].ModClass) ~= "WOTC_DSL_Rusty.UIPersonnel_SoldierListItemDetailed")
		{
			`log("load order: DSL's override is still active, so this mod is inactive",, 'DSLFastRows');
			DLCInfos = `ONLINEEVENTMGR.GetDLCInfos(false);
			foreach DLCInfos(DLCInfo)
			{
				if (DSLFR_DLCInfo(DLCInfo) != none)
				{
					DLCInfo.DLCIdentifier = "DSLFastRowsLoadOrder";
				}
			}
			return;
		}
	}
}
