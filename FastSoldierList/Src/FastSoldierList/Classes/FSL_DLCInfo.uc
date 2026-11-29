// Add-on check. LWOTC's Armory listener (ScreenClass = UIPersonnel_Armory) never fires for FSL_UIPersonnel_Armory;
// FastSoldierList_LWOTC forwards it. With LWOTC active and the add-on not, soldiers on covert actions stay greyed out,
// so FSL_ShellWarning tells the player at the main menu.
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
