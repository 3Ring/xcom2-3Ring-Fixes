// Replaces UITacticalHUD_AbilityContainer (config ModClassOverrides) to give other mods OverrideConfirmAbility, see UltrawideFixes_Hooks.
// ConfirmAbility is where the shot HUD fire button, ability icons, info panel, Enter/Space and mouse confirm, number keys and the direct-target routes end up.
class UltrawideFixes_AbilityContainer extends UITacticalHUD_AbilityContainer;

simulated public function bool ConfirmAbility(optional AvailableAction AvailableActionInfo)
{
	local XComLWTuple Tuple;

	Tuple = class'UltrawideFixes_Hooks'.static.FireConfirmAbility(self, AvailableActionInfo);
	if (Tuple.Data[0].b)
		return Tuple.Data[4].b;
	return super.ConfirmAbility(AvailableActionInfo);
}
