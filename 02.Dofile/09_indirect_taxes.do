/*===========================================================================
Project:            WestBank FiscalSim
Author:             Madi Mangan
Program Name:       09. indirect_taxes.do
---------------------------------------------------------------------------
Creation:           September 2026
Modification Date:  September 2026
Comments:           
===========================================================================*/

timer on ${t}


use "${data_presim}/${CCC}_FiscalSim_exp_data_SY.dta", clear 

		merge m:1 exp_type using "${data_presim}/${CCC}_FiscalSim_ind_rates.dta", nogen assert(match using) keep(match) 
		foreach var in $indirect_list {
			merge m:1 sector using "${data_presim}/${CCC}_FiscalSim_`var'_ind_eff_PY.dta", nogen assert(match using) keep(match)
		} 
		
		
		
		global var_list 
		foreach var in $indirect_list {
			global var_list ${var_list} `var'_dir `var'_ind
		}
	 
		replace VAT_rate_PY = exp_form * VAT_rate_PY
		replace VAT_exempt_PY = 0 if VAT_exempt_PY ==1
		replace VAT_exempt_SY = 0 if VAT_exempt_SY ==1
		replace custom_rate_PY = exp_form * custom_rate_PY


	foreach var in $indirect_list {
		gen exp_gross_PY = exp_net_`YY' * (1 - `var'_rate_PY) * (1 - `var'_ind_eff_PY)
		gen `var' = exp_net_`YY' - exp_gross_PY
		 
		* if we would like to separate the direct and indirect effect this can be done:
		gen `var'_dir = exp_net_`YY'  * `var'_rate_PY
		gen  `var'_ind = `var' - `var'_dir // the direct and indirect effects are rather cumulative than additive, but for simplicity we can assume the additivity
	drop exp_net_`YY'
	rename exp_gross_PY exp_net_PY	
	}		
		

************************************************************************************ Add in Subsidy data

	merge m:1 hh_id exp_type using  "${data_int}/${CCC}_all_subsides_data.dta", nogen update replace assert(1 3 5)
	
	
	if $SY_consistency_check == 1 { 
		rename exp_net_PY exp_gross_PY
		merge 1:1 hh_id exp_type exp_form using "${data_presim}/${CCC}_FiscalSim_exp_data_SY.dta", nogen assert(match using) keep(match) keepusing(exp_net_SY exp_gross_SY) // MM: return to assert(match) 
		*drop exp_net_PY
		merge 1:1 hh_id exp_type exp_form using "${data_int}/${CCC}_FiscalSim_exp_data_PY.dta", nogen assert(match match_con) keepusing(exp_net_PY) update replace
		// we check that gross expenditures for SY and PY are indetical for baseline with income-expenditure adjustment:
		assert abs(exp_gross_PY - exp_gross_SY * exp_net_PY / exp_net_SY) < 10 ^ (-3) if exp_net_SY !=0 & electr_sub == 0 //& water_sub == 0 & sewage_sub == 0
		assert exp_gross_PY == exp_gross_SY if exp_net_SY == 0
	}	

	
************************************************************************************/
noi dis as result "  Convert all indirect taxes and subsidies to per capita                      "
************************************************************************************

merge m:m hh_id using  "${data_presim}/${CCC}_FiscalSim_dem_inc_data.dta", nogen keepusing(hh_size)	
	gen subs = 0 
	
ren (subsidy_elec_direct subsidy_water_direct subsidy_fuel_direct subsidy_elec_indirect subsidy_water_indirect subsidy_fuel_indirect) (sub_elec_dir sub_water_dir sub_fuel_dir sub_elec_ind sub_water_ind sub_fuel_ind)	
	
	foreach var in $indirect_taxes $indirect_subsidies {
		replace `var' = `var' / hh_size // to match ind-level data
	}	
			
	
	isid hh_id exp_type exp_form
	collapse (sum)  $indirect_taxes $indirect_subsidies, by(hh_id)
	isid hh_id

	
	foreach var in $indirect_taxes {
		assert round(`var', 0.001) <= 0 // they could be marginally positive due to rounding error
		replace `var' = 0 if `var' > 0
	}

	
	
************************************************************************************/
noi dis as result "  General agreage variable sofr indirect taxes.                       "
************************************************************************************	

		egen vat = rowtotal(VAT_dir VAT_ind)
		egen custom = rowtotal(custom_dir custom_ind)
		egen excise = rowtotal(excise_dir excise_ind)
		
		egen subsidy_water = rowtotal(sub_water_dir sub_water_ind)
		egen subsidy_elect = rowtotal(sub_elec_dir sub_elec_ind)
		egen subsidy_fuel  =  rowtotal(sub_fuel_dir sub_fuel_ind)

	
		
************************************************************************************/
noi dis as result "  Save output to intermediate data folder or in tempfiles.            "
************************************************************************************	

isid hh_id 
sort hh_id 

keep hh_id $indirect_taxes $indirect_subsidies vat custom excise subsidy_water subsidy_elect subsidy_fuel
mvencode $indirect_taxes $indirect_subsidies vat custom excise subsidy_water subsidy_elect subsidy_fuel, mv(0) override 

save "${data_int}/${CCC}_FiscalSim_indirect_taxes_subs_data.dta", replace


collapse (sum) $indirect_taxes $indirect_subsidies vat custom excise subsidy_water subsidy_elect subsidy_fuel, by(hh_id)
save "${data_int}/${CCC}_FiscalSim_indirect_taxes_subs_data_hh.dta", replace

timer off ${t}
global t = ${t} + 1


/*
************************************************************************************
noi dis as result " 1. Direct Effects of Custom Duties                     "
************************************************************************************

isid hh_id 
sort hh_id 

keep hh_id $indirect_taxes $indirect_subsidies
mvencode $indirect_taxes $indirect_subsidies, mv(0) override 

save "${data_int}/${CCC}_FiscalSim_indirect_taxes_subs_data.dta", replace

timer off ${t}
global t = ${t} + 1