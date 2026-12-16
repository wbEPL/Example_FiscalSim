


// Data Preps - West Bank. 




	* VAT 
	tempfile io IOxSurveyItem VAT_rates zeroratedshare
	global split_sectors inlist(sectorCode,1,6,9,10,12,13,15,16)
	global codeGifts inlist(item,4507,4508,4513)
	global ex_sectors inlist(sectorCode,14)
	global missingSectors "3 11 13"

* PIT deduction items 
	global codeTransport "inlist(item,3501,3502)"  			// Should we include student transportation here? 3520 and 3529? 
	global codeHouseLoanInterest "inlist(item,4302)" 		// Interest on loans to build a house 
	global codeDonations "inlist(item,4507,4519,4520)"		// Zakhat and charities; Charity; Alms
	global codeTertiaryEducation "inlist(item,3803,3804)"  	// Community college tuition; University tuition 
	global codeTaxes "inlist(item,4412,4415,4416)"			// Cash taxes, education tax; roof tax
	global codeLifeInsurance "inlist(item,4503)"			// Life insurance - MG: should this be only life insurance, or also other types of insurance? 
	
	
	
	use "${data_raw}\indv.dta", replace 
		merge m:1 hhid using "${data_raw}\hous.dta", nogen 
		merge 1:1 hhid pid using "${data_raw}\incm.dta", nogen
	
preserve 		
	use "${data_raw}\hous.dta", clear 
*	keep if region ==2
		drop *_txt_*
		reshape long a03_1_ a03_2_ a03_3_ a03_4_, i(hhid) j(id)
		ren (*_) (*)

		ren (a03_1 a03_2 a03_3 a03_4) (type value_12m source freq)
		g seasonal = inlist(freq,4,5)  //

		recode freq (1 7 =0) (6 = 1) (2=52) (3=12) (4=4) (5=2) /* Note that I exclude emergency assistance */

		drop if type == . 
		g public = (source == 1)

		lab def type_lbl 1"Cash" 2"Food" 3"Job Opportunities" 4"Food parcels/vouchers" 5"Emergency Aid" 6"Orphan sponsorship" 7"Purchase voucher coupons" ///
			8"Treatment/medicine" 9"Clothes" 10"Martyr compensation" 11"Health insurance" 12"School feeding" 13"Electric charging" 14"Shelter" 15"Fee exemption" ///
				16"Disabled allowance" 17"Elderly allowance" 18"Other", replace 
			lab val type type_lbl

		assert !mi(public)
		
		numlabel, add
		tab type if public == 1 [w=int(weight)]

		g govt_value_12m = value_12m*public 
		recode govt_value_12m (.=0)

		qui sum govt_value_12m if type == 1 [w=weight] //& freq < 3 
		disp r(sum)/1e6 //542.6 

		g govt_value_avg = 0
		replace govt_value_avg = govt_value_12m/freq if type == 1

		tab govt_value_avg [w=int(weight)]

		replace type = 19 if type == 1 & seasonal == 1 //freq <= $maxFreqCTP & govt_value_avg <= $maxPaymentValue & govt_value_avg > $minPaymentValue  //recode as the CTP if it fits the parameters specified..            

		replace govt_value_12m = 0 if public == 0

		collapse (sum) govt_value_12m, by(hhid id00 weight region type)
		reshape wide govt_value_12m, i(hhid id00 weight) j(type)  
		sort hhid 
		recode govt_value* (.=0)

		ren (govt_value_12m1 govt_value_12m2 govt_value_12m3 govt_value_12m4 govt_value_12m7 govt_value_12m8 ///
				govt_value_12m10 govt_value_12m11 govt_value_12m13 govt_value_12m15 govt_value_12m16 govt_value_12m18 govt_value_12m19) 		///
				(dtr_cash_hh dtr_food_hh dtr_jobx_hh dtr_parc_hh 			///
					dtr_coup_hh dtr_medc_hh dtr_mrty_hh dtr_insr_hh 		///
						dtr_elct_hh dtr_educ_hh dtr_disb_hh dtr_othr_hh dtr_ctpx_hh)  	//5, 6, 9, 12, 14, 17 not included because there are no observations	
						
						
						
						
		foreach var of varlist dtr_*{
			qui sum `var' [w=weight]
			disp "`var' total (mil. shekel): " r(sum)/1e6
		}

		egen dtr_resd_hh = rowtotal(dtr_cash_hh dtr_food_hh dtr_jobx_hh dtr_parc_hh dtr_coup_hh dtr_medc_hh dtr_insr_hh dtr_elct_hh dtr_educ_hh dtr_disb_hh dtr_othr_hh)
		drop dtr_cash_hh dtr_food_hh dtr_jobx_hh dtr_parc_hh dtr_coup_hh dtr_medc_hh dtr_insr_hh dtr_elct_hh dtr_educ_hh dtr_disb_hh dtr_othr_hh
		ren dtr_resd_hh dtr_othr_hh
		egen dtr_hh = rowtotal(dtr_ctpx_hh dtr_othr_hh)
		ren dtr_mrty_hh pen_mrty_hh

	* Group the programmes by type
		foreach var of varlist dtr_*{
			g `var'_rh = (`var' > 0)
			lab var `var' "$`var' (hh)"
			lab var `var'_rh "$`var' (rh)"
		}
		ren (*_hh_rh) (*_rh)

		qui sum dtr_ctpx_rh [w=weight]
		disp r(sum)/1e3   //90 vs. 108 thousand in the programme - looks very good.

		qui sum dtr_ctpx_hh [w=weight]
		disp r(sum)/1e6   //247.25 vs. 214 thousand in the programme - looks very good. 

		qui sum dtr_othr_hh [w=weight]
		disp r(sum)/1e6   // 488.5 vs. 1401

		qui sum pen_mrty_hh [w=weight]
		disp r(sum)/1e6   //0.6
		
		
		qui sum dtr_ctpx_rh [w=weight] if region==2
		disp r(sum)
		
		qui sum dtr_ctpx_rh [w=weight] if region==1
		disp r(sum)
		
		qui sum dtr_othr_rh [w=weight] if region==1
		disp r(sum)
		gen dtr_mrtyx_hh = pen_mrty_hh >0 & pen_mrty_hh!=. 
		
		qui sum dtr_mrtyx_hh [w=weight] if region==1
		disp r(sum)
		
