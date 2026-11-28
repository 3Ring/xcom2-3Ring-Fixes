class DSLFR_SoldierListItem extends UIPersonnel_SoldierListItemDetailed;
`include(DSLFastRows\Classes\DSLFastRowsDbg.uci)

var bool bLogged; // one log line per session, not per row (class default is shared via the CDO)

simulated function InitListItem(StateObjectReference initUnit)
{
	local DSLFR_SoldierListItem CDO;

	CDO = DSLFR_SoldierListItem(class'XComEngine'.static.GetClassDefaultObject(class'DSLFR_SoldierListItem'));
	if (!CDO.bLogged)
	{
		CDO.bLogged = true;
		`DSLFRDbg("DSLFR row class active");
	}
	super.InitListItem(initUnit);
}
