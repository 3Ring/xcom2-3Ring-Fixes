// Replaces UITacticalHUD_AbilityContainer (config ModClassOverrides) to give other mods OverrideConfirmAbility, see TRF_Hooks.
// ConfirmAbility is where the shot HUD fire button, ability icons, info panel, Enter/Space and mouse confirm, number keys and the direct-target routes end up.
class TRF_AbilityContainer extends UITacticalHUD_AbilityContainer;

simulated public function bool ConfirmAbility(optional AvailableAction AvailableActionInfo)
{
	local XComLWTuple Tuple;

	Tuple = class'TRF_Hooks'.static.FireConfirmAbility(self, AvailableActionInfo);
	if (Tuple.Data[0].b)
		return Tuple.Data[4].b;
	return super.ConfirmAbility(AvailableActionInfo);
}
