* Prepare consumption dataset for indirect effects and subsidy calculations 
*****************************************************************************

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


* 1. Prepare IO matrix 
 *****************************************************************************
* Read in WB matrix only, because we don't allocate VAT to Gaza
	
	import excel "${io}SAM2014 to IO_West Bank.xlsx", sheet("SAM (with notes)") cellrange(A4:S50) firstrow clear 
	
	* Keep only the relevant rows and variables  
		keep if _n >= 18
		g sectorCode = _n
		order sectorCode
		drop if sectorCode > 17 & sectorCode < 29
		drop A
		ren B sectorDescription

	* Rename the sectors to facilitate the augmentation 	
		loc i = 1
		foreach var of varlist Agriculturalproducts-Otherservices{
			ren `var' sector_`i'
			loc ++i
		}

	* Mark split sectors 
		g exempt_dummy = ${split_sectors}
		g exempt_share = 0
		replace exempt_share = 0.5 if exempt_dummy == 1 //In 2016 we assumed all split sectors were equally split. This could be improved on. 
		replace exempt_share = 1 if ${ex_sectors} 

	* Calculate Leontieff coefficients
		forval i = 1/17{
			replace sector_`i' = sector_`i'/sector_`i'[_N]
		}
		drop if sectorCode == 29  //delete the total column

	save "${io}io.dta", replace  //Save the non-augmented IO table for the non-VAT indirect taxes and subsidies 

	* Augment the IO 
		vatmat sector_*, exempt(exempt_dummy) pexempt(exempt_share) sector(sectorCode)

	* Finalise 
		gsort sectorCode -exempted
		g augSectorCode = _n
		order sectorCode augSectorCode 

	save "${io}ioAug.dta", replace //Save the augmented IO table for the VAT calculation

*2. Survey item to IO Mapping
*****************************************************************************

	import excel "${inputs}", sheet("io_item") cellrange(A1:B924) firstrow clear 
	ren sector augSectorCode
	ta augSectorCode if item == 2401
	replace augSectorCode = 10 if inlist(item,2104,105,1508) //imported cigarettes, imported wheat flour and imported chocolate mapped to Trade
	la var augSectorCode "Augmented IO sector code"
	la var item "Stata code"
	save `IOxSurveyItem'

* 3. Read in VAT rates 
*****************************************************************************
	import excel "${inputs}", sheet("itx_vat_cust") cellrange(A1:P924) firstrow clear
	recode durables ownc rent_imp vat_* zero_* exempt_* duty_rate* (.=0) 
	ren pecs_code_2023 item
	save `VAT_rates'


* 4. Survey consumption data 
*****************************************************************************
	use "${raw}mproduct_list@nis", clear
	g hhid = id00
	merge m:1 hhid using "${temp}hous.dta", keepusing(region gov_ej weight dec_wb_yd hh_owner) assert(match) nogen  //Merge with dataset that has welfare indicators
	g decile_expend = dec_wb_yd  //rename this to match the informality dataset
	merge m:1 decile_expend using "${io}avg informality for PSE_v2.dta", nogen 
		/* Merge with informality estimates by decile. We only merge for WB, because we assume there is no VAT paid in Gaza. */
	sort item
	merge m:1 item using `VAT_rates', keep(match) nogen      //merge in VAT rates - 46 item codes that aren't included, and have no description
	merge m:1 item using `IOxSurveyItem', keep(match) nogen  //merge in IO sectors - 46 item codes that aren't included, and have no description
		/* Waiting for information on codes that don't have a description. Drop for the moment. */
	merge m:1 augSectorCode using "${io}ioAug.dta", keepusing(sectorCode) //assert(match) nogen
		drop if _m == 2 
		drop _m 
	
	g gifts = $codeGifts

	keep hhid id00 region gov_ej weight item sectorCode augSectorCode mvalue share_informal_consumption self_cons_share inf_mkt ///
		description_2023 vat_isr zero_isr exempt_isr vat_pa zero_pa exempt_pa durables ownc rent_imp gifts duty_rate*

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
	
save "${temp}cons.dta", replace

