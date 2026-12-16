/*===========================================================================
Project:            WestBank FiscalSim
Author:             Madi Mangan
Program Name:       08. Subsidies.do
---------------------------------------------------------------------------
Creation:           September 2026
Modification Date:  September 2026
Comments:           
===========================================================================*/


************************************************************************************/
noi dis as result " 1. Direct Effects of Electricity Subsidies                     "
************************************************************************************

use "${data_presim}/${CCC}_FiscalSim_electr_data.dta", clear

*Define tranches for subsidies electr_exp_SY is monthly so intervals should also be bimonthly 

	forval i=1/7{
		gen tranche`i'_tool=. 
	}
	
	foreach payment in  0 1 {	
		
	if "`payment'"=="1" local tpay "prepaid"			// Prepaid
	else if "`payment'"=="0" local tpay "postpaid"		// Postpaid


			local i=0
			global MaxT0_`tpay' 0 //This "tranche 0" is helpful for the next loops
			foreach tranch in ${tholdsElec`tpay'}{
				local j = `i'+1
				replace tranche`j'_tool=${Max`tranch'_`tpay'}-${MaxT`i'_`tpay'} if electr_exp_SY>=${Max`tranch'_`tpay'} & prepaid==`payment'
				replace tranche`j'_tool=electr_exp_SY-${MaxT`i'_`tpay'} if electr_exp_SY<${Max`tranch'_`tpay'} & electr_exp_SY>${MaxT`i'_`tpay'} & prepaid==`payment'
				local ++i
				dis "`pui' households, prepaid=`payment', tranche `i'"
			}
		}

	forval i=1/7{
		replace tranche`i'_tool=0 if tranche`i'_tool==. & prepaid!=.	
	}

		gen tranche_elec_max = .
		forval i=1/7{
			local l = 8-`i'
			replace tranche_elec_max = `l' if tranche`l'_tool!=0 & tranche`l'_tool !=. & tranche_elec_max==.
			gen subsidy`i'=.
		}
		replace tranche_elec_max = 1 if tranche1_tool !=. & tranche_elec_max==.

		if $incBlockTar == 1 {
			foreach payment in  0 1 {	
				if "`payment'"=="1" local tpay "prepaid"			// Prepaid
				else if "`payment'"=="0" local tpay "postpaid"		// Postpaid
						local i=1
						foreach tranch in ${tholdsElec`tpay'}{
							replace subsidy`i'=${subsidy`tranch'_`tpay'}*tranche`i'_tool if prepaid==`payment'
							local ++i
						}
					}
				}

if $incBlockTar == 0 {
	foreach payment in  0 1 {	
		if "`payment'"=="1" local tpay "prepaid"			// Prepaid
		else if "`payment'"=="0" local tpay "postpaid"		// Postpaid
				levelsof tranche_elec_max if prepaid==`payment', local(tranches)
				foreach tranch of local tranches {
					dis ${subsidyT`tranch'_`tpay'}
					replace subsidy1=${subsidyT`tranch'_`tpay'}*electr_exp_SY  if prepaid==`payment' & tranche_elec_max==`tranch'
				}
			}
		}

egen subsidy_elec_direct=rowtotal(subsidy*)


*Tranches are bimonthly therefore subsidy is bimonthly. Here we convert to annual values everything 
		foreach v of varlist subsidy* {
			replace `v'=12*`v'
		}

		forval i=1/7{
			sum tranche`i'_tool
			if `r(mean)'==0{
				drop tranche`i'_tool
			}
			sum subsidy`i'
			if `r(N)'==0{
				drop subsidy`i'
			}
		}

compress
tempfile Elec_subsidies_direct_hhid
save `Elec_subsidies_direct_hhid'


************************************************************************************/
noi dis as result " 2. Indirect effects of Electricity Subsidies                        "
************************************************************************************

*use "$data_presim/${CCC}_IO_matrix.dta", clear
import excel using "$xls_tool", sheet(IO) first clear 
	
	*Define fixed sectors 
	local thefixed 3 4 6 // What sectors are this? 

	gen fixed=0
	foreach var of local thefixed {
		replace fixed=1  if  sector==`var'
	}
	
	*Shock
	gen shock=$subsidy_shock_elec if sector==14
	replace shock=0  if shock==.

	*Indirect effects 
	des sect_*, varlist 
	local list "`r(varlist)'"
	costpush `list', fixed(fixed) priceshock(shock) genptot(elec_tot_shock) genpind(elec_ind_shock) fix
	keep sector elec_ind_shock elec_tot_shock
	
tempfile io_ind_elec
save `io_ind_elec', replace


********************************************************************************** Fuel subsidies **********************************************************************************

/**********************************************************************************/
noi dis as result " 3. Direct Effects of Fuel Subsidies                       "
/**********************************************************************************/

use "${data_presim}/${CCC}_FiscalSim_fuel_data.dta", clear

*Compute subsidy receive for each tranche of consumption 

		foreach pdto in gasoline diesel kerosene {
			gen sub_`pdto'	= .
			replace sub_`pdto'= (${mp_`pdto'}-${sp_`pdto'})*q_`pdto' 		
		}

		egen subsidy_fuel_direct=rowtotal(sub_gasoline sub_diesel sub_kerosene)  

