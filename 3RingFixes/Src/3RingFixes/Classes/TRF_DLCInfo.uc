// Add-on check. LWOTC's Armory and Squad Select picker listeners (ScreenClass = UIPersonnel_Armory, UIPersonnel_SquadSelect)
// never fire for TRF_UIPersonnel_Armory and TRF_UIPersonnel_SquadSelect; 3RingFixes_LWOTC forwards them. With LWOTC
// active and the add-on not, soldiers on covert actions stay greyed out in the Armory and the picker lets you pick a second
// officer or a soldier from another squad, so TRF_ShellWarning tells the player at the main menu.
class TRF_DLCInfo extends X2DownloadableContentInfo;

static event OnPostTemplatesCreated()
{
	local XComOnlineEventMgr EventMgr;
	local bool bLWOTC, bAddOn;
	local int i;

	EventMgr = `ONLINEEVENTMGR;
	for (i = 0; i < EventMgr.GetNumDLC(); i++)
	{
		bLWOTC = bLWOTC || EventMgr.GetDLCNames(i) == 'LongWarOfTheChosen';
		bAddOn = bAddOn || EventMgr.GetDLCNames(i) == '3RingFixes_LWOTC';
	}
	if (bLWOTC && !bAddOn)
	{
		`log("LWOTC is active but 3RingFixes_LWOTC is not",, '3RingFixes');
		class'TRF_ShellWarning'.static.Cdo().bAddOnMissing = true;
	}
}