* Prepare consumption data variables for the PIT calculation 

	 use "${temp}cons.dta", clear 

		collapse (sum) cons_*, by(hhid weight)
		g dtx_taxs_ph = (cons_taxs_hh > 0)

	tempfile consumption
	save `consumption' 

use "${temp}hous.dta", clear 
	
	merge 1:1 hhid using `consumption', assert(match) nogen

* Dwelling 
	lab var hh_type "Type of hh unit"
	*lab var h3 "Type of occupancy"
	lab var hhFundingSource "Main source of funding for acquisition"
	lab var loanSource "Source of loan"
	lab var paymentsComplete "Payments completed [1=Yes,0=No]"
	lab var hous "House type: villa / traditional housing"
	lab var hh_owner "House is owned"
	*g purchased = inlist(h4,2,3,4,5)   //personal building or purchased by a broker. Assuming the former means the person built it themselves and gthe latter means they bought it themselves, through a broker. 
	lab var hous_paym "Ongoing housing payments"

save "${temp}hous_cons.dta", replace


		qui sum yd_pa [w=weight*eqq*eq23]
		global cons_svy = r(sum)
		disp $cons_admn/1e6  //8 trill 
		disp ${cons_svy}/${cons_admn}  //roughly 45% coverage 

* 5. Calculate zero-rated share by IO sector (for calculation of indirect effects)
*****************************************************************************
	
	use "${temp}cons.dta", clear 
	keep hhid weight region gov_ej augSectorCode mvalue vat* zero* exempt* 

	
	*  
	* Calculate the zero-rated share 
	* Sum all non-exempt purchases 
		qui sum mvalue if region == 2 & exempt_pa == 0 & exempt_isr == 0
		disp r(sum)/1e6 //16.4 

		g wb_vx_mvalue = 0 
		g ej_vx_mvalue = 0 
		replace wb_vx_mvalue = mvalue if region == 2 & gov_ej == 0 & exempt_pa == 0 
		replace ej_vx_mvalue = mvalue if region == 2 & gov_ej == 1 & exempt_isr == 0
		lab var wb_vx_mvalue "Non-exempt consumption (WB, non EJ)"
		lab var ej_vx_mvalue "Non-exempt consumption (EJ)"

	* Sum all zero-rated purchases
		g wb_zx_mvalue = 0 
		g ej_zx_mvalue = 0 
		replace wb_zx_mvalue = wb_vx_mvalue if zero_pa == 1
		replace ej_zx_mvalue = ej_vx_mvalue if zero_isr == 1
		lab var wb_zx_mvalue "Zero-rated consumption (WB, non EJ)"
		lab var ej_zx_mvalue "Zero-rated consumption (EJ)"

		qui sum wb_vx_mvalue
		disp r(sum)/1e6 //12.9 
		qui sum ej_vx_mvalue
		disp r(sum)/1e6 //3.9				

	collapse (sum) wb_vx_mvalue ej_vx_mvalue wb_zx_mvalue ej_zx_mvalue [pw=weight], by(augSectorCode) 

	* Add in missing sectors (3, 11, 13) 
		g newvar = 0 
		foreach n of numlist $missingSectors{
			expand 2 in l, gen(newvar`n')  	
			replace augSectorCode = `n' if newvar`n' == 1
			replace newvar = 1 if newvar`n' == 1
			cap drop newvar`n'
		}
		sort augSectorCode
		foreach var in wb_vx ej_vx wb_zx ej_zx{
			replace `var'_mvalue = 0 if newvar == 1
		}
		drop newvar

	foreach r in wb ej{
		g `r'_zxshare = 0
		replace `r'_zxshare = `r'_zx_mvalue/`r'_vx_mvalue if `r'_zx_mvalue > 0 
	} 

	keep augSectorCode *_zxshare

	save `zeroratedshare'

	use "${io}ioAug.dta", clear 
	merge 1:1 augSectorCode using `zeroratedshare' // 19 - 25
	foreach var of varlist *zxshare{
		replace `var' = 0 if `var' == . & exempt == 1
	} 

	* Code is wrong for the ej zero-rated share - swap it to the non-exempt sector (probably because I swapped the sorting order around in the Excel spreadsheet)
		replace ej_zxshare = 0 if sectorCode == 1 & exempted == 1
		replace ej_zxshare = 1 if sectorCode == 1 & exempted == 0

	save "${temp}IOxZeroratedshare.dta", replace 

