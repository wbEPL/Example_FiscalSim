


/*--------------------------------------------------------------------------------
*--------------------------------------------------------------------------------
* Program: 			Program for the Impact of Fiscal Reforms - West bank Microsim 
* Author: 			Madi Mangan, Andres ,  adopted from other materials. 
* Date: 			28 September 2026
* Title: 			Generate Output for Simulation
*--------------------------------------------------------------------------------
*--------------------------------------------------------------------------------
*Note: Each output goes in long format  to a hidden sheet call all_`sheetnm'

Version 2. 
	- Change the reference income for marginal contributions for all categories
	- Minor: commenting do-file and Making comments and Pendent
_---------------------------------------------------------------------------------*/

use "${data_sim}/${CCC}_FiscalSim_output_data.dta", clear


local aux1 $SSC $indirect_subsidies $direct_taxes $indirect_taxes vat custom excise subsidy_water subsidy_elect subsidy_fuel
foreach var of local aux1{
	replace `var' = -`var'
	*replace `var'_pc = -`var'_pc
}

foreach var in $SSC $indirect_subsidies $direct_taxes $indirect_taxes {
	ren `var' `var'_pc
}

cap drop yd_pc 
ren (market_income market_pens_income net_market_income consumable_income final_income disposable_income ) (ym_pc yp_pc yn_pc yc_pc yf_pc yd_pc )

global income_list 	ym_pc yp_pc yn_pc yd_pc yc_pc yf_pc 
global concs 		$pensions $SSC $direct_taxes $direct_transfers $indirect_taxes $indirect_subsidies $health $education
global groupbys		region hh_type ym_5 ym_10 cat_hh cat_fis cat_three cat_four cat_dep


*Base is at the individual level, I prefer to work at the hh level
* --> DATABASE AT HOUSEHOLD LEVEL, ALL VARIABLES IN PER CAPITA ENDING IN _pc, WEIGHT IS HOUSEHOLD SO WE CAN CALCULATE HERE PONDIH=WEIGHT*HHSIZE

keep hh_id $concs $income_list $dem_list $povline $weight $pctiles vat custom excise subsidy_water subsidy_elect subsidy_fuel


duplicates drop

gen pondih = ind_weight


egen pension_total_pc 			= rowtotal($pensions )
egen sscontribs_pensions_pc 	= rowtotal($SSC )
*egen sscontribs_nonpension_pc 	= rowtotal($sscontribs )
egen dirtax_total_pc 			= rowtotal($direct_taxes )
egen dirtransf_total_pc 		= rowtotal($direct_transfers )
egen indtax_total_pc 			= rowtotal($indirect_taxes )
egen subsidy_total_pc 			= rowtotal($indirect_subsidies )
egen health_inKind_pc 			= rowtotal($health )
egen education_inKind_pc 		= rowtotal($education )
egen inktransf_total_pc 		= rowtotal($health $education )

global transfer_aggregs 	pension_total_pc dirtransf_total_pc subsidy_total_pc health_inKind_pc education_inKind_pc inktransf_total_pc
global tax_aggregs 			sscontribs_pensions_pc dirtax_total_pc indtax_total_pc vat custom excise subsidy_water subsidy_elect subsidy_fuel





*===============================================================================
noi dis as result " 1. Produce concentration curves by centile_pc"	
*===============================================================================

