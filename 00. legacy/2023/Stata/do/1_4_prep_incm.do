*** Prepare taxable income (before deductions) for calculating PIT and pension contributions  
******************************************************************************************************************************

	use "${data_raw}\Monthly_indvincome.dta", clear  // Labour force variables, 20,149 

	* Rename the ID variables (keep the old variable in for merging)
	g hhid = id00
	g pid = d1

* Labour income 
	egen yt_wage_in = rowtotal(i14_2_1 i14_2_2 i14_2_3)
	egen yt_empl_in = rowtotal(i14_2_4)
	egen yt_self_in = rowtotal(i14_2_5)
	egen yt_labr_in = rowtotal(yt_wage_in yt_self_in yt_empl_in)
	egen yt_retr_in	= rowtotal(i14_2_6 i14_2_7 i14_2_8)  //retirement income

* Income from property 
	egen yt_rent_in = rowtotal(i15_2_7 i15_2_8)
	egen yt_stck_in = rowtotal(i15_2_9)
	egen yt_intr_in = rowtotal(i15_2_9)
	g yt_finn_in = yt_stck_in*0.75 + yt_intr_in  //stocks, dividends, interest 

	egen yt_prop_in = rowtotal(yt_rent_in yt_finn_in)
 

	* Annualise 
	recode yt_* (.=0)
	foreach inc of varlist yt_*{
		replace `inc' = `inc'*12
	}
	

	* Label variables 		
	lab var yt_wage_in "Annual wages for employees"
	lab var yt_self_in "Self-employed income (annual)"
	lab var yt_empl_in "Employer income (annual)"
	lab var yt_rent_in "Rental income (12m)"
	lab var yt_labr_in "Labour income (12m): wages + Self-empl. inc."			
	lab var yt_retr_in "Annual retirement income"




	egen yt_ssoc_isrl_in = rowtotal(yt_wage_in yt_self_in yt_empl_in yt_rent_in)
	g yt_pubp_ri = (yt_retr_in > 0)  //MG: unlike in 2016, private retirement income is not included in the questionnaire 
	g yt_rent_ri = (yt_rent_in > 0)

	keep hhid pid yt_* 

save "${data_raw}\incm.dta", replace



// adjustment to run with 01_input_data dofile in standard tool. 

	merge m:1 hhid using "${data_raw}\hous.dta", nogen 
	
	merge 1:1 hhid pid using "${data_raw}\indv.dta", nogen
	
	
	
	
	ren (hhid pid hhsize yt_wage_in yt_self_in locality at_school pensionContributions hlt_insr_ri) (hh_id p_id hh_size wage self_inc strata study lab_pens med_ins)
	
	gen formal_wage = wage
	gen formal_self = self_inc
	
	global miss priv_trans_hh unem_ben other_ben hospital_days soc_pens priv_trans_hh cap_income_hh agri_inc_hh
	
	foreach var in $miss {
		cap gen `var' = 0
	}
	
	
	keep hh_id p_id hh_size weight age wage self_inc strata region formal_wage formal_self cap_income_hh agri_inc_hh priv_trans_hh lab_pens soc_pens unem_ben other_ben study med_ins hospital_days
	
	
	save "${data_raw}/${CCC}_FiscalSim_dem_inc_data_raw.dta", replace
