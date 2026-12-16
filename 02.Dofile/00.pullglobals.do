
	local YY ${YY} 
**# 1. Import rates (for direct effect)
*----------------------------------------------------------------------------------
	import excel using "$xls_tool", sheet(exp_data) first clear 

	keep exp_type exp_name sector VAT_exempt_SY VAT_rate_SY VAT_rate_PY VAT_exempt_PY custom_rate* excise_rate*  // just for safty for now. 

	isid exp_type
	ds exp_type	exp_name* sector, not
	global rate_list `r(varlist)'
	mvencode ${rate_list}, mv(0) override
	foreach var in $indirect_list {
		replace `var'_rate_`YY' = 0 if mi(`var'_rate_`YY')
		if "`var'" == "gas_sub" | "`var'" == "diesel_sub"  { // keep subsidies as positive values
			continue
		} 
		replace `var'_rate_`YY' = - `var'_rate_`YY' 
	}
	
	
	
	
	
	
/*-------------------------------------------------------/
	2. Parameters
/-------------------------------------------------------*/
/*
		*------ Settings
		import excel "$xls_tool", sheet(para_glo) first clear

		keep  globalname globalvalue_${YY}

		isid globalname

		levelsof globalname, local(params)
		foreach z of local params {
			levelsof globalvalue if globalname == "`z'", local(val)
			global `z' `val'
		}
	

*/
* Transfers
	import excel using "$xls_tool", sheet(transfers)  first clear //PIT
		ds 
		foreach var in `r(varlist)' {
			global `var' = `var'[1]	
		}
	
	
********* Fuels

	import excel using "$xls_tool", sheet(sub_fuel) first clear
		levelsof fuels, local(fuels)
		global typesFuels "`fuels'"
		foreach z of local fuels {
			levelsof market_price  if fuels=="`z'" , local(Mp`z')
			global mp_`z' `Mp`z''
			levelsof subsidized_price  if fuels=="`z'" , local(sub`z')
			global sp_`z' `sub`z''
			levelsof subsidy_perc  if fuels=="`z'" , local(sr`z')
			global sr_`z' `sr`z''
			levelsof initial_price  if fuels=="`z'" , local(ip`z')
			global ip_`z' `ip`z''
			levelsof pond_men_  if fuels=="`z'" , local(pmen`z')
			global pond_men_`z' `pmen`z''
			levelsof excs if fuels=="`z'" , local(excs`z')
			global excs`z' `excs`z''
			levelsof weight if fuels=="`z'" , local(weight`z')
			global weight`z' `weight`z''
			levelsof pond_ent_gasol  if fuels=="`z'" , local(pent1`z')
			if "`pent1`z''" !=""{
				global pond_ent_gasol`z' `pent1`z''
			}
			levelsof pond_ent_diesel  if fuels=="`z'" , local(pent2`z')
			if "`pent2`z''" !=""{
				global pond_ent_diesel`z' `pent2`z''
			}

		}

		
******** Water		
		import excel using "$xls_tool", sheet(sub_water) first clear
		
		levelsof Autresname, local(params)
		foreach z of local params {
			levelsof Autresvalue  if Autresname=="`z'", local(val)
			global `z' `val'
		}
		
		drop if Tariff==.
		
		*gen namevar = Threshold+"_"+Type
		tempfile water_raw_dta
		save `water_raw_dta', replace 

		levelsof Type, local(types)
		global typeswater "`types'"
		foreach t of local types {
			levelsof Threshold if Type=="`t'", local(tholds)
			global typeswater`t' "`tholds'"
			foreach z of local tholds {
				levelsof Max  if Threshold=="`z'" & Type=="`t'", local(Max`z')
				global Max`z'_`t' `Max`z''
				levelsof subsidy  if Threshold=="`z'" & Type=="`t'", local(subsidy`z') 
				global subsidy`z'_`t' `subsidy`z''
				levelsof Tariff  if Threshold=="`z'" & Type=="`t'", local(Tariff`z') 
				global Tariff`z'_`t' `Tariff`z''
			}
		}
		
		
		
******* Electricity		

		import excel using "$xls_tool", sheet(sub_elect) first clear
		
		levelsof Autresname, local(params)
		foreach z of local params {
			levelsof Autresvalue  if Autresname=="`z'", local(val)
			global `z' `val'
		}
		
		drop if Tariff=="."
		
		*gen namevar = Threshold+"_"+Type
		tempfile electricite_raw_dta
		save `electricite_raw_dta', replace 

		levelsof Type, local(types)
		global typesElec "`types'"
		foreach t of local types {
			levelsof Threshold if Type=="`t'", local(tholds)
			global tholdsElec`t' "`tholds'"
			foreach z of local tholds {
				levelsof Max  if Threshold=="`z'" & Type=="`t'", local(Max`z')
				global Max`z'_`t' `Max`z''
				levelsof subsidy  if Threshold=="`z'" & Type=="`t'", local(subsidy`z') 
				global subsidy`z'_`t' `subsidy`z''
				levelsof Tariff  if Threshold=="`z'" & Type=="`t'", local(Tariff`z') 
				global Tariff`z'_`t' `Tariff`z''
			}
		}
		
		
		
*******	* Import parameters inkind benefits for policy year
import excel using "$xls_tool", sheet(inkind)  first clear 
	destring _all, replace
	ds 
	foreach var in `r(varlist)' {
		global `var' = `var'[1]
	}	