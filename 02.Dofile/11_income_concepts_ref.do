********************************************************************************
* INCOME CONCEPTS: merging together
********************************************************************************
clear
use "${data_int}/${CCC}_FiscalSim_dem_data_PY.dta"

merge 1:1 hh_id p_id using "${data_int}/${CCC}_FiscalSim_market_income_data_PY.dta", nogen

merge 1:1 hh_id p_id using "${data_int}/${CCC}_FiscalSim_SSC_direct_taxes_data.dta", nogen

merge 1:1 hh_id p_id using "${data_int}/${CCC}_FiscalSim_pensions_direct_transfers_data.dta", nogen

merge m:1 hh_id using "${data_int}/${CCC}_FiscalSim_indirect_taxes_subs_data.dta", nogen

merge 1:1 hh_id p_id using "${data_int}/${CCC}_FiscalSim_inkind_transefrs_data.dta", nogen

drop if p_id==.

global program_list 
foreach aggregate in market_income $comp_list {
	foreach var in $`aggregate' {
		mvencode  `var', mv(0) override 
		global program_list ${program_list} `var'
	}
	egen double `aggregate' = rowtotal(${`aggregate'}) 
}


// A temporal fixed to generate results. 
	cap drop market_income
	gen double disposable_income = yd_pa 
	gen double market_income = disposable_income - direct_transfers - pensions - direct_taxes - SSC


gen double net_market_income = market_income + direct_taxes + SSC

gen double market_pens_income = market_income + pensions + SSC

gen double gross_income = market_income + direct_transfers + pensions

*gen double disposable_income = market_income + direct_transfers + pensions + direct_taxes + SSC

assert abs(disposable_income - (market_pens_income + direct_transfers + direct_taxes))  < 10^(-9)
assert abs(disposable_income - (net_market_income + direct_transfers + pensions)) < 10^(-9)
assert abs(disposable_income - (gross_income + direct_taxes + SSC)) < 10^(-9)
*assert disposable_income == gross_income + direct_taxes + SSC

gen double consumable_income = disposable_income + indirect_subsidies + indirect_taxes

gen double final_income = consumable_income + health + education

*converting individual-level data to average per capita values
/*
foreach var in $income_list {
    rename `var' `var'_ind
	bysort hh_id: egen `var'_hh=total(`var'_ind)
	gen `var' = `var'_hh / hh_size
	assert  `var' >= 0
	drop `var'_ind `var'_hh
}
*/

label variable market_income "Market income"

label variable SSC "Social contributions"
label variable direct_taxes "All direct taxes other than social contributions"

label variable pensions "Contributory pensions"
label variable direct_transfers "Direct transfers and non-contributory pensions"

label variable indirect_taxes "Indirect taxes"
label variable indirect_subsidies "Indirect subsidies"

label variable health "In-kind health benefits"
label variable education "In-kind education benefits"

label variable net_market_income "Net market income"
label variable market_pens_income "Market income plus pensions"
label variable gross_income "Gross income"
label variable disposable_income "Disposable income"
label variable consumable_income "Consumable income"
label variable final_income "Final income"

label var strata "strata"

isid hh_id p_id
keep  hh_id p_id ${dem_list} ${income_list} ${comp_list} ${program_list}
order hh_id p_id ${dem_list} ${income_list} ${comp_list} ${program_list}

cap drop yd_pc 
ren (market_income market_pens_income net_market_income consumable_income final_income disposable_income gross_income ) (ym_pc yp_pc yn_pc yc_pc yf_pc yd_pc yg_pc)

save "${data_sim}/${CCC}_FiscalSim_output_data.dta", replace