keep if region ==2		
	collapse (mean) dtr_ctpx_rh dtr_othr_rh dtr_mrtyx_hh (sum) dtr_ctpx_hh pen_mrty_hh dtr_othr_hh, by(hhid)	
	
	ren hhid hh_id
	
	save "${data_int}/${CCC}_Temporal_pensions_direct_transfers_data.dta", replace
	
restore	
	
	global workingAbroad "inlist(workplace,4,7)|inlist(sectorEmployer,3,4,7)"  	// place of work = in another gov./abroad; employer is foreign private sector or government  
	global internationalBody "inlist(sectorEmployer,10,11)"						// Employer is UNRWA or an international body
	
	
	
	
	
	g formalEmployee = (unregistered == 0 & workingage == 1 & working == 1 & workertype == 1 & (writtenContract == 1 | pensionContributions == 1 | annualLeave == 1 | maternityLeave == 1) )   //formal employee 

	assert formalEmployee == 0 if workertype != 1
	qui sum formalEmployee [w=weight]
	disp r(sum)/1e3  //386 vs. 321 in 2016 
	assert formalEmployee == 0 if working == 0 | workingage == 0 / workertype == . | workertype != 1 


	tab formalEmployee taxResidence [w=int(weight)]
	
	drop formalEmployee
	merge 1:1 hhid pid using "${data_raw}\formal_2023.dta"  //merge in the formal variable generated using a probit estimation based on the 2017 Labour Force Survey
	*assert age < 10 if _merge == 1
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
/*
	foreach var in dont trns educ{
		g cons_`var'_in = yt_sh*cons_`var'_hh
	}
	
*/	

	
	replace workertype = 1 if workertype == . & pensionContributions == 1 

		g scheme_type = 0  
		replace scheme_type = 1 if taxResidence == 1 & under62 == 0 & region == 1 & pubsector == 1  //gaza - 0 observations 
		replace scheme_type = 2 if taxResidence == 1 & under62 == 1  //under55
				//Note that Scheme III is only for security services, which can't be identified, and so is not applied. 
		replace scheme_type = 4 if taxResidence == 1 & under62 == 0 & region == 2 & pubsector == 1  //WB - only 3 observations 
		replace scheme_type = 5 if taxResidence == 2
	
	
	
	
	
	ren (hhid pid yt_wage_in yt_self_in locality pensionContributions hlt_insr_ri) (hh_id p_id wage self_inc strata lab_pens med_ins)
	
		gen formal_wage = (wage >=0 & wage !=.)
		gen formal_self = (self_inc & self_inc !=. )
		bysort hh_id: egen double hh_size = count(p_id)
		
		gen study = . 
			replace study = 1 if edu_prep_ri ==1
			replace study = 2 if edu_basc_ri ==1
			replace study = 3 if edu_seco_ri ==1
			replace study = 4 if edu_tert_ri ==1
			
	
		
	
	global miss priv_trans_hh unem_ben other_ben hospital_days soc_pens priv_trans_hh cap_income_hh agri_inc_hh
	
	foreach var in $miss {
		cap gen `var' = 0
	}

	keep hh_id p_id hh_size weight age wage self_inc strata region formal_wage formal_self cap_income_hh agri_inc_hh priv_trans_hh lab_pens soc_pens unem_ben other_ben study med_ins hospital_days workertype edu_prep_ri edu_basc_ri edu_seco_ri edu_tert_ri school_publ yd_pc yd_pa pl_* yt_labr_in yt_prop_in yt_hh formal yt_sh scheme_type pcweight eqq eq23
	
	merge m:1 hh_id using "${data_presim}/ECEQ_PSE_household.dta", nogen 

	save "${data_raw}/${CCC}_FiscalSim_dem_inc_data_raw.dta", replace

	
// expenditure data 	
	* 3. Read in VAT rates 
*****************************************************************************
	import excel using "${data_raw}\inputs.xlsx", sheet("itx_vat_cust") cellrange(A1:P924) firstrow clear
	recode durables ownc rent_imp vat_* zero_* exempt_* duty_rate* (.=0) 
	ren pecs_code_2023 item
	save `VAT_rates'


*  Survey consumption data 
*****************************************************************************
	use "${data_raw}\Mproduct_list@NIS", clear // I had to change the name of the data file here: Madi 
	g hhid = id00
	merge m:1 hhid using "${data_raw}\hous.dta", keepusing(region gov_ej weight dec_wb_yd hh_owner yd_pc yd_pa dec_yd pl_* hhsize eqq eq23 locality) assert(match) nogen  //Merge with dataset that has welfare indicators
	g decile_expend = dec_wb_yd  //rename this to match the informality dataset
	merge m:1 decile_expend using "${data_raw}\avg informality for PSE_v2.dta", nogen 
		/* Merge with informality estimates by decile. We only merge for WB, because we assume there is no VAT paid in Gaza. */
	sort item
	merge m:1 item using `VAT_rates', keep(match) nogen      //merge in VAT rates - 46 item codes that aren't included, and have no description
	

		g gifts = $codeGifts
	g purc = 0 
		replace purc = mvalue*12 if region == 2
			replace purc = 0 if durables == 1 | ownc == 1 | rent_imp == 1 | gifts == 1

* Prepare consumption variables for PIT calculation 
	foreach var in trns hous dont educ taxs insl{
		g cons_`var'_hh = 0
	}
	replace cons_trns_hh = purc if $codeTransport   
	replace cons_hous_hh = purc if $codeHouseLoanInterest   //with a maximum of 4,000 Shekel annually   
	replace cons_dont_hh = purc if $codeDonations  //4507 = zakhat & charities (in cash); 4519 = charity; 4520 = alms 
	replace cons_educ_hh = purc if $codeTertiaryEducation 
	replace cons_taxs_hh = purc if $codeTaxes
	replace cons_insl_hh = purc if $codeLifeInsurance

	g dtx_taxs_ph = (cons_taxs_hh > 0)
		
	g purc_frml = 0 
	g purc_infr = 0  
	replace purc_frml = purc*(1-inf_mkt) if region == 2
	replace purc_infr = purc*(inf_mkt) if region == 2
	assert purc == 0 if region == 1 
	
	
	gen hh_id = hhid
	gen exp_value = purc_frml
	
	
	* Generate population weights 
		g pcweight = weight*hhsize
		g paweight = weight*eqq*eq23
		lab var paweight "Per adult equiv. weights"
	

	*gen int exp_form = 2 - place_purchase
	gen int exp_form = 1 // should be - share_informal_consumption // a temporal value. 
	gen exp_type = stata_code	

	isid hh_id exp_type exp_form
	assert !mi(exp_value)
	
	
	save "${data_raw}/${CCC}_FiscalSim_exp_data_raw.dta", replace 
	
	
	
	
	// preparing data for Toyota Trials
	* Transfers 
	
	
	use "${data_presim}/${CCC}_FiscalSim_dem_inc_data.dta" , clear
	
	merge m:1 hh_id using  "${data_int}/${CCC}_Temporal_pensions_direct_transfers_data.dta", nogen keep(1 3)
	
	recode dtr_ctpx_rh dtr_othr_rh dtr_mrtyx_hh dtr_ctpx_hh pen_mrty_hh dtr_othr_hh (.=0)
	
	g segment_1 = region
	g segment_2 = region
	g segment_3 = region
	
	g eleg_1 = dtr_ctpx_rh
	g eleg_2 = dtr_othr_rh
	g eleg_3 = dtr_mrtyx_hh

	
	forvalues i=1(1)3 {
		foreach var in progsort_`i' random_`i' PMT_`i' {
		cap gen `var'= 1
	}
	}
	
	
	
	
	