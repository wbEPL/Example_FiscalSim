timer on ${t}
set more off

**************************************************************************
**************************************************************************

**# Calculating the net expenditures for the survey year

**************************************************************************
**************************************************************************
local YY ${YY} 

**# Import rates (for direct effect)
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
	replace `var'_rate_PY = - `var'_rate_PY 
	replace `var'_rate_SY = - `var'_rate_SY
}

save "${data_presim}/${CCC}_FiscalSim_ind_rates.dta", replace

* Convert to sector level weights
*----------------------------------------------------------------------------------
merge 1:1 exp_type using "${data_presim}/${CCC}_FiscalSim_exp_shares_data.dta", nogen /*assert(match master)*/ keep(match)
isid exp_type 
drop if sector == 0 | mi(sector)
collapse (mean) ${rate_list} [aw = exp_share], by(sector) // implicit assumption is that the production structure is indentical to consumption structure
tempfile sect_rates
save `sect_rates'

**# Calculate indirect effect:
*----------------------------------------------------------------------------------
foreach var in $indirect_list {
		import excel using "$xls_tool", sheet(IO) first clear 	
		cap gen price_change = 0
		isid sector
		keep sector sect_* price_change
		merge 1:1 sector using `sect_rates', nogen assert(master match) 
		mvencode sect_* price_change ${rate_list}, mv(0) override
		gen dp = `var'_rate_`YY' 
		
		gen fixed = 0 	// Assumption: there are no sectors with price control
		
	*++++++++++++++++++++++++++++++++++++
		gen VAT_exempt_sect_`YY' = (VAT_exempt_`YY' > 0) 
		
		if "`var'" == "VAT" {
			gen cp = 1 - fixed
			gen vatable = cp - VAT_exempt_sect_`YY'
			vatpush sect_* , exempt(VAT_exempt_sect_`YY') costpush(cp) shock(dp) vatable(vatable) gen(`var'_ind_eff_`YY')
		}
		
		else { 
		gen fixed_costpush = (dp != 0)
			assert dp == 0 if fixed_costpush == 0
			
		costpush sect_*, fixed(fixed_costpush) price(dp) genptot(`var'_tot_eff_`YY') genpind(`var'_ind_eff_`YY') fix
		}
		*++++++++++++++++++++++++++++++++++++
		
		keep sector `var'_ind_eff_`YY'
		isid sector
		save "${data_presim}/${CCC}_FiscalSim_`var'_ind_eff_`YY'.dta", replace
	}

