// Add-on check. LWOTC's Armory and Squad Select picker listeners (ScreenClass = UIPersonnel_Armory, UIPersonnel_SquadSelect)
// never fire for FSL_UIPersonnel_Armory and FSL_UIPersonnel_SquadSelect; FastSoldierList_LWOTC forwards them. With LWOTC
// active and the add-on not, soldiers on covert actions stay greyed out in the Armory and the picker lets you pick a second
// officer or a soldier from another squad, so FSL_ShellWarning tells the player at the main menu.
class FSL_DLCInfo extends X2DownloadableContentInfo;

static event OnPostTemplatesCreated()
{
	local XComOnlineEventMgr EventMgr;
	local bool bLWOTC, bAddOn;
	local int i;

	EventMgr = `ONLINEEVENTMGR;
	for (i = 0; i < EventMgr.GetNumDLC(); i++)
	{
		bLWOTC = bLWOTC || EventMgr.GetDLCNames(i) == 'LongWarOfTheChosen';
		bAddOn = bAddOn || EventMgr.GetDLCNames(i) == 'FastSoldierList_LWOTC';
	}
	if (bLWOTC && !bAddOn)
	{
		`log("LWOTC is active but FastSoldierList_LWOTC is not",, 'FastSoldierList');
		class'FSL_ShellWarning'.static.Cdo().bAddOnMissing = true;
	}
}
