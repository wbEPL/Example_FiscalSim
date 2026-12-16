* Calculate taxable income, gross of PIT, for employees 
	* Assuming that they report wage net of PIT
	* Assuming that the order for grossing up is PIT, then deductions, then pension contributions, and the opposite when netting down. 

	global workingAbroad "inlist(workplace,4,7)|inlist(sectorEmployer,3,4,7)"  	// place of work = in another gov./abroad; employer is foreign private sector or government  
	global internationalBody "inlist(sectorEmployer,10,11)"						// Employer is UNRWA or an international body

* Import pension parameters and save as globals

	import excel using "${inputs}", sheet(pens)  firstrow clear
	keep if year == $year | year == 2024 
	ren *,lower

	tempfile all 
	save `all'

	* PALESTINE
		keep if country == "Palestine"

		tempfile Palestine 
		save `Palestine'

		keep country type rate value scheme  
		keep if scheme != "." & scheme != ""
		
		levelsof(type), loc(type)
		levelsof(scheme), loc(scheme)
		disp `type'
		
		foreach t in `type'{
			disp "`t'"
	
			use `Palestine', clear 
			keep if type == "`t'"			
			sort scheme

			loc i = 1
			foreach s in `scheme'{
				disp in red `i'
				disp "`t'"
				disp "`s'"

				global rate_`t'_`s' = rate[`i']
				global value_`t'_`s' = value[`i']

				disp ${rate_`t'_`s'}
				disp ${value_`t'_`s'}
				local ++i
			}
		}


	use `all', clear  
		keep if country == "Israel" 
		keep country type rate
		levelsof(type), loc(type)
		loc i = 1
		foreach type in `type'{
			global rate_`type' = rate[`i']
			loc ++i
		}

	* Assumptions 
		global deducList "resd dont univ hous trns rent disb"  //nhix  
		global maxShareLabrIncTransport 0.1  //Assumption: maximum share of labour income spent on transport 
		global housLifetime = 60  //assume a new house is built once in a lifetime of 60 years
		global scale = 1 //set to 1 if you want to scale the PIT deductions 

* Import deduction parameters and save as globals 
	import excel using "${inputs}", clear firstrow sheet(dtxDeduc)
	ren *,lower
	keep if deductions != ""
	keep if year == $year 
	replace rate = "." if rate == ""
	destring rate, replace 
	keep deductions shortc rate value admin
	sort shortc

	levelsof(shortc), loc(deductions)
	loc i = 1
	foreach lvl in `deductions'{
		global ddcRate_`lvl' = rate[`i']
		global ddcAdmin_`lvl' = admin[`i']
		global ddcValue_`lvl' = value[`i']
		loc ++i
	}

	* Israel: wage information
		// Import wage parameters and save as globals 
			import excel using "${inputs}", clear firstrow sheet(dtxWage)
			keep if type != ""
			keep if year == $year 
			keep type wage 

			levelsof(type), loc(type)
			loc i = 1
			foreach t in `type'{
				global wage_`t' = wage[`i']
				loc ++i
			}

		global wage_max_lowrate = 0.031*0.6*${wage_avg}*12 //60% of the average wage
		global wage_max = (${wage_max}*12-${wage_avg}*12*0.6)*0.05 + ${wage_max_lowrate} 
		disp $wage_max //27813.336 vs. 25130.861 in 2016

* Import PIT parameters and save as globals 

	import excel using "${inputs}", sheet(dtxPIT)  firstrow clear 
	keep if year == $year
	keep region bracket max rate 
	
	preserve
		keep if region == "Palestine"
		global nbrackets = _N 
		disp ${nbrackets} //3
		levelsof(bracket), loc(bracket)
		levelsof(max), loc(thresholds)
		levelsof(rate), loc(rates)
		foreach n in `bracket'{
			global max_`n' = max[`n']
			global rate_`n' = rate[`n']
		}
	restore
	preserve
		keep if region == "Israel"
		global nbrackets_ej = _N 
		disp ${nbrackets_ej} //7
		levelsof(bracket), loc(bracket_ej)
		levelsof(max), loc(thresholds_ej)
		levelsof(rate), loc(rates_ej)
		foreach n in `bracket_ej'{
			global max_ej_`n' = max[`n']
			global rate_ej_`n' = rate[`n']
		}
	restore


