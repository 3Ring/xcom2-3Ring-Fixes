// UIScreenListener.ScreenClass matches the exact class, so LWOTC's listeners on UIPersonnel_Armory and UIPersonnel_SquadSelect never fire for this
// mod's overrides of those screens, whatever the fast-lists setting. The two subclasses forward to them: the Armory one re-enables soldiers on covert
// actions, the Workshop LWOTC's Squad Select one greys out a second officer and soldiers in other squads (later LWOTC builds dropped it for an
// OnSortFinished listener that accepts subclasses). The listener is loaded by name, so without LWOTC, or without that class, nothing is forwarded.
class TRF_LWListenerForward extends UIScreenListener abstract;

var string ListenerPath;
var UIScreenListener InnerObj;
var bool bLoaded;

// LWOTC's listener, loaded on first use; none without LWOTC or that class
function UIScreenListener Inner()
{
	local class<UIScreenListener> ListenerClass;

	if (!bLoaded)
	{
		bLoaded = true;
		ListenerClass = class<UIScreenListener>(DynamicLoadObject(ListenerPath, class'Class', true));
		if (ListenerClass != none)
			InnerObj = new ListenerClass;
	}
	return InnerObj;
}

event OnInit(UIScreen Screen)
{
	if (Inner() != none)
		InnerObj.OnInit(Screen);
}

event OnReceiveFocus(UIScreen Screen)
{
	if (Inner() != none)
		InnerObj.OnReceiveFocus(Screen);
}
