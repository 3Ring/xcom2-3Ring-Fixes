// Add-on check. With LWOTC active and 3RingFixes_LWOTC not, Squad Management has no fast list and the hook events miss LWOTC's own ability bar
// and End Turn button (other mods' features on those hooks, such as Target Lock Confirm's, stop working there), so TRF_ShellWarning tells the
// player at the main menu. LWOTC's own list listeners are forwarded by this mod (TRF_LWListenerForward).
class TRF_DLCInfo extends X2DownloadableContentInfo;

static event OnPostTemplatesCreated()
{
	if (class'TRF_Settings'.static.IsModActive('LongWarOfTheChosen') && !class'TRF_Settings'.static.IsModActive('3RingFixes_LWOTC'))
	{
		`log("LWOTC is active but 3RingFixes_LWOTC is not",, '3RingFixes');
		class'TRF_ShellWarning'.static.Cdo().bAddOnMissing = true;
	}
}