* A. Prep dataset
*********************

	use "${temp}indv.dta", clear  // Labour force variables
	merge 1:1 hhid pid using "${temp}incm.dta", nogen
	recode yt_* (.=0)
	merge m:1 hhid using "${temp}hous_cons.dta", assert(match) nogen
	drop a03*

	

* Simulate formality 
	g formalEmployee = (unregistered == 0 & workingage == 1 & working == 1 & workertype == 1 & (writtenContract == 1 | pensionContributions == 1 | annualLeave == 1 | maternityLeave == 1) )   //formal employee 

	assert formalEmployee == 0 if workertype != 1
	qui sum formalEmployee [w=weight]
	disp r(sum)/1e3  //386 vs. 321 in 2016 
	assert formalEmployee == 0 if working == 0 | workingage == 0 / workertype == . | workertype != 1 


	tab formalEmployee taxResidence [w=int(weight)]

	save "${temp}prep_pit.dta", replace

	use "${temp}prep_pit.dta", clear 

	drop formalEmployee
	merge 1:1 hhid pid using "${in}\formal\formal_2023.dta"  //merge in the formal variable generated using a probit estimation based on the 2017 Labour Force Survey
	assert age < 10 if _merge == 1
	replace formal = 0 if _merge == 1 
	replace formalEmployee = 0 if _merge == 1  
	drop _m

	assert formal == 1 if formalEmployee == 1 
	sum age if formal == 0 & formalEmployee == 1

	qui sum formalEmployee [w=weight]
	disp r(sum)  //141 th 
	qui sum formal [w=weight]
	disp r(sum)  //273 th 

	* Infer net / gross income reporting
	g net = . 
	replace net = 1 if (workertype == 1 & formal == 1)
	replace net = 0 if (inlist(workertype,2,3) & formal == 1)
	lab var net "Income reported net of taxes"


	tab working [w=int(weight)]   						//23.4% vs. 29% in 2016  
	tab unregistered if working == 1 [w=int(weight)]   	//0.46%  
	tab workingage if working == 1 [w=int(weight)]   	//98.9% 
	tab taxDisability if working == 1 [w=int(weight)]   //1.7% vs. 1.9% in 2016  


	* Model those who are exempt from paying taxes on labour income 
	g taxExempt = .
	replace taxExempt = 0 if working == 1 
	replace taxExempt = 1 if ($workingAbroad | $internationalBody | taxDisability == 1) & taxResidence == 1 & working == 1
	replace taxExempt = 1 if !inlist(workplace,5,6) & taxResidence == 2 & working == 1 
	assert taxExempt == . if working == 0 
	lab var taxExempt "Tax exempt [1=Yes,0=No]"	
	tab taxExempt [w=int(weight)]  //7%

	replace formal = 0 if taxExempt == 1	
	replace formalEmployee = 0 if taxExempt == 1

	* Generate taxable income (net or gross)	
	replace yt_labr_in = 0 if formal == 0
	replace yt_prop_in = 0 if formal == 0  //assume that teven if exempt from labour income, that they still pay taxes on property
	egen yt_in = rowtotal(yt_labr_in yt_prop_in)  //Taxable income is the sum of income from labour and income from property. I leave retirement income off. 
	lab var yt_in "Taxable income (prior to deductions)"

	* Share of household taxable income
	bys id00: egen yt_hh = total(yt_in)
	lab var yt_hh "Taxable income (before deductions, hh)"
	g yt_sh = 0
	lab var yt_sh "Share of hh taxable income"
	replace yt_sh = yt_in/yt_hh if formal == 1
	recode yt_sh (.=0)  

	foreach var in dont trns educ{
		g cons_`var'_in = yt_sh*cons_`var'_hh
	}


