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

if "`YY'" == "SY" {
 
	 * merge with the survey data
	use "${data_presim}/${CCC}_FiscalSim_gross_exp_data_SY.dta", replace
	assert !mi(exp_value)
	rename exp_value exp_gross_SY

	merge m:1 exp_type using "${data_presim}/${CCC}_FiscalSim_ind_rates.dta" , nogen assert(match using) keep(match)
		assert !mi(sector)

	foreach var in $indirect_list {
		merge m:1 sector using "${data_presim}/${CCC}_FiscalSim_`var'_ind_eff_SY.dta", nogen /*assert(match using)*/ keep(master match) 
	}	
	gen exp_net_SY = exp_gross_SY
	replace VAT_rate_SY = exp_form * VAT_rate_SY
	foreach var in $indirect_list {
		replace exp_net_SY = exp_net_SY  / (1 - `var'_rate_SY) / (1 - `var'_ind_eff_SY)
		*disp "`var'"
		*assert !mi(exp_net_SY)
		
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

keep if exp_type == 90 // electricity expenditures

* electricity expenditures are not subject to VAT (in our example, it might be different in your country), so we can use any of the net/gross expenditures to impute the electricity consumption
gen electr_exp = exp_net_SY / 12 // convert annual expenditures to monthly (norms are in monthly terms)
keep hh_id electr_exp 

* Block tariff are similar to progresisve tax system. Here we restore the natural quantity in kWh from the expenditures in monetary terms

gen electr_cons = 0

* tariff by blocks
global electr_tariff_0 = 0
global electr_tariff_1 = 2
global electr_tariff_2 = 4
global electr_tariff_3 = 6
global electr_tariff_4 = 8 

* electric cutoffs are defined in terms of quatity (kWh)
global electr_cutoff_0 = 0
global electr_cutoff_1 = 100
global electr_cutoff_2 = 200
global electr_cutoff_3 = 300
global electr_cutoff_4 = 10 ^ 6 // very large number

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

*keep hh_id electr_cons
isid hh_id
save "${data_presim}/${CCC}_FiscalSim_electr_data.dta", replace		
}