* FUEL EXCISES *
***********************************************************************************************************

/* 
	We didn't have information about excise rates in Palestine, so we use the Israeli rates - but these shouldn't be very different. 
	For the ones that we had information for both Israel and Palestine, the rates were very similar
*/

	global code_gaso 3405
	global code_dies 3406
	global code_kero 2907

	global petrSector 3

* Import fuel excise values in NIS per litre and turn to globals  

	import excel using "$inputs", clear sheet("itxFuel") firstrow
	keep if year == $year 

	levelsof(type), loc(fueltype)
	loc i = 1
	foreach lvl in `fueltype'{
		global excs_`lvl' = excs[`i']
		global price_wb_`lvl' = price_wb[`i']
		global price_ej_`lvl' = price_ej[`i']
		global weight_`lvl' = weight[`i']
		loc ++i
	}

	global pricePetr = $price_wb_dies*$weight_dies + $price_wb_gaso*$weight_gaso + $price_wb_kero*$weight_kero
	disp $pricePetr

	global pricePetrEJ = $price_ej_dies*$weight_dies + $price_ej_gaso*$weight_gaso + $price_ej_kero*$weight_kero
	disp $pricePetrEJ

	global excsPetr = $excs_dies*$weight_dies + $excs_gaso*$weight_gaso
	disp $excsPetr

*Note: Currently, we use Israeli excise rates and prices for BOTH West Bank and EJ, since the PA and ISR rates are similar
*Note: Excises rates for fuel products are about 50% of final consumer price in 2017

************************************
***A. CALCULATE INDIRECT EFFECTS****
************************************
*Note: Indirect Effects calculated for West Bank only

	use "${io}io.dta", clear

	g fixed = 0		
	foreach sec in $fixprice {
		replace fixed = 1 if sectorCode == `sec'  
	}

	g shock = 0 // 
		replace shock = ((($pricePetr+$excsPetr)/$pricePetr)-1) if sectorCode == $petrSector //gasoline

	g shockEJ = 0 // 
		replace shockEJ = ((($pricePetrEJ+$excsPetr)/$pricePetrEJ)-1) if sectorCode == $petrSector //gasoline 

	tab shock //-0.31

	preserve
		
		costpush sector_*, fixed(fixed) price(shock) genptot(excs_tptr) genpind(excs_iptr) fix
		list excs_tptr excs_iptr

		keep sectorCode excs_*
		sort sectorCode	

		tempfile indEffects		
		save `indEffects'

	restore 

		costpush sector_*, fixed(fixed) price(shockEJ) genptot(excs_tptr_ej) genpind(excs_iptr_ej) fix
		list excs_tptr excs_iptr

		keep sectorCode excs_*
		sort sectorCode	

		tempfile indEffectsEJ		
		save `indEffectsEJ'
		merge 1:1 sectorCode using `indEffects', assert(match) nogen

		tempfile indEffectsWB		
		save `indEffectsWB'

	sum excs_iptr excs_iptr_ej //3.1% vs. 3.4%


* Prepare dataset 
	use "${temp}cons.dta", clear   //, assert(match) nogen 
	merge m:1 sectorCode using `indEffectsWB' //, assert(match) nogen
	drop if _merge == 2 
	drop _m

*B1: DIRECT EFFECTS
*Calculate quantities
*Note: Currently using Israeli prices. [Check if we should differentiate WB vs EJ and ensure consistency with fuel subsidies dofile prices]
	
	//Calculate total quantity consumed by dividing total expenditure by the price per liter 

	foreach type in gaso dies kero{
		g q_`type' = 0
		replace q_`type' = purc/${price_wb_`type'} if region == 2 //WB
		replace q_`type' = purc/${price_ej_`type'} if region == 2 & gov_ej == 1 //EJ

		g itx_dptr_`type'_hh = 0
		replace itx_dptr_`type'_hh = q_`type'*${excs_`type'} if item == ${code_`type'}  
	}

	g itx_iptr_hh = 0
		replace itx_iptr_hh = (purc/(1 + excs_iptr))*excs_iptr if region == 2 //West Bank only
		replace itx_iptr_hh = (purc/(1 + excs_iptr_ej))*excs_iptr_ej if region == 2 & gov_ej == 1 //West Bank only

	egen itx_dptr_hh = rowtotal(itx_dptr_gaso_hh itx_dptr_dies_hh itx_dptr_kero_hh) 
	assert itx_dptr_hh == 0 & itx_iptr_hh == 0 if region == 1
 
	egen itx_tptr_hh = rowtotal(itx_dptr_hh itx_iptr_hh) 
	

	collapse (sum) itx_tptr_hh itx_dptr_hh itx_iptr_hh, by(hhid weight)
	
	save "${temp}itx_excs.dta", replace  //4,373 


*B3: TOTAL EFFECTS
	qui sum itx_tptr_hh 
	disp r(sum)/1e6  //13.1 

	sum itx_tptr_hh  //mean = 2952  

	qui sum itx_tptr_hh [w = weight]
	disp r(sum)/1e6  //2921

	qui sum itx_dptr_hh [w = weight]
	disp r(sum)/1e6 //1173 

	qui sum itx_iptr_hh [w = weight]
	disp r(sum)/1e6 //1748
