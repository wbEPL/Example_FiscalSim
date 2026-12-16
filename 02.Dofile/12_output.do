*legend
putexcel set "${xls_tool}", sheet(legend) modify

use "${data_sim}/${CCC}_FiscalSim_output_data.dta", clear



global income_list  				ym_pc yp_pc yn_pc yg_pc yd_pc yc_pc yf_pc

global row = 3
foreach aggregate in ym_pc $comp_list {
    local agg_label: variable label `aggregate'
	qui putexcel E${row} = "`aggregate'" F${row} = "`agg_label'"
	global row = ${row} + 1
	foreach var in $`aggregate' {
		local var_label: variable label `var'
		qui putexcel E${row} = "`var'" F${row} = "`var_label'"
		global row = ${row} + 1
	}
}

*net cash position
global row = 1
foreach group_var in all decile decile_final hh_type region cat_hh cat_fis cat_three cat_four cat_dep  {
	
	use "${data_sim}/${CCC}_FiscalSim_output_data.dta", clear
	
	if "`group_var'" == "all" {
		gen all = 1
	}
	
	if "`group_var'" == "decile" {
		_ebin ${rank_var} [aw = $weight], gen(decile) nq(10)
	}
	
	if "`group_var'" == "decile_final" {
		_ebin yf_pc [aw = $weight], gen(decile_final) nq(10)
	}

	groupfunction [pw = $weight], sum(${income_list} ${comp_list} ${program_list}) by(`group_var') norestore

	foreach var in $income_list $comp_list $program_list {
		qui replace `var' = `var' / 10 ^ 6
	}

	sort `group_var'
	order `group_var' ${income_list} ${comp_list} ${program_list} 
	
	export excel "${xls_tool}", sheet(totals) sheetmodify cell(A${row}) firstrow(variables) keepcellfm

	global row = ${row} + _N + 2

}

* recipients
putexcel set "${xls_tool}", sheet(recipients, replace) modify
putexcel A1 = "househols" A5 = "individuals"

use "${data_sim}/${CCC}_FiscalSim_output_data.dta", clear
groupfunction, sum(hh_weight ${program_list}) by(hh_id) norestore
foreach var in $program_list {
	replace `var' = (`var' != 0)
}

groupfunction [pw = hh_weight], sum(${program_list}) norestore
foreach var in $program_list {
	replace `var' = `var' / 10 ^ 3 // thsd households
}
export excel "${xls_tool}", sheet(recipients) sheetmodify cell(A2) firstrow(variables) keepcellfm

use "${data_sim}/${CCC}_FiscalSim_output_data.dta", clear
foreach var in $program_list {
	replace `var' = (`var' != 0)
}
groupfunction [pw = $weight], sum(${program_list}) norestore
foreach var in $program_list {
	replace `var' = `var' / 10 ^ 3 // thsd individuals
}
export excel "${xls_tool}", sheet(recipients) sheetmodify cell(A6) firstrow(variables) keepcellfm

* Gini and Poverty
use "${data_sim}/${CCC}_FiscalSim_output_data.dta", clear
gen all = 1
sp_groupfunction [aw = $weight], gini(${income_list}) theil(${income_list}) poverty(${income_list}) povertyline(${povline})  by(all)
gen concat = variable +"_"+ measure+"_"
order concat, first
	
export excel "${xls_tool}", sheet(gini_poverty) sheetreplace first(variable)

* Gini and Poverty by groups

global row = 1
foreach group_var in hh_type region cat_hh cat_fis cat_three cat_four cat_dep {
	
	use "${data_sim}/${CCC}_FiscalSim_output_data.dta", clear
	
	sp_groupfunction [aw = $weight], poverty(${income_list}) povertyline(${povline}) by(`group_var') 

	keep if measure == "fgt0"
	
	decode `group_var', generate(`group_var'_str)
	gen concat = variable +"_" + `group_var'_str
	order concat, first
	drop `group_var'_str
		
	export excel "${xls_tool}", sheet(gini_poverty) sheetmodify cell(I${row}) firstrow(variables) keepcellfm

	global row = ${row} + 100


}


*===============================================================================
*by decile
use "${data_sim}/${CCC}_FiscalSim_output_data.dta", clear
	
	_ebin ${rank_var} [aw = $weight], gen(decile) nq(10)
	
	foreach var in $SSC $direct_taxes $indirect_taxes SSC direct_taxes indirect_taxes  {
		replace `var' = -`var'
	} 

sp_groupfunction [aw = $weight], mean(${program_list} ${comp_list} ${income_list})  by(decile)
	gen concat = variable +"_"+ measure+"_" +string(decile)
	order concat, first
export excel "${xls_tool}", sheet(all) sheetreplace first(variable)


* Marginal contributions
use "${data_sim}/${CCC}_FiscalSim_output_data.dta", clear

gen all = 1

global MC_list


foreach inc in ym_pc yp_pc yn_pc yg_pc yd_pc yc_pc yf_pc {		
	foreach var in $program_list $comp_list {
	    gen double `inc'_`var' = `inc' - `var'
		global MC_list $MC_list `inc'_`var' 
	}
}

* Limit the size of the intermediate reshape metadata in sp_groupfunction.
* Each variable is calculated independently, so the results can be appended.
local mc_count : word count $MC_list
local mc_batch_size = 20
tempfile mc_results
forvalues first = 1(`mc_batch_size')`mc_count' {
	local last = min(`first' + `mc_batch_size' - 1, `mc_count')
	local mc_batch
	forvalues i = `first'/`last' {
		local mc_var : word `i' of $MC_list
		local mc_batch `mc_batch' `mc_var'
	}
	preserve
		sp_groupfunction [aw = $weight], gini(`mc_batch') poverty(`mc_batch') povertyline(${povline}) by(all)
		keep if measure == "fgt0" | measure == "gini"
		gen concat = variable + "_" + measure
		keep concat variable measure value
		if `first' > 1 append using `mc_results'
		save `mc_results', replace
	restore
}
use `mc_results', clear
order concat variable measure value
sort concat
export excel "${xls_tool}", sheet(MC) sheetreplace first(variable)