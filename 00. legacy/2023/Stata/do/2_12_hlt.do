************************************************************
* Health: insurance approach 
************************************************************

* Import health expenditures and turn to globals 
	import excel using "$inputs", clear sheet("hlt") firstrow
	keep if year == $year 

	levelsof(type), loc(caretype)
	loc i = 1
	foreach lvl in `caretype'{
		global exp_`lvl' = exp[`i']
		loc ++i
	}

	global exp_hlth = $exp_prim + $exp_hosp
	disp $exp_hlth  
		//MG: we are using the insurance approach so there is no sense in disaggregating hospital and primary


* Read in survey data 
	use "${temp}indv.dta", clear 

	qui sum hlt_insr_ri [w=weight]
	loc insuredpop = r(sum)
	disp `insuredpop'/1e6

	global perPersonBenefit = $exp_hlth/`insuredpop'
	disp $perPersonBenefit
		
	g hlt_insr_in = 0
	replace hlt_insr_in = $perPersonBenefit if hlt_insr_ri == 1

	recode hlt_* (.=0)

	collapse (sum) hlt_*, by (hhid weight)
	ren (*_in) (*_hh)

	g hlt_hh = hlt_insr_hh

	save "${temp}hlt.dta", replace


************************************************************
* End 
************************************************************


	qui sum hlt_insr_hh [w=weight]
	disp r(sum)/1e6
