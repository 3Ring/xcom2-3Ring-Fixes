// The Mod Config Menu page: one checkbox per fix. Saved settings live in the player's XComThreeRingFixesSettings.ini, which this mod does not ship,
// and Apply copies them over TRF_Settings' defaults, which every fix reads.
class TRF_MCM extends Object config(ThreeRingFixesSettings);

var config bool bSaved;
var config bool bClickFix, bUltrawideView, bGeoscapeIcons, bFastLists, bFastDSLRows, bMCMTooltips;

var MCM_API_Checkbox ClickBox, ViewBox, GeoscapeBox, ListsBox, DSLBox, TooltipBox;

static function Apply()
{
	if (!default.bSaved)
		return;
	class'TRF_Settings'.default.bClickFix = default.bClickFix;
	class'TRF_Settings'.default.bUltrawideView = default.bUltrawideView;
	class'TRF_Settings'.default.bGeoscapeIcons = default.bGeoscapeIcons;
	class'TRF_Settings'.default.bFastLists = default.bFastLists;
	class'TRF_Settings'.default.bFastDSLRows = default.bFastDSLRows;
	class'TRF_Settings'.default.bMCMTooltips = default.bMCMTooltips;
}

// Whether a mod (an add-on, by its DLC name) is active this session
static function bool Active(name DLC)
{
	local XComOnlineEventMgr EventMgr;
	local int i;

	EventMgr = `ONLINEEVENTMGR;
	for (i = 0; i < EventMgr.GetNumDLC(); i++)
		if (EventMgr.GetDLCNames(i) == DLC)
			return true;
	return false;
}

function Init(UIScreen Screen)
{
	MCM_API(Screen).RegisterClientMod(1, 0, Build);
}

function Build(MCM_API_Instance API, int GameMode)
{
	local MCM_API_SettingsPage Page;
	local MCM_API_SettingsGroup Group;
	local string Lists;

	Page = API.NewSettingsPage("3Ring's Bugfixes and Optimizations");
	Page.SetPageTitle("3Ring's Bugfixes and Optimizations");
	Page.SetSaveHandler(Save);
	Page.EnableResetButton(Reset);

	Group = Page.AddGroup('Ultrawide', "Ultrawide");
	ClickBox = Group.AddCheckbox('bClickFix', "HUD click fix", "At resolutions wider than 16:9, a click on the hotbar or another HUD button stops also clicking the map behind it", class'TRF_Settings'.default.bClickFix);
	ViewBox = Group.AddCheckbox('bUltrawideView', "Ultrawide view", "The view keeps its height and widens at the sides instead of cropping the top and bottom", class'TRF_Settings'.default.bUltrawideView);

	Group = Page.AddGroup('Geoscape', "Geoscape");
	GeoscapeBox = Group.AddCheckbox('bGeoscapeIcons', "Icon click fix", "A click on a map icon opens that icon instead of a neighbouring one. Applies the next time the Geoscape opens", class'TRF_Settings'.default.bGeoscapeIcons);

	Group = Page.AddGroup('Lists', "Soldier lists");
	// Each add-on's setting and screens show only when that add-on is active
	Lists = "Armory, Squad Select";
	if (Active('3RingFixes_LWOTC'))
		Lists $= ", Squad Management";
	if (Active('3RingFixes_SSAAT'))
		Lists $= ", Squad Select At Any Time's picker";
	ListsBox = Group.AddCheckbox('bFastLists', "Fast soldier lists", "Sorting, and coming back to the list, reuse its rows instead of rebuilding them: " $ Lists, class'TRF_Settings'.default.bFastLists);
	if (Active('3RingFixes_DSL'))
		DSLBox = Group.AddCheckbox('bFastDSLRows', "Fast Detailed Soldier List rows", "Each row skips work Detailed Soldier Lists repeats", class'TRF_Settings'.default.bFastDSLRows);

	Group = Page.AddGroup('MCM', "Mod Config Menu");
	TooltipBox = Group.AddCheckbox('bMCMTooltips', "Tooltip fix", "Setting tooltips show the first time a page opens and after a setting is re-enabled, wrap wider, and keep the text after a stray less-than sign. Applies the next time Mod Config Menu opens", class'TRF_Settings'.default.bMCMTooltips);

	Page.ShowSettings();
}

// Writes the class defaults, which Apply reads, then saves them: an instance SaveConfig writes the ini but is not known to update the defaults
function Save(MCM_API_SettingsPage Page)
{
	default.bClickFix = ClickBox.GetValue();
	default.bUltrawideView = ViewBox.GetValue();
	default.bGeoscapeIcons = GeoscapeBox.GetValue();
	default.bFastLists = ListsBox.GetValue();
	if (DSLBox != none)
		default.bFastDSLRows = DSLBox.GetValue();
	default.bMCMTooltips = TooltipBox.GetValue();
	default.bSaved = true;
	StaticSaveConfig();
	Apply();
	class'TRF_Settings'.static.ApplyView();
}

// Reset turns every fix off, as shipped
function Reset(MCM_API_SettingsPage Page)
{
	ClickBox.SetValue(false, true);
	ViewBox.SetValue(false, true);
	GeoscapeBox.SetValue(false, true);
	ListsBox.SetValue(false, true);
	if (DSLBox != none)
		DSLBox.SetValue(false, true);
	TooltipBox.SetValue(false, true);
}
