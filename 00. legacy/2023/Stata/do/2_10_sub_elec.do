*Electricity Subsidy*
******************************************************* 
* Subsidy per kwh = tariff - cost of electricity production per kWh

	* We have information about Cost of purchase for Palestinian DISCOS for 2016-17 per kWh. It is NIS 0.53– 0.56 (US$0.14–0.15) per kWh
	* Assume that distribution margin is 20%
    * Assume all the domestic consumers are single phase
	* Subsidy = cost of electricity purchase by DISCOs + 20% (assumed) distribution margin and tariff paid by the consumers
	
/*					Consumption slab				Price (NIS per KWH)			Subsidy (NIS per kWh) difference between tariff and cost (NIS 0.636)		
		
			Between 1 and 160 KWH per month				0.458						0.178
			Between 161 and 250 KWH per month			0.4938						0.1422
			Between 251 and 400 KWH per month			0.5695						0.0665
			Between 401 and 600 KWH per month			0.6089						0.0271
			More than 600 KWH per month					0.6731					   -0.0371
			Source: WB estimates based on range of cost of provision, and tariffs from various reports */		

*Limitations: 	*it is assumed that cost of provision of electricity by all DISCOs to all the domestic consumer is NIS 0.636
				*it is assumed that this cost does not include any circular debt, maintenance cost and arrears and leakages
				*it is assumed that price of electricity (paid by the consumer) is without any component of fixed cost 
				*it is assumed that the subsidy did not change throughout the year and cost remains the same

*/
*-------------------------------------------------------------------------------

*DOFILE: Electricity subsidy- consumption data 2017-18, slab structure 2017-18*/


/* MG: average monthly electricity consumption has gone from 186 NIS per month to 2.46 NIS per month, while the maximum has increased from 2000 to 3015 */ 

	global codeElec 2903
	global vatRate 0.16

* Read in the electricity tariff structure 

	import excel using "$inputs", clear sheet("subElec") firstrow
	keep if year == $year

	levelsof(bracket), loc(bracketlist)
	loc i = 1
	foreach n in `bracketlist'{
		global price`n' = price[`i']
		global maxQty`n' = maxQty[`i']
		global sub`n' = sub[`i']
		loc ++i
	}

* Generate the maximum expenditure on electriciy by bracket 
	// (price of slab * max consumption of slab) * 16%(VAT)

	global maxExp0 = 0
	global maxQty0 = 0
	foreach n in `bracketlist'{
		global maxExp`n' = ${price`n'}*${maxQty`n'}*(1+${vatRate})
		disp "At  ${maxQty`n'} kWh per month, the maximum expenditure per month is ${maxExp`n'}"
	} 

*===============================================================================
	* SECTION A: Prepare Electricity Subsidy dataset
*===============================================================================

	use "${temp}cons.dta", clear 

	g elec = (item == $codeElec)
	g mvalue_elec = mvalue*elec
	summ mvalue_elec  // NIS-2.46 vs. 186

	qui sum mvalue_elec [w=weight]
	disp r(sum)/1e6  //210.7 (2023) vs. 154.4 (2016)


*-------------------------------------------------------------------------------
* PART 2: Compute subsidies
*-------------------------------------------------------------------------------
*Calculate quantities
	*i) Limitation: there is no break-down of the tariff structure component therefore we don't have information if any applicable adjustments and taxes are included or not
	*ii) Assumption: tariff structure is with all tariff adjustments (FPA or QTA or any other applicable) and WITHOUT any tax.
	*iii) As a result of above assumption, taxes are added to the price 
	*iv) Assume volumetric structure

* Back-out the quantity of electricity consumed using the tariff structure 
	g qty_elec = 0
	g sub_elec_hh = 0

	
	foreach n in `bracketlist'{
		loc l = `n'- 1
		replace qty_elec = mvalue_elec*12/(${price`n'}*(1+${vatRate})) if mvalue_elec <= ${maxExp`n'} & mvalue_elec > ${maxExp`l'}
		replace sub_elec_hh = qty_elec*${sub`n'}  if mvalue_elec <= ${maxExp`n'} & mvalue_elec > ${maxExp`l'}
	}

	*listsome qty_elec mvalue_elec if mvalue_elec != 0  
	g sub_elec_rh = (mvalue_elec > 0)

	qui sum qty_elec [w=weight]
	disp r(sum)/1e9  //3.6 bil. vs. 2.7 (2016)

	qui sum sub_elec_hh [w=weight]
	disp r(sum)/1e6  //376.2 mil. vs. 223 (2016) 


* Where there is a negative subsidy, set the sbsidy to zero
	replace sub_elec_hh = 0 if sub_elec_hh < 0
	assert sub_elec_hh >= 0

* Collapse to the household level, and save the dataset 
	collapse (max) sub_elec_rh (sum) sub_elec_hh, by(hhid weight)
	isid hhid
	save "${temp}subElec.dta", replace


*******************************************************
* End 
*******************************************************
