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
		merge m:1 sector using "${data_presim}/${CCC}_FiscalSim_VAT_ind_eff_PY.dta", nogen assert(match using) keep(match)
















************************************************************************************/
noi dis as result " 1. Direct Effects of Custom Duties                     "
************************************************************************************

use "${data_presim}/${CCC}_FiscalSim_exp_data_SY.dta", clear 
		merge m:1 exp_type using "${data_presim}/${CCC}_FiscalSim_ind_rates.dta", nogen assert(match using) keep(match) 
		
		gen custom_dir = 0
			 	
			replace custom_dir = custom*
		





*Calculating indirect taxes for policy year
* merge with the survey data
use "${data_presim}/${CCC}_FiscalSim_exp_data_SY.dta", clear 
*isid hh_id exp_type exp_form
foreach var in electr fuel water {
	merge m:1 hh_id exp_type /*exp_form*/ using "${data_presim}/${CCC}_FiscalSim_`var'_data.dta", nogen update replace assert(1 3 5)
}


merge m:1 exp_type using "${data_presim}/${CCC}_FiscalSim_ind_rates.dta", nogen assert(match using) keep(match) 

merge m:1 sector using "${data_presim}/${CCC}_FiscalSim_VAT_ind_eff_PY.dta", nogen assert(match using) keep(match)
 

/*
*replace exp_net_PY = 100
*keep if (exp_type =="1112102" | exp_type == "1113101") & hh_id == 3
replace VAT_ind_eff_PY = 0 
replace bread_sub_ind_eff_PY = 0
*/

global var_list 
foreach var in $indirect_list {
    global var_list ${var_list} `var'_dir `var'_ind
}
 
		replace VAT_rate_PY = exp_form * VAT_rate_PY
		replace custom		= custom*exp_form


foreach var in $indirect_list {
	gen exp_gross_PY = exp_net_SY * (1 - `var'_rate_PY) * (1 - `var'_ind_eff_PY)
	gen `var' = exp_net_SY - exp_gross_PY
	 
	* if we would like to separate the direct and indirect effect this can be done:
	gen `var'_dir = exp_net_SY  * `var'_rate_SY
	gen  `var'_ind = `var' - `var'_dir // the direct and indirect effects are rather cumulative than additive, but for simplicity we can assume the additivity
drop exp_net_SY
rename exp_gross_PY exp_net_PY	
}

	if $SY_consistency_check == 1 { 
		rename exp_net_PY exp_gross_PY
		merge 1:1 hh_id exp_type exp_form using "${data_presim}/${CCC}_FiscalSim_exp_data_SY.dta", nogen assert(match using) keep(match) keepusing(exp_net_SY exp_gross_SY) // MM: return to assert(match) 
		*drop exp_net_PY
		merge 1:1 hh_id exp_type exp_form using "${data_int}/${CCC}_FiscalSim_exp_data_PY.dta", nogen assert(match match_con) keepusing(exp_net_PY) update replace
		// we check that gross expenditures for SY and PY are indentical for baseline with income-expenditure adjustment:
		assert abs(exp_gross_PY - exp_gross_SY * exp_net_PY / exp_net_SY) < 10 ^ (-3) if exp_net_SY !=0 & electr_sub == 0 //& water_sub == 0 & sewage_sub == 0
		assert exp_gross_PY == exp_gross_SY if exp_net_SY == 0
	}

gen subs = 0 
foreach var in $indirect_taxes $indirect_subsidies {
	replace `var' = `var' / hh_size // to match ind-level data
}	
	
isid hh_id exp_type exp_form
collapse (sum) /*total_exp = exp_net_PY*/ $indirect_taxes $indirect_subsidies, by(hh_id)
isid hh_id


foreach var in $indirect_taxes {
    assert round(`var', 0.001) <= 0 // they could be marginally positive due to rounding error
	replace `var' = 0 if `var' > 0
}


*/
*===============================================================================
*===============================================================================
/*
label variable excise_dir "Excise tax (direct effect) (pc)"
label variable excise_ind "Excise tax (indirect effect) (pc)"
label variable VAT_dir "Value added tax (direct effect) (pc)"
label variable VAT_ind "Value added tax (indirect effect) (pc)"
label variable gas_sub_dir "Gas subsidy (direct effect) (pc)"
label variable gas_sub_ind "Gas subsidy (indirect effect) (pc)"
label variable diesel_sub_dir "Diesel subsidy (direct effect) (pc)"
label variable diesel_sub_ind "Diesel subsidy (indirect effect) (pc)"
label variable custom_dir "Custom Duty - Tobacco Product (direct effect) (pc)"
label variable custom_ind "Custom Duty - Tobacco Product (indirect effect) (pc)"
label variable water_sub "Water subsidy (direct effect) (pc)"
label variable sewage_sub "Sewage subsidy (direct effect) (pc)"
label variable electr_sub "Electricity subsidy (direct effect) (pc)"
*/


isid hh_id 
sort hh_id 

keep hh_id $indirect_taxes $indirect_subsidies
mvencode $indirect_taxes $indirect_subsidies, mv(0) override 

save "${data_int}/${CCC}_FiscalSim_indirect_taxes_subs_data.dta", replace

timer off ${t}
global t = ${t} + 1