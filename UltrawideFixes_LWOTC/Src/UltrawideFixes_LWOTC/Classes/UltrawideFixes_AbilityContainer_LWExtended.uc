// LWOTC spawns UITacticalHUD_AbilityContainer_LWExtended itself, so UltrawideFixes' override of the base container misses it.
// Same hook, same tuple: see UltrawideFixes_AbilityContainer and UltrawideFixes_Hooks. LWExtended inherits ConfirmAbility unchanged.
class UltrawideFixes_AbilityContainer_LWExtended extends UITacticalHUD_AbilityContainer_LWExtended;

simulated public function bool ConfirmAbility(optional AvailableAction AvailableActionInfo)
{
	local XComLWTuple Tuple;

	Tuple = class'UltrawideFixes_Hooks'.static.FireConfirmAbility(self, AvailableActionInfo);
	if (Tuple.Data[0].b)
		return Tuple.Data[4].b;
	return super.ConfirmAbility(AvailableActionInfo);
}
