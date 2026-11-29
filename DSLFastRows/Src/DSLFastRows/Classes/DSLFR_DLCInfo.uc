// Load-order guard. Config/XComEngine.ini removes DSL's ModClassOverrides line and adds ours, but the removal only works
// when DSL's ini was merged first. If DSL's line came back, drop every other override of the soldier row so ours wins.
class DSLFR_DLCInfo extends X2DownloadableContentInfo;

static event OnPostTemplatesCreated()
{
	local Engine Eng;
	local int i;
	local bool bOurs;

	Eng = class'Engine'.static.GetEngine();
	for (i = Eng.ModClassOverrides.Length - 1; i >= 0; i--)
	{
		if (Eng.ModClassOverrides[i].BaseGameClass != 'UIPersonnel_SoldierListItem')
		{
			continue;
		}
		if (string(Eng.ModClassOverrides[i].ModClass) ~= "DSLFastRows.DSLFR_SoldierListItem")
		{
			bOurs = true;
			continue;
		}
		`log("load order: removing override" @ Eng.ModClassOverrides[i].ModClass,, 'DSLFastRows');
		Eng.ModClassOverrides.Remove(i, 1);
	}
	if (!bOurs)
	{
		`log("load order: our override is missing",, 'DSLFastRows');
	}
}
