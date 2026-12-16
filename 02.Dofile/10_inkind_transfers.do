/*===========================================================================
Project:            WestBank FiscalSim
Author:             Madi Mangan and colleagues
Program Name:       10. inkind_transfers.do
---------------------------------------------------------------------------
Creation:           September 2026
Modification Date:  September 2026
Comments:           This module models inkind transfers in education and health in our standing fiscal microsimulation model. 
					- For both education and health, a user approach is adopted. 
===========================================================================*/

* Calculating inkind benefits for policy year
import excel using "$xls_tool", sheet(inkind)  first clear 
	destring _all, replace
	ds 
	foreach var in `r(varlist)' {
		global `var' = `var'[1]
	}

use "${data_presim}/${CCC}_FiscalSim_dem_inc_data.dta", clear
*decode exp_type, generate(exp_name)								// Madi : Is this code really needed? 


************************************************************************************/
noi dis as result " create weights and expenditure mappings   and estimate benefits to public education"
************************************************************************************	

	local levels prep basc seco tert

	foreach l of local levels {
		quietly sum ind_weight 	if edu_`l'_ri==1 & school_publ==1
		local users_`l' = r(sum)

	}

	local exp_prep  = $educ_exp_pre
	local exp_basc  = $educ_exp_prim
	local exp_seco  = $educ_exp_sec
	local exp_tert  = $educ_exp_tert + $educ_exp_post_sec


	foreach l of local levels {
		local unitcost = `exp_`l'' / `users_`l''
		gen educ_`l' =	${scale_factor}*`unitcost' * (edu_`l'_ri==1 & school_publ==1)
	}

	egen inkind_educ = rowtotal(educ_*)
	**** Checks 

	sum inkind_educ [aw=hh_weight]
	display r(sum)

	display $educ_exp_prim +  $educ_exp_sec + $educ_exp_post_sec + $educ_exp_tert

************************************************************************************/
noi dis as result " create health care inkind using a combined insurance approach"
************************************************************************************	
 

		gen med_out = med_ins == 1 // indicator of having insurance
		gen med_in = hospital_days if (med_ins == 1 ) // number of days in hospital
		
		global health_exp_in = $health_exp_in + $health_exp_out 

		foreach type in in out {
			
			su med_`type' [aw = ind_weight]
			global med_tot_`type' = r(sum)
			
			gen double health_`type' = med_`type' / ${med_tot_`type'} * ${health_exp_`type'} * ${scale_factor}
		}



		label variable health_in "In-hospital in-kind medical benefits"
		label variable health_out "Out-hospital in-kind medical benefits"
		
		label variable educ_prep "Primary in-kind education benefits"
		label variable educ_basc "Primary in-kind education benefits"
		label variable educ_seco "Secondary in-kind education benefits"
		label variable educ_tert "Tertiary in-kind education benefits"


	tempfile Transfers_InKind
	save `Transfers_InKind'


keep hh_id p_id ${health} ${education} hh_size

mvencode ${health} ${education}  , mv(0) override 

isid hh_id p_id
save "${data_int}/${CCC}_FiscalSim_inkind_transefrs_data.dta", replace

collapse (mean) hh_size (sum) ${health} ${education}, by(hh_id)

	foreach var in $health $education {
		*replace `var' = `var'/hh_size
	}

save "${data_int}/${CCC}_FiscalSim_inkind_transefrs_data_hh.dta", replace
