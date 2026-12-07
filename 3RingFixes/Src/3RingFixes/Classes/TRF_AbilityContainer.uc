// Hooked at ConfirmAbility because the shot HUD fire button, ability icons, info panel, Enter/Space and mouse confirm, number keys and the direct-target routes all end up there.
class TRF_AbilityContainer extends UITacticalHUD_AbilityContainer;

simulated public function bool ConfirmAbility(optional AvailableAction AvailableActionInfo)
{
	local XComLWTuple Tuple;

	Tuple = class'TRF_Hooks'.static.FireConfirmAbility(self, AvailableActionInfo);
	if (Tuple.Data[0].b)
	{
		return Tuple.Data[4].b;
	}
	return super.ConfirmAbility(AvailableActionInfo);
}
