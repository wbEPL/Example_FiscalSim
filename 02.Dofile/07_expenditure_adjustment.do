timer on ${t}

* total exp adjustment to make consistent with income: `combined approach' – identify hh, where incomes are lower than some reasonable level of dissaving (i.e. incomes are less than 50% of expenditures) and normalize (scale down) the expenditures for those. For these hh we assume 1:1 income to expenditure path through, while for the rest of observations, we keep the original ratio between incomes and expenditures we assume the path through from income to expenditures to equal the hh-specific average propencity to consume (a.p.c.)

use "${data_int}/${CCC}_FiscalSim_market_income_data_PY.dta", clear
merge 1:1 hh_id p_id using "${data_int}/${CCC}_FiscalSim_dem_data_PY.dta", nogen assert(match) keepusing(hh_size)
merge 1:1 hh_id p_id using "${data_int}/${CCC}_FiscalSim_SSC_direct_taxes_data.dta", nogen assert(match)
merge 1:1 hh_id p_id using "${data_int}/${CCC}_FiscalSim_pensions_direct_transfers_data.dta", nogen assert(match)

egen disposable_income_orig = rowtotal(net_market_income_orig pens_trans_orig)
egen disposable_income = rowtotal(${market_income} ${SSC} ${direct_taxes} ${pensions} ${direct_transfers})

recast int hh_size

	if $SY_consistency_check == 1 { 
	    assert abs(disposable_income - disposable_income_orig) < 10 ^ (-9)
	}

collapse (sum) disposable_income_orig disposable_income (mean) hh_size, by(hh_id)
	*assert disposable_income >= 0
	replace disposable_income = 0 if disposable_income < 0

	isid hh_id

merge 1:m hh_id using "${data_presim}/${CCC}_FiscalSim_exp_data_SY.dta", nogen //assert(match) //CHECK Not matched

bysort hh_id: egen total_exp_SY = total(exp_gross_SY)
	*su total_exp_SY disposable_income_orig
	
gen exp_net_adj_SY = exp_net_SY
	replace exp_net_adj_SY = exp_net_SY / total_exp_SY * disposable_income_orig if  total_exp_SY < 0.5 * disposable_income_orig | total_exp_SY > 2 * disposable_income_orig // We adjust the net expenditures, but the gross income should be consistent with disposable
	bysort hh_id: egen total_exp_net_adj_SY = total(exp_net_adj_SY)
	
gen exp_net_PY = exp_net_adj_SY / disposable_income_orig * disposable_income // normalization to diposable income to adjust for income-exp link
	replace exp_net_PY = 0 if disposable_income_orig == 0
	*assert !mi(exp_net_PY) // CHECK
*replace nat_cons = nat_cons / disposable_income_orig * disposable_income
/*	
collapse (mean) disposable_income 	total_exp_SY (sum) exp_net_PY, by(hh_id)
merge 1:m hh_id using "${data}\proc/${CCC}_FiscalSim_dem_data_PY.dta", nogen
total disposable_income total_exp_SY exp_net_PY [pw = hh_weight / 10 ^ 9 ]
*/

keep hh_id exp_type exp_form exp_net_PY hh_size //nat_cons //sector CHECK
mvencode exp_net_PY, mv(0) override  

isid hh_id exp_type exp_form
	
save "${data_int}/${CCC}_FiscalSim_exp_data_PY.dta", replace

timer off ${t}
global t = ${t} + 1