****************************************************
* Direct transfers 
****************************************************
	/* Eligible households receive a monthly allowance of between ILS 250 to ILS 600 paid on a quarterly basis. */

/* Notes
There are four main types of SP programs; 1- Cash Transfer Program (CTP) 2- Cash Assistance to Martyrs' Families 3- Cash Assistance to Discharged Government Employees 4- Emergency Cash Assistance (for women)

	1) CTP = Largest 
			Budget=518.37 million NIS which is 63% of MoSD budget. Allocation rule = PMTF
			Process: based on PMTF score hh are sorted into categories relative to the extreme and national poverty lines. Priority=below extreme PL
			MoSD estimated the extreme poverty line at NIS 1,970 per month and the national poverty line at NIS 2,470 per month for a family of two adults and three children
			The PMTF thresholds were 6.39 (equivalent to the extreme poverty line) and 6.57 (equivalent to the national poverty line)
			
			Transfer mechanism: quarterly payment NIS 750-1800 with the specific amount determined by the PMTF and hh size.
			Esimated Avg. monthly transfer = NIS 375 to NIS 450
			No. of beneficiaries = 110,272 hh in 2017 (72,166 in Gaza and 38,106 in the West Bank), constituting 687,435 individuals (492,634 in Gaza and 194,801 in the West Bank)
			Mapping:
			Location information and hh size (including by gender) = cover
			Section 5:	Q:1 C01 receiving assistance (clubbed together type of assistance from any party (Cash, food, work, medicine, educational assistance). Recall monthly
						Q:2 C02 amount of assistance (clubbed together). Recall monthly
			Section 6: Q I-101, I-102, I103: hh income code 09 social aid		
						Q I-115: Aid in kind and in cash received from Government and non-government sources (data is both monthly and annually)
	2) Martyr's families:
			criteria: shouldn't be receiving cash assistance from Foundation for the Families of Martyrs and Wounded
			Benefit: 157 families received about NIS 1,688,343
			Mapping: identification of Martyr family Section 5: Q C10 "Any family member was exposed  to violence by the occupation( wounded / Martyrs / torture)" but it is clubbed together
			No way to identify if they have been receiving cash assistance from Foundation for the Families of Martyrs and Wounded

	3) Discharged Govt. employees:
			Mapping: employment status = tab 1 section 3: L1 status of employment and L6 and L9 for to determine Govt employment

	4) Emergency cash assistance for women

*/

global maxFreqCTP = 4
global minPaymentValue = 250
global maxPaymentValue = 750 // 750 + 550 = 1300 - comes from an email from Samira 

*===============================================================================
	* SECTION A: Prepare social protection dataset
*===============================================================================
use "${temp}hous.dta", clear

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

	collapse (sum) govt_value_12m, by(hhid id00 weight type)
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

	save "${temp}dtr.dta", replace 


use "${temp}dtr.dta", clear 

collapse (sum) dtr_ctpx_hh pen_mrty_hh dtr_othr_hh [pw=weight]
export excel "$outputs", sheet(dtr_raw) sheetmodify first(variables) 	
	