*if "`YY'" == "SY" {
 
	 * merge with the survey data
	use "${data_presim}/${CCC}_FiscalSim_gross_exp_data_SY.dta", replace
	assert !mi(exp_value)
	rename exp_value exp_gross_SY

	merge m:1 exp_type using "${data_presim}/${CCC}_FiscalSim_ind_rates.dta" , nogen assert(match using) keep(match)
		assert !mi(sector)

	foreach var in $indirect_list {
		merge m:1 sector using "${data_presim}/${CCC}_FiscalSim_`var'_ind_eff_SY.dta", nogen assert(match using) keep(master match) 
	}	
	gen exp_net_SY = exp_gross_SY
	replace VAT_rate_SY = exp_form * VAT_rate_SY
	
/*	
	foreach var in $indirect_list {
    gen test_denom_`var' = (1 - `var'_rate_SY) * (1 - `var'_ind_eff_SY)

    su test_denom_`var', detail

    count if test_denom_`var' <= 0
	}
*/	
	foreach var in $indirect_list {

    count if (1-`var'_rate_SY)<=0
    count if (1-`var'_ind_eff_SY)<=0

	}
	
	foreach var in $indirect_list {
		assert (1 - `var'_rate_SY) > 0 if !mi(`var'_rate_SY)
		assert (1 - `var'_ind_eff_SY) > 0 if !mi(`var'_ind_eff_SY)
		replace exp_net_SY = exp_net_SY  / (1 - `var'_rate_SY) / (1 - `var'_ind_eff_SY)
		recode exp_net_SY (.=0)
		disp "`var'"
		assert !mi(exp_net_SY)
		
	}

	assert !mi(exp_net_SY)
	isid hh_id exp_type exp_form
	keep hh_id exp_type sector exp_form exp_net_SY exp_gross_SY 
	*save "${data}/proc/${CCC}_FiscalSim_exp_data_SY.dta", replace
	*tempfile ${CCC}_FiscalSim_exp_data_SY
	*save `${CCC}_FiscalSim_exp_data_SY'
save "${data_presim}/${CCC}_FiscalSim_exp_data_SY.dta", replace
	
*****Electricity subsidy
* Imputing electricity consumption based on a block tariff structure
* we assume that the industrial consumers pay full electricity tariff, that is why there is no indirect effect.

keep if exp_type == 2903 // electricity expenditures

* electricity expenditures are not subject to VAT (in our example, it might be different in your country), so we can use any of the net/gross expenditures to impute the electricity consumption
gen electr_exp = exp_net_SY / 12 // convert annual expenditures to monthly (norms are in monthly terms)
keep hh_id electr_exp exp_type

* Block tariff are similar to progresisve tax system. Here we restore the natural quantity in kWh from the expenditures in monetary terms

gen electr_cons = 0

* tariff by blocks
global electr_tariff_0 = 0
global electr_tariff_1 = 0.4580
global electr_tariff_2 = 0.4938
global electr_tariff_3 = 0.5638
global electr_tariff_4 = 0.6089 
global electr_tariff_5 = 0.6731

* electric cutoffs are defined in terms of quatity (kWh)
global electr_cutoff_0 = 0
global electr_cutoff_1 = 160
global electr_cutoff_2 = 250
global electr_cutoff_3 = 400
global electr_cutoff_4 = 600
global electr_cutoff_5 = 10 ^ 6 // very large number

local lower = 0
local upper = 0

forvalues i = 1 / 4 {
	local j = `i' - 1
	
	local lower = `upper' // this threshold are defined in terms of expenditures
	local upper `lower' + (${electr_cutoff_`i'} - ${electr_cutoff_`j'}) * ${electr_tariff_`i'} // this threshold are defined in terms of expenditures
	
		gen electr_cons_`i' = 0 if inrange(electr_exp, . , `lower')
		replace electr_cons_`i' = (electr_exp  - `lower') / ${electr_tariff_`i'} if inrange(electr_exp, `lower',  `upper')
		replace electr_cons_`i' = (${electr_cutoff_`i'} - ${electr_cutoff_`j'}) if inrange(electr_exp, `upper', . )
		
		replace electr_cons = electr_cons + electr_cons_`i'
		drop electr_cons_`i'
	}

label var electr_cons "Electricity consumption, kHw per month"	
rename electr_exp electr_exp_SY
cap gen prepaid = 1
gen electricity_group = "All"
gen consumption_electricite = electr_exp_SY
*keep hh_id electr_cons
isid hh_id
save "${data_presim}/${CCC}_FiscalSim_electr_data.dta", replace		
*}


************************************************************************************ Fuels 

use  "${data_presim}/${CCC}_FiscalSim_exp_data_SY.dta", replace
	
	*I need subbsidized prices from survey year. This works because I ran 01. Pullglobals in the PreSim Master
	foreach globy in sp_gasoline sp_diesel sp_kerosene {
		global `globy'_SY ${`globy'}
		dis "`globy': " ${`globy'}
	}
	
	gen q_gasoline     = exp_net_SY/${sp_gasoline_SY}  if inlist(exp_type, 3405) //
	gen q_diesel 	 = exp_net_SY/${sp_diesel_SY} if inlist(exp_type, 3406)     		 // 
	gen q_kerosene   = exp_net_SY/${sp_kerosene_SY}   if inlist(exp_type, 3407) 			 // 
	
	collapse (sum) q_gasoline q_diesel q_kerosene, by(hh_id exp_type) 
	
isid hh_id exp_type
save "${data_presim}/${CCC}_FiscalSim_fuel_data.dta", replace		


************************************************************************************ Water 

use  "${data_presim}/${CCC}_FiscalSim_exp_data_SY.dta", replace



	*I need tariffs from survey year. This works because I ran 01. Pullglobals in the PreSim Master
	foreach globy in TariffT1_water TariffT2_water TariffT3_water MaxT1_water MaxT2_water {
		global `globy'_SY ${`globy'}
		dis "`globy': " ${`globy'}
	}
	
	gen water_exp = exp_net_SY / 12 // convert annual expenditures to monthly (norms are in monthly terms)
	keep hh_id water_exp exp_type
	
	
	//Consumption for bracket >40 (DV)
	gen water_quantity3=(water_exp+(${TariffT3_water_SY}-${TariffT2_water_SY})*(${MaxT2_water_SY}-${MaxT1_water_SY})+(${TariffT3_water_SY}-${TariffT1_water_SY})*${MaxT1_water_SY})/${TariffT3_water_SY}
	replace water_quantity3=0 if  water_quantity3<=${MaxT2_water_SY}
	replace water_quantity3=water_quantity3-${MaxT2_water_SY} if water_quantity3>${MaxT2_water_SY}
	
//Consumption for bracket 20-40, which is even less consumption between 20 and 40 (DV)
	gen water_quantity2=(water_exp+((${TariffT2_water_SY}-${TariffT1_water_SY})*${MaxT1_water_SY}))/${TariffT2_water_SY}
	replace water_quantity2=0               if water_quantity2<=${MaxT1_water_SY}  
	replace water_quantity2=${MaxT1_water_SY} if water_quantity2>=${MaxT2_water_SY} 
	replace water_quantity2=water_quantity2-${MaxT1_water_SY} if water_quantity2>${MaxT1_water_SY} & water_quantity2<${MaxT2_water_SY}

//Consumption for bracket <20.2
	gen water_quantity1=(water_exp)/${TariffT1_water_SY}
	replace water_quantity1=${MaxT1_water_SY} if water_quantity1>=${MaxT1_water_SY}

//aggregating consumption variable 	
	egen water_quantity=rowtotal(water_quantity1 water_quantity2 water_quantity3), missing

/*Test */

	gen value= water_quantity1*${TariffT1_water_SY} + water_quantity2*${TariffT2_water_SY} + water_quantity3*${TariffT3_water_SY}
	compare value water_exp
	
	gen q_water = water_quantity
	gen water_group = "All"
	
save "${data_presim}/${CCC}_FiscalSim_water_data.dta", replace	



		use  "${data_presim}/${CCC}_FiscalSim_exp_data_SY.dta", replace
		
		gen double type_gasoline = exp_type == 3405
		gen double type_diesel = exp_type == 3406
		gen double type_kerosene = exp_type == 3407
		
		foreach var in butane kerosene gasoline diesel pirogue super {
			cap gen double type_`var' = 0
		}
		
		save "${data_presim}/${CCC}_fuels.dta", replace	
	 