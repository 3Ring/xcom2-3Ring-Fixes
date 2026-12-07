// A tooltip watcher on each Mod Config Menu screen (MCMF_Watcher)
class MCMF_Listener extends UIScreenListener;

event OnInit(UIScreen Screen)
{
	if (MCM_API(Screen) != none)
		Screen.Spawn(class'MCMF_Watcher', Screen);
}