* Pension contributions 

	g net_pens_pi = 0 
	lab var net_pens_pi "Employee pension contibutor [1=Yes,0=No]"
	replace net_pens_pi = 1 if (unregistered == 0 & workingage == 1 & working == 1 & pensionContributions == 1)   //assume for Palestinians only employees make pension contributions 
	replace net_pens_pi = 1 if (unregistered == 0 & workingage == 1 & working == 1) & (taxResidence == 2 & workertype > 1)   //assume for Israeli workers that self-employed and employers also make pension contributions  

	qui sum net_pens_pi [w=int(weight)]
	disp r(sum)/1e3 //214.3 thousand


* B. Impute Pension DEDUCTIONS - Note that this is difference from total pension contributions
**************************************************************************************************

	/*	g yt_dedc_in = yt_in
		lab var yt_dedc_in "Taxable income after deductions"

		g ddc_pitx_pi = (formal == 1 & taxResidence == 1 & yt_in > ${value_l})  //Decree Law No. (5) for the year 2015 on the amendment of the Income Tax Law No. (8) for the year 2011
		lab var ddc_pitx_pi "Taxpayer applies for tax deductions (above the genl dedc.)"
		tab ddc_pitx_pi if formal == 1 & taxResidence == 1 [w=int(weight)]  //61 th vs. 140 th formal (Palestine only) */

	* Pension deductions (only subtracted if income is gross, if income is net then already deducted)
		replace workertype = 1 if workertype == . & pensionContributions == 1 

		g scheme_type = 0  
		replace scheme_type = 1 if taxResidence == 1 & under62 == 0 & region == 1 & pubsector == 1  //gaza - 0 observations 
		replace scheme_type = 2 if taxResidence == 1 & under62 == 1  //under55
				//Note that Scheme III is only for security services, which can't be identified, and so is not applied. 
		replace scheme_type = 4 if taxResidence == 1 & under62 == 0 & region == 2 & pubsector == 1  //WB - only 3 observations 
		replace scheme_type = 5 if taxResidence == 2

		tab scheme_type if net_pens_pi == 1
		tab net_pens_pi net //all observations are net based on the definition of net 

	* Palestine

		g ddc_pens_in = 0  
		replace ddc_pens_in = ${rate_Employee_1}*(yt_wage_in + ${value_Employee_1})/(1+${rate_Employee_1}) + ${value_Employee_1} if formal == 1 & net == 1 & scheme_type == 1
		replace ddc_pens_in = ${rate_Employee_2}*(yt_wage_in + ${value_Employee_2})/(1+${rate_Employee_2}) + ${value_Employee_2} if formal == 1 & net == 1 & scheme_type == 2
		replace ddc_pens_in = ${rate_Employee_4}*(yt_wage_in + ${value_Employee_4})/(1+${rate_Employee_4}) + ${value_Employee_4} if formal == 1 & net == 1 & scheme_type == 4
		replace ddc_pens_in = ${rate_Employee_1}*yt_wage_in + ${value_Employee_1} if formal == 1 & net == 0 & scheme_type == 1
		replace ddc_pens_in = ${rate_Employee_2}*yt_wage_in + ${value_Employee_2} if formal == 1 & net == 0 & scheme_type == 2
		replace ddc_pens_in = ${rate_Employee_4}*yt_wage_in + ${value_Employee_4} if formal == 1 & net == 0 & scheme_type == 4 
		lab var ddc_pens_in "Deductions: Pension contributions"
		
	* Israel 
		replace ddc_pens_in = ${rate_Employee}*yt_wage_in/(1+${rate_Employee}) if formal == 1 & net == 1 & taxResidence == 2 & inlist(workertype,1)  //assume income is net if employee / employer  
		replace ddc_pens_in = yt_wage_in/(1+${rate_Selfemployed}) if formal == 1 & net == 0 & taxResidence == 2 & inlist(workertype,2,3)  //assume income is gross if self-employed 
		
			/* To calculate gross income I only need to calculate pension contributions for those that report net income i.e. waged employees */

	
	qui sum ddc_pens_in if taxResidence == 1 [w=weight]
	disp r(sum)/1e6  //140 m 



	* Calculate the Personal Income Tax for Palestine * 
**********************************************************************************