foreach rank in yp ym yn yd yc yf {
	tempname pf
	tempfile concentration

	postfile `pf' str32 variable str32 measure str32 reference double value using "`concentration'", replace
	
	local rank yp
	foreach x of varlist $concs $tax_aggregs $transfer_aggregs $income_list {
		covconc `x' [aw=pondih] , rank(`rank'_pc)	//gini and concentration coefficients
		*local _`x' = r(conc)
		post `pf' ("`x'") ("conc") ("`rank'_pc") (r(conc))
	}
	postclose `pf'


}




*===============================================================================
noi dis as result " 2. Netcash position"	
*===============================================================================

* net cash for all and groupings of deciles/place/gender

gen all = 1
_ebin ym_pc [aw=pondih], nq(10) gen(ym_10)
_ebin ym_pc [aw=pondih], nq(5) gen(ym_5)
*xtile yp_10_2 = yp_pc  [aw=pondih], nq(10)
*quantiles yp_pc [w=pondih], gen(ym_10_3) n(10) k(hhid)
*Every function gives different groupings. The issue is that Beenish eliminated 168 individuals from the final output database, so the weights and observations do not match hhsize

foreach varg in all $groupbys {
	
	preserve
		
		foreach x in $tax_aggregs $SSC $direct_taxes $indirect_taxes $indirect_subsidies {
			gen share_`x'= -`x'/yp_pc
		}
		
		foreach x in $transfer_aggregs $pensions $direct_transfers $health $education {
			gen share_`x'= `x'/yp_pc
		}
		
		keep $pctiles share* pondih	$dem_list `varg'
		
		groupfunction [aw=pondih], mean (share*) by(`varg') norestore
		
		reshape long share_, i(`varg') j(variable) string
			gen measure = "netcash" 
			rename share_ value
			tostring `varg', gen(group)
			gen grpvr = "`varg'"
			drop `varg'
		tempfile netcash_`varg'
		save `netcash_`varg''
		
	restore
}

tempfile save1
save `save1'

*===============================================================================
noi dis as result " 3. Distributional indicators Gini, Theil, and FGT measures"	
noi dis as result "    Generate Income Concepts for Marginal Contribution"	
*===============================================================================

*run "$theado\sp_groupfunction.ado"
		
		*Gabriela's 2022 suggestions for marginal contribution calculations:
		// (DV) For taxes ymp_pc is the counterfactual withouth the policy
		// (DV) For indirect taxes yd_pc is the counterfactual withouth the policy
		// (DV) For direct transfers ymp_pc is the counterfactual withouth the policy 
		// (DV) For subsidies yd_pc is the counterfactual withouth the policy 
		// (DV) For in-kind yc_pc is the counterfactual withouth the policy 
		
		//(AGV) I will generate all possible combinations, and fix these suggestions in Excel (allowing us to change them easily there)

*List of all new marginal contributions store in income
local income2 ""

local aux1 $tax_aggregs $SSC $direct_taxes $indirect_taxes $indirect_subsidies
foreach var of local aux1{
	replace `var' = -`var'
	*replace `var'_pc = -`var'_pc
}

local aux2 $tax_aggregs $transfer_aggregs $SSC $direct_taxes $indirect_taxes $indirect_subsidies $pensions $direct_transfers $health $education
foreach inc in ym yp yn yd yc {   //(AGV) I'm excluding final income because it does not make sense contributing to that
	foreach var of local aux2 {
		gen `inc'_inc_`var'=`inc'_pc+`var'
		local income2 `income2' `inc'_inc_`var'   // Store incomes to marginal contribution calculation
	}
}

foreach var of local aux1{
	replace `var' = -`var'
	*replace `var'_pc = -`var'_pc
}

foreach varg in all $groupbys {
	preserve
		sp_groupfunction [aw=pondih], gini($income_list `income2') theil($income_list `income2') poverty($income_list `income2') povertyline($povline )  by(`varg')
		tostring `varg', gen(group)
		gen grpvr = "`varg'"
		drop `varg'
		tempfile poverty`varg'
		save `poverty`varg''
	restore
}


*===============================================================================
noi dis as result " 5. SP Indicators (benefits, beneficiaries, coverage)"
*===============================================================================

use `save1',  clear	

foreach varg in all $groupbys {	
	preserve
		sp_groupfunction [aw=pondih], benefits($tax_aggregs $transfer_aggregs $concs $income_list ) mean($tax_aggregs $transfer_aggregs $concs $income_list ) coverage($tax_aggregs $transfer_aggregs $concs $income_list ) beneficiaries($tax_aggregs $transfer_aggregs $concs $income_list )  by(`varg')
		tostring `varg', gen(group)
		gen grpvr = "`varg'"
		drop `varg'
		tempfile theall`varg'
		save `theall`varg''
	restore
}	

use `theallall', clear
foreach varg in $groupbys {
	append using `theall`varg''
}
foreach varg in all $groupbys {
	append using `poverty`varg''
	append using `netcash_`varg''
}
append using `concentration'



gen concat = variable +"_"+ measure+"_"+reference+"_"+grpvr+group
order concat, first




* --- Make sure the Results folder exists --------------------------
capture mkdir "$oth"

* --- Build an output name (name + timestamp) ----------------------
local stamp : display %tcCCYYNNDD clock("`c(current_date)'", "DMY")   // %tcCCYYNNDD_HHMMSS "`c(current_date)' `c(current_time)'" DMYhms
dis "`stamp'"
global outfile "$oth/${CCC}_${scenario_name}_`stamp'.xlsx"

* --- Duplicate the template ---------------------------------------
copy "${oth}/WestBank_WestBank_1.xlsx" "$outfile", replace

* --- Write values into specific cells -----------------------------
putexcel set "$outfile", sheet("Cover") modify

putexcel E8 = ("`c(username)'")         				// Windows/Unix user name
putexcel E9 = ("`c(current_date)', `c(current_time)'")  // run date time
*putexcel B5 = ("`c(hostname)'")          // machine
*putexcel B6 = ("`c(stata_version)'")
putexcel G7 = ("$CCC")
putexcel E11 = ("$scenario_name")

putexcel save

export excel "$outfile", sheet("all") sheetreplace first(variable)

display as result "Saved: $outfile"

shell ! "$outfile"