tempfile fuel_dir_sub_hhid
save `fuel_dir_sub_hhid'


************************************************************************************
noi dis as result " 4. Indirect Effects of Fuel Subsidies                        "
************************************************************************************
	
// load IO
*use "$data_presim/${CCC}_IO_matrix.dta", clear
import excel using "$xls_tool", sheet(IO) first clear 

		
		
		global pricePetr = $sp_diesel_SY*$weightdiesel + $sp_gasoline_SY*$weightgasoline + $sp_kerosene_SY*$weightkerosene
		disp $pricePetr

		global excsPetr = $excsdiesel*$weightdiesel + $excsgasoline*$weightgasoline
		disp $excsPetr
		
		
		g shock = 0 // 
		replace shock = ((($pricePetr+$excsPetr)/$pricePetr)-1) if sector == 4 //gasoline

		tab shock //-0.31

			
		// Fixed 
		gen fixed=1 if inlist(sector,3,4,6) //
		replace fixed=0 if fixed==.
			

		// Cost push 
		des sect_*, varlist 
		local list "`r(varlist)'"
		costpush `list', fixed(fixed) price(shock) genptot(fuel_tot_shock) genpind(fuel_ind_shock) fix

tempfile fuel_ind_sim_Sector
save `fuel_ind_sim_Sector', replace 

		********************************************************************************** water subsidies *********************************************************************************

/**********************************************************************************/
noi dis as result " 5. Direct effects of Water subsidies                                  "
/**********************************************************************************/


use "${data_presim}/${CCC}_FiscalSim_water_data.dta", clear

*Define tranches for subsidies consumption_electricite is bimonthly so intervals should also be bimonthly 

		forval i=1/5{
			gen tranche`i'_tool_water=. //(AGV) The user can use up to 7 tranches in the tool, but certainly most of them will not be used
		}
		
	local i=0
		global MaxT0_water 0 //This "tranche 0" is helpful for the next loops
		foreach tranch in $typeswaterwater {
			local j = `i'+1
			replace tranche`j'_tool_water=${Max`tranch'_water}-${MaxT`i'_water} if water_quantity>=${Max`tranch'_water}
			replace tranche`j'_tool_water=water_quantity-${MaxT`i'_water} if water_quantity<${Max`tranch'_water} & water_quantity>${MaxT`i'_water}
			local ++i
			dis "Water consumption, tranche `i'"
		}

		forval i=1/5{
			replace tranche`i'_tool_water=0 if tranche`i'_tool_water==.
		}

	gen tranche_water_max = .
		forval i=1/5{
			local l = 6-`i'
			replace tranche_water_max = `l' if tranche`l'_tool_water!=0 & tranche`l'_tool_water !=. & tranche_water_max==.
			gen subsidy`i'=.
		}
	replace tranche_water_max = 1 if tranche1_tool_water !=. & tranche_water_max==.

		local i=1
		foreach tranch in $typeswaterwater {
			replace subsidy`i'=${subsidy`tranch'_water}*tranche`i'_tool_water
			local ++i
		}

	egen subsidy_water_direct=rowtotal(subsidy*)

*Tranches are bimonthly therefore subsidy is bimonthly. Here we convert to annual values everything 
		foreach v of varlist subsidy* {
			replace `v'=12*`v'
		}

		forval i=1/5{
			sum tranche`i'_tool_water
			if `r(mean)'==0{
				drop tranche`i'_tool_water
			}
			sum subsidy`i'
			if `r(N)'==0{
				drop subsidy`i'
			}
		}

tempfile Water_subsidies_direct_hhid
save `Water_subsidies_direct_hhid'
	

************************************************************************************
noi dis as result " 6. Indirect effects of Water subsidies                                 "
************************************************************************************


import excel using "$xls_tool", sheet(IO) first clear 
	
	*Define fixed sectors 
	local thefixed 3 4 6 7 8 // 

	gen fixed=0
	foreach var of local thefixed {
		replace fixed=1  if  sector==`var'
	}
	
	*Shock
	gen shock=$subsidy_shock_eau if sector==15
	replace shock=0  if shock==.

	*Indirect effects 
	des sect_*, varlist 
	local list "`r(varlist)'"
	costpush `list', fixed(fixed) priceshock(shock) genptot(water_tot_shock) genpind(water_ind_shock) fix
	
	keep sector water_ind_shock water_tot_shock
	
tempfile io_ind_water
save `io_ind_water', replace


************************************************************************************
noi dis as result " 7. Merge all subsidies results"
************************************************************************************	

use "${data_presim}/${CCC}_FiscalSim_exp_data_SY.dta", clear 

		merge m:1 sector using `io_ind_elec', nogen assert(using matched) keep(matched)
		merge m:1 sector using `io_ind_water', nogen assert(using matched) keep(matched)
		merge m:1 sector using `fuel_ind_sim_Sector', nogen assert(using matched) keep(matched)
		
		merge 1:1 hh_id exp_type using `Elec_subsidies_direct_hhid', nogen // assert(using matched) keep(matched)
		merge 1:1 hh_id exp_type using `Water_subsidies_direct_hhid' , nogen 
		merge 1:1 hh_id exp_type using `fuel_dir_sub_hhid' , nogen
		
		
		gen subsidy_elec_indirect = exp_net_SY * elec_ind_shock 
		gen subsidy_water_indirect  = exp_net_SY * water_ind_shock
		gen subsidy_fuel_indirect  = exp_net_SY * fuel_ind_shock
		
		cap gen double sub_agri = 0
		
		
	drop sect_*	
compress
tempfile all_subsidies
save 	 `all_subsidies'

save "${data_int}/${CCC}_all_subsides_data.dta", replace 
			

