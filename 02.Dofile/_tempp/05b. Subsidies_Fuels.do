/********************************************************************************
* Program: Subsidies Fuels
* Date: October 2026
* Version: 1.0
* Revision: 16/10/26 		By: Madi
Modified: We should create the following files from presim:
			- 06_fuels: hhid(id) q_gasoline(annual) q_diesel(annual) q_kerosene(annual) q_butane(annual)
			- IO_Matrix: sector(id) sect_1-sect_n fixed(0/1) gasoline_sec(0/1 or 0/share) kerosene_sec(0/1 or 0/share) butane_sec(0/1 or 0/share) diesel_sec(0/1 or 0/share)
		Outputs:
			- `fuel_dir_sub_hhid'
			- `io_ind_fuels'
*********************************************************************************/

**********************************************************************************
noi dis as result " 3. Direct effect of fuel subsidies                          "
**********************************************************************************
use "${data_presim}/${CCC}_FiscalSim_fuel_data.dta", clear

foreach fuelprod in q_butane q_kerosene q_gasoline q_diesel q_pirogue q_super {
	cap gen `fuelprod' = 0
}

*Compute subsidy receive for each tranche of consumption 

foreach fuelprod in butane kerosene gasoline diesel pirogue super {	
	gen double subf_`fuelprod'	= 0
	if "${P4_2_`fuelprod'_mp}" != "" {
		replace subf_`fuelprod'= (${P4_2_`fuelprod'_mp}-${P4_2_`fuelprod'_sp})*q_`fuelprod' 
	}
}

egen double subsidy_fuel_direct=rowtotal(subf_*)

keep hh_id subsidy_fuel_direct subf_butane subf_kerosene subf_gasoline subf_diesel subf_pirogue subf_super exp_type


tempfile fuel_dir_sub_hhid
save `fuel_dir_sub_hhid'



************************************************************************************
noi dis as result " 4. Indirect effects of Fuel subsidies                         "
************************************************************************************

// load IO
import excel using "$xls_tool", sheet(IO) first clear 
	
	*Define fixed sectors 
	local thefixed 3 4 6 // What sectors are this?  this can definitely be softcoded. 

	gen fixed=0
	foreach var of local thefixed {
		replace fixed=1  if  sector==`var'
	}

*Shock
foreach fuelprod in butane kerosene gasoline diesel pirogue super {	
	gen double shock_`fuelprod'	= 0
	if "${P4_2_`fuelprod'_mp}" != "" {
		replace shock_`fuelprod'= (${P4_2_`fuelprod'_mp}-${P4_2_`fuelprod'_sp})/${P4_2_`fuelprod'_mp}
	}
	replace shock_`fuelprod' = 0 if shock_`fuelprod'==.
	*replace shock_`fuelprod' = shock_`fuelprod' * `fuelprod'_sec
}
egen double shock=rowtotal(shock_*)

des sect_*, varlist 
local list "`r(varlist)'"

// Cost push 
costpush `list', fixed(fixed) price(shock) genptot(fuel_tot_shock) genpind(fuel_ind_shock) fix
	
keep sector fuel_ind_shock fuel_tot_shock 

tempfile io_ind_fuels
save `io_ind_fuels', replace
