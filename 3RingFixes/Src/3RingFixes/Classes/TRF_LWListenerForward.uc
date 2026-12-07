// UIScreenListener.ScreenClass matches the exact class, so LWOTC's listeners on UIPersonnel_Armory and UIPersonnel_SquadSelect never fire for this
// mod's overrides of those screens, whatever the fast-lists setting. LWOTC's Armory listener re-enables soldiers on covert actions; Workshop LWOTC's
// Squad Select one greys out a second officer and soldiers in other squads (absent in LWOTC builds that use an OnSortFinished listener, which
// accepts subclasses). Listeners are loaded by name so that without LWOTC, or without that class, nothing is forwarded.
class TRF_LWListenerForward extends UIScreenListener abstract;

var string ListenerPath;
var UIScreenListener InnerObj;
var bool bLoaded;

function UIScreenListener Inner()
{
	local class<UIScreenListener> ListenerClass;

	if (!bLoaded)
	{
		bLoaded = true;
		ListenerClass = class<UIScreenListener>(DynamicLoadObject(ListenerPath, class'Class', true));
		if (ListenerClass != none)
		{
			InnerObj = new ListenerClass;
		}
	}
	return InnerObj;
}

event OnInit(UIScreen Screen)
{
	if (Inner() != none)
	{
		InnerObj.OnInit(Screen);
	}
}

event OnReceiveFocus(UIScreen Screen)
{
	if (Inner() != none)
	{
		InnerObj.OnReceiveFocus(Screen);
	}
}
