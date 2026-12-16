* Indirect fuel subsidies
***************************************************************************** 

/* 
	Notes: calculate of subsidies in 2016 comes from the background note. Values are in per liter
	*Note: Indirect Effects calculated for West Bank only
*/


* Set up parameters as globals for the calculation 

* Establish item codes for Petroleum products in the hh survey  
	global codeGaso 3405
	global codeDies 3406
	global petrlist "inlist(item,3405,3406,3407,3408)"
	global fixprice "2 3 5"
			//IO sectors that with imported share higher than 50% (e.g. tradable price likely not affected by indirect effects: Mining, Petroleum products and electricity)
	global petrSector 3 //sector 3 is the petroleum sector in the original (un-augmented) IO table


* Import fuel subsidy amounts and turn to globals  

	import excel using "$inputs", clear sheet("subFuel") firstrow
	drop if sub == . 
	destring(year weight), replace
	keep if year == $year 

	levelsof(type), loc(fueltype)
	loc i = 1
	foreach lvl in `fueltype'{
		global sub_`lvl' = sub[`i']
		global price_`lvl' = price[`i']
		global weight_`lvl' = weight[`i']
		loc ++i
	}
	
	disp $sub_gaso
	disp $sub_dies

	global pricePetr = $price_dies*$weight_dies + $price_gaso*$weight_gaso
	disp $pricePetr

	global subPetr = $sub_dies*$weight_dies + $sub_gaso*$weight_gaso
	disp $subPetr


* CALCULATE INDIRECT EFFECTS *
************************************

	use "${io}io.dta", clear 

	g fixed = 0		
	foreach sec in $fixprice {
		replace fixed = 1 if sectorCode == `sec'  
	}

	g shock = 0 // Shock= If subsidies were removed in what % would prices increase? (use consumer prices+ subsidy)
		replace shock = ((($pricePetr+$subPetr)/$pricePetr)-1) if sectorCode == $petrSector //gasoline
			//Multiply the shock by inflation to get the shock for 2023 in the absence of data 

	sum shock  
	
	drop sectorDescription
	costpush sector_*, fixed(fixed) price(shock) genptot(sub_tptr) genpind(sub_iptr) fix
	list sub_tptr sub_iptr

	keep sectorCode sub_iptr
	sort sectorCode	

	tempfile indEffects		
	save `indEffects'

	sum sub_iptr //average indirect effect=0.3% vs. 0.2% in 2016 



* Prepare dataset 

	use "${temp}cons.dta", clear 
	merge m:1 sectorCode using `indEffects' //, assert(match) nogen
	drop if _merge == 2 
	drop _m

* Calculate subsidies 

	//Calculate total quantity consumed by dividing total expenditure by the price per liter 
		g q_gaso = purc/$price_gaso 
		g q_dies = purc/$price_dies

		qui sum q_gaso [w=weight]
		loc gasoQuant = r(sum)

		qui sum q_dies [w=weight]
		loc diesQuant = r(sum)

		*disp `gasoQuant'/(`gasoQuant' + `diesQuant')  //52% - close enough  

	* Direct effects  
		g sub_dptr_hh = 0
		replace sub_dptr_hh = q_gaso*$sub_gaso if item == $codeGaso 
		replace sub_dptr_hh = q_dies*$sub_dies if item == $codeDies
		
	* Indirect effects 
		g sub_iptr_hh = 0
		replace sub_iptr_hh = (purc/(1-sub_iptr))*sub_iptr if region == 2 
		drop sub_iptr
			//Indirect effects calculated for West Bank only - but they should include Gaza also. This is something we could improve in the future. 
		assert !mi(sub_dptr_hh) & !mi(sub_iptr_hh)

	* Total 
		gen sub_tptr_hh = sub_dptr_hh + sub_iptr_hh

		replace sub_tptr_hh = 0 if region != 2
		
		collapse (sum) sub_*, by(hhid weight)

	save "${temp}subFuel.dta", replace


************************************
* End 
************************************


		qui sum sub_tptr_hh [w = weight]
		disp r(sum)/1e6  //228.8 vs. 110 in 2016 

		qui sum sub_dptr_hh [w = weight]
		disp r(sum)/1e6 //78.8 

		qui sum sub_iptr_hh [w = weight]
		disp r(sum)/1e6 //150.08 
