// Keeps every Mod Config Menu setting's hover tooltip working while the menu is open. The Mod Config Menu (Workshop 667104300, last released 2020) has two
// tooltip bugs, both from MCM_SettingBase:
// - A page's tooltips never show the first time it is displayed: AfterParentPageDisplayed sets them on the row's BG before the BG exists on the Flash side,
//   so they only work after the page is shown a second time (github.com/andrewgu/ModConfigMenu pull 61).
// - A setting disabled and enabled again loses its tooltip: SetEditable calls UIMechaListItem.SetDisabled, which removes the BG's tooltip when no reason is
//   given (issue 42).
// So a few times a second, each setting row whose BG is ready gets its tooltip set again unless this watcher already set the one it has, which mends both.
// The tooltip also gets TooltipWidth room (issue 30: the game's 300 wraps a long one into a tall, narrow column), and a "<" that cannot start a tag is escaped:
// tooltips render as HTML, so "(< 1: dim)" cut the text off at the "<" (Escaped)
class TRF_MCMTooltipWatcher extends Actor config(ThreeRingFixes);

var config float TooltipWidth;
var array<int> Mended; // the tooltip ids this watcher set
var float NextCheck;

event Tick(float DeltaTime)
{
	local UIMechaListItem Item;
	local MCM_API_Setting Setting;
	local string Tip;

	if (Owner == none || UIScreen(Owner).bIsRemoved)
	{
		Destroy();
		return;
	}
	if (WorldInfo.RealTimeSeconds < NextCheck)
		return;
	NextCheck = WorldInfo.RealTimeSeconds + 0.2;
	foreach AllActors(class'UIMechaListItem', Item)
	{
		Setting = MCM_API_Setting(Item);
		if (Setting == none || Item.BG == none || !Item.BG.bIsInited)
			continue;
		Tip = Setting.GetHoverTooltip();
		if (Tip == "" || (Item.BG.bHasTooltip && Mended.Find(Item.BG.CachedTooltipId) != INDEX_NONE))
			continue;
		Item.BG.SetTooltipText(Escaped(Tip));
		Widen(Item.BG);
		Mended.AddItem(Item.BG.CachedTooltipId);
	}
}

// Tip with each "<" that cannot open or close a tag (not followed by a letter, "/" or "!") as "&lt;", so it shows as text. A tag a mod puts in on purpose
// (<font color=...>, <br>) is left alone
static function string Escaped(string Tip)
{
	local string Out, Next;
	local int i;

	i = InStr(Tip, "<");
	while (i != INDEX_NONE)
	{
		Next = Mid(Tip, i + 1, 1);
		Out $= Left(Tip, i) $ ((Next != "" && (InStr("abcdefghijklmnopqrstuvwxyz/!", Locs(Next)) != INDEX_NONE)) ? "<" : "&lt;");
		Tip = Mid(Tip, i + 1);
		i = InStr(Tip, "<");
	}
	return Out $ Tip;
}

// The game's text tooltips share one UITextTooltip holding each one's data by id
function Widen(UIPanel P)
{
	local UITextTooltip T;
	local int i;

	T = P.Movie.Pres.m_kTooltipMgr.TextTooltip;
	for (i = 0; T != none && i < T.TextTooltipData.Length; i++)
		if (T.TextTooltipData[i].ID == P.CachedTooltipId)
			T.TextTooltipData[i].maxW = TooltipWidth;
}

defaultproperties
{
	bAlwaysTick=true // the pause menu pauses the world, and the Mod Config Menu opens from it in a mission
}