* B. Impute GROSS TAXABLE INCOME 
*********************

	* Generate PIT for those with net taxable income 
		*a) Impute deductions 
		*b) Subtract off deductions from income (ensure no negatives) 
		*c) Calculate gross wage after PIT 
		*d) Add the deductions back in to income again


	*** a) Impute deductions
	*********************

		* Residential deduction
			g ddc_resd_ri = (formal == 1 & taxResidence == 1)
			lab var ddc_resd_ri "Residential deduction recipient"

			g ddc_resd_in = 0 
			lab var ddc_resd_in "Deduction: residential"
			replace ddc_resd_in = yt_in if ddc_resd_ri == 1  
			
		* Disability deduction 

			g ddc_disb_ri = (formal == 1 & taxResidence == 2 & taxDisability == 1) 
			g ddc_disb_in = ${ddcValue_disb}*ddc_disb_ri
			*replace ddc_disb_in = yt_in if ddc_disb_in > yt_in // 0 

		* Donation deduction 
			qui sum cons_dont_in [w = weight] 
			disp r(sum)/1e6  //38.7 mil

			g ddc_dont_ri = (formal == 1 & cons_dont_in > 0 & taxResidence == 1)
			tab ddc_dont_ri net 

			g ddc_dont_in = 0
			replace ddc_dont_in = ${ddcRate_dont}*cons_dont_in*ddc_dont_ri
			assert ddc_dont_in <= ${ddcRate_dont}*cons_dont_in 

		* Education deductions

			g ddc_univ_ri = (nr_univ_hh > 0 & cons_educ_in > 0 & formal == 1 & taxResidence == 1)
			lab var ddc_univ_ri "Deduction recipient: university"
			g ddc_univ_in = nr_univ_hh*yt_sh*${ddcValue_univ}*ddc_univ_ri
			lab var ddc_univ_in "Deductions: university"
			lab var ddc_univ_ri "Deduction recipient: university"
			

		* Housing deduction
			* a) purchase / construction
				g ddc_hous_ownr_ri = (formal == 1 & taxResidence == 1 & hous == 1 & hh_owner == 1 & hous_paym == 1)
				lab var ddc_hous_ownr_ri "Deduction recipient: housing purchase / construction"

			* b) housing loan  	
				g hous_loan = (hhFundingSource == 2 & inlist(loanSource,1,2,4) & paymentsComplete == 2) 
					/* Source of funding for the house is a loan that comes from a bank or lending institution, and payments are ongoing */
				lab var hous_loan "House paid for with institutional loan"  //Assuming that loans from family / friends will not qualify for a deduction. Assuming needs to be paperwork. 
				g ddc_hous_loan_ri = (formal == 1 & taxResidence == 1 & hh_owner == 1 & hous_loan == 1)
				lab var ddc_hous_loan_ri "Deduction recipient: housing loan"

				
				g ddc_hous_ownr_in = (${ddcValue_hous}*ddc_hous_ownr_ri)/$housLifetime  
					lab var ddc_hous_ownr_in "Deductions: housing purchase / construction"
				g ddc_hous_loan_in = ${ddcValue_housIntr}*ddc_hous_loan_ri
					lab var ddc_hous_loan_in "Deductions: housing loan"

				g ddc_hous_ri = (ddc_hous_ownr_ri == 1 | ddc_hous_loan_ri == 1)
					lab var ddc_hous_ri "Deduction recipient: housing"
				g ddc_hous_in = ddc_hous_loan_in // ddc_hous_ownr_in - Gabriela's suggestion is to take out the lumpsum amount and only allocate the interest.  
				*replace ddc_hous_in = ddc_hous_ownr_in*ddc_hous_ri if (ddc_hous_in == 0 & ddc_hous_ownr_in != 0 )
					lab var ddc_hous_in "Deduction: housing"

		* Transportation deduction
			g ddc_trns_ri = (formal == 1 & taxResidence == 1 & cons_trns_hh > 0)
			g ddc_trns_in = 0 
				lab var ddc_trns_in "Deductions: transport"
			replace ddc_trns_in = cons_trns_in*yt_sh*ddc_trns_ri
			replace ddc_trns_in = ${maxShareLabrIncTransport}*yt_labr_in if pubsector == 0 & ddc_trns_in > ${maxShareLabrIncTransport}*yt_labr_in & ddc_trns_ri == 1  


		* Rental 
			g ddc_rent_ri = (yt_rent_in > 0 & formal == 1 & taxResidence == 2)
			g ddc_rent_in = 0
			replace ddc_rent_in = min(yt_rent_in,${ddcValue_rent}) if ddc_rent_ri == 1  //9 replacements

	*** Scale ***

		foreach var in $deducList{
			disp "Survey total (million NIS): `var'"
			qui sum ddc_`var'_in [w = weight]
			loc `var'_svy = r(sum)
			disp ``var'_svy'/1e6
		}


	* For those vars without admin numbers, set the scaling factor to 1 by making the admin total = survey total 
		foreach var in dont rent disb{
			global ddcAdmin_`var' = ``var'_svy'
			disp ${ddcAdmin_`var'}/1e6
		}
		
		foreach var in $deducList{
			if $scale == 1{
				loc scalar_`var' = (${ddcAdmin_`var'}/${cons_admn})/(``var'_svy'/${cons_svy})
				disp "Scalar: `var'"
				disp `scalar_`var''
				replace ddc_`var'_in = ddc_`var'_in*`scalar_`var'' if `scalar_`var'' != . 
				
				disp in red "Scaled survey total (million NIS): `var'"
				qui sum ddc_`var'_in [w = weight]
				loc `var'_svy = r(sum)
				disp ``var'_svy'/1e6
			}
		}


	*** b) Subtract off deductions from income 
	*********************
		
		g deductions = 0 
		foreach var in $deducList{
			replace deductions = deductions + ddc_`var'_in
		}

		g yt_dedc_in = max(0, yt_in - deductions) // personal exemption for PIT purpose
		replace deductions = yt_in - yt_dedc_in
		assert deductions >= 0 


	*** c) Calculate GROSS wage after PIT 
	*********************
		g dtx_pitx_in = 0 
	* Palestine 
		dirtax yt_dedc_in, grossinput rates(`rates') tholds(`thresholds') gen(ynt_dedc_in_1)  		//Recover gross wage from net wage	
		dirtax yt_dedc_in, netinput rates(`rates') tholds(`thresholds') gen(ygt_dedc_in_1)  		//Recover gross wage from net wage	
		
		replace dtx_pitx_in = yt_dedc_in - ynt_dedc_in_1 if formal == 1 & net == 0 & taxResidence == 1
		replace dtx_pitx_in = ygt_dedc_in_1 - yt_dedc_in if formal == 1 & net == 1 & taxResidence == 1
		assert dtx_pitx_in >= 0 

		replace dtx_pitx_in = dtx_pitx_in - ddc_pens_in if formal == 1 & taxResidence == 1  // Add in the pension contributions tax credit 
		replace dtx_pitx_in = 0 if dtx_pitx_in < 0 

	* Israel  
		dirtax yt_dedc_in, grossinput rates(`rates_ej') tholds(`thresholds_ej') gen(ynt_dedc_in_2)  //Recover gross wage from net wage	
		dirtax yt_dedc_in, netinput rates(`rates_ej') tholds(`thresholds_ej') gen(ygt_dedc_in_2)  	//Recover gross wage from net wage
		
		replace dtx_pitx_in = yt_dedc_in - ynt_dedc_in_2 if formal == 1 & net == 0 & taxResidence == 2
		replace dtx_pitx_in = ygt_dedc_in_2 - yt_dedc_in if formal == 1 & net == 1 & taxResidence == 2
		assert dtx_pitx_in >= 0

		g dtx_pitx_pi = (dtx_pitx_in > 0)
		
		qui sum formal [w=weight]
		disp r(sum)/1e3 //369 vs XX in 2016 

		qui sum dtx_pitx_pi [w=weight]
		disp r(sum)/1e3 //49 vs. xx in 2016 

		qui sum dtx_pitx_in if taxResidence == 1 [w=weight]
		disp r(sum)/1e6 //330.6 vs 220 in 2016  

		g credits = 0 //MGH: placeholder for tax credits 

	* Gross income
		* After deductions  
			g ygt_wage_in = yt_wage_in
			replace ygt_wage_in = yt_wage_in + ddc_pens_in + dtx_pitx_in if net == 1

		save "${temp}pit.dta", replace
