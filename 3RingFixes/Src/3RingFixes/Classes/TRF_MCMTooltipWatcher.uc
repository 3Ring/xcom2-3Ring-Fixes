// MCM_SettingBase sets a row's tooltip before its BG exists on the Flash side (so a page's tooltips show only from its second display),
// and SetEditable's SetDisabled drops it, so tooltips are set again once the BG is ready. The game's 300-pixel width makes a tall, narrow column.
class TRF_MCMTooltipWatcher extends Actor config(ThreeRingFixes);

var config float TooltipWidth;
var array<int> Mended;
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
	{
		return;
	}
	NextCheck = WorldInfo.RealTimeSeconds + 0.2;
	foreach AllActors(class'UIMechaListItem', Item)
	{
		Setting = MCM_API_Setting(Item);
		if (Setting == none || Item.BG == none || !Item.BG.bIsInited)
		{
			continue;
		}
		Tip = Setting.GetHoverTooltip();
		if (Tip == "" || (Item.BG.bHasTooltip && Mended.Find(Item.BG.CachedTooltipId) != INDEX_NONE))
		{
			continue;
		}
		Item.BG.SetTooltipText(Escaped(Tip));
		Widen(Item.BG);
		Mended.AddItem(Item.BG.CachedTooltipId);
	}
}

// Tooltips render as HTML, where a bare "<" cuts the text off; one that can open or close a tag is left alone so a mod's own tags
// (<font color=...>, <br>) still work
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
	{
		if (T.TextTooltipData[i].ID == P.CachedTooltipId)
		{
			T.TextTooltipData[i].maxW = TooltipWidth;
		}
	}
}

defaultproperties
{
	bAlwaysTick=true // the pause menu pauses the world, and the Mod Config Menu opens from it in a mission
}
