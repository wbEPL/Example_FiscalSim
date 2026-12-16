





******************************************************
* Property tax 
******************************************************

/*ASSUMPTIONS & LIMITATIONS:

 - We only allocate property tax to those individuals living in their dwelling, because we cannot match properties that are rented to owners.
 - If it's inhabited by the owners: the tax is calculated based on the area of the land, the building area and the number of floors. 
  - We don't know the exact equation for calculating tax for owners, and so we take total tax collected in the municipality, divided by total area 


	1) Dwelling:
	
	As per law, the property tax is paid only by owners, all property whether the property is rented, prepared for rent, or inhabited by the owners.
	But the value of the tax varies depending on the occupancy status.
		
		a. If it is rented: according to the lease contract, if the contract is not clear, according to the rent value prevailing in the area.
		b. If it is prepared for rent: the owner pays the tax value that is higher than the owner and less than the lessor because he does not use it for the purpose of housing.
		c. If it's inhabited by the owners: the tax is calculated based on the area of the land, the building area and the number of floors.

	In our model: we are considering only owners as tax payers
		a. we are taking annual rental value to calculate the tax. For this we used h9 variable and not hh_type0. There is huge variation in response of both questions and using hh_type0 leads to zero property tax amount
		b. we don't have information about lease contract in the survey and details are not clease so we are using Annual rental value here as well
		c. we have i) number of floors ii) area of dwelling information in the survey so we will use annual rental value here as well

	2) Land:
	
		We calculated tax on the basis of valuation Amounts represented as the average value per square meter of property.
		However the valuation amounts for some municipalities seems very high and varies a lot for several reasons (commercial area, industrial etc.). 
		ARV effects the pricing as well.
		Government has classified the municipalities into five categories (A, B, C, D, and E) based on above factors.
		We were told that "valuation value is the average value prevailing in each municipality".
		This is not clear. Average value irrespective of the area?
		For now we have modelled with the assumption that it is Average value per square meter. 

			The law imposes a tax on property of 17 percent of rental value for buildings and 10 percent for unconstructed land; after 
		a 20 percent deduction of the value of the contract as consumption allowance, and 0.006 percent of the selling value of lands without buildings.

*/


	global propPath "$data\data_in\dtx\"
	
	global landTaxRate 0.1
	global landTaxablePercentage 0.06
	global builTaxRate 0.17 
	global builDepreciationRate 0.2 
	global landValueShare = 0.2  //Assume 80% home value and 20% land value based on this source: https://www.weekand.com/home-garden/article/land-value-vs-home-value-18021735.php

	tempfile municipalCodes taxpayers collections evaluations 
	
* A.1 - Clean crosswalk to match CITY_ID (used in property tax administrative data) to id02 (used in PECS)
	import excel "${data_raw}\MunicipalCodes_v3.xlsx", firstrow clear

	save `municipalCodes' 	

* A.2 - Import 2017 property tax administrative data

	// Number of property tax payers in 2017
	import excel "${data_raw}\PropertyTaxPayers_2017-2023.xlsx", sheet("2023eng") firstrow clear
	ren *, lower
	keep city_id numberofpropertytaxpayers
	drop if city_id == . //102 
	ren numberofpropertytaxpayers taxpayers
	recode taxpayers (.=0)
	save `taxpayers'
	
	
	// Total property tax collections in 2017
	import excel "${data_raw}\Tax_Collection_2017-2024.xls", sheet("Collections_2017_2024") firstrow clear
	
	ren *, lower
	ren (j cityno) (tax city_id)	
	keep city_id tax
	destring tax, replace
	count  //86 
	save `collections'
	replace tax = 0 if tax == . 
	
	// 2017 property valuation data
	import excel "${data_raw}\Evaluation Amount 2017-2025.xlsx", sheet("eng") firstrow clear
	ren *, lower
	drop if cityno == . 
	destring(n), replace 
	keep cityno n
	ren (cityno n) (city_id evaluation) 
	count //97 

	save `evaluations'

* A.3 - Merge crosswalk codes with 2023 property tax administrative data
	use `municipalCodes', clear
	merge 1:1 city_id using `taxpayers', nogen
	merge 1:1 city_id using `collections', nogen
	merge 1:1 city_id using `evaluations', nogen 
	*drop if missingLocality == 1 | missingSurvey == 1  
	
	qui sum taxpayers 
	disp r(sum) //356 th vs. 353.6 th (2016) 
	
	qui sum tax 
	loc tax_total = r(sum) 
	disp `tax_total'/1e6  //32.2 

	qui sum evaluation
	loc totValuation = r(sum)
	disp `totValuation'/1e6  //318.3 m

* A.4 - Identify core set of municipalities that collect property tax

	g dtx_prop_rc = (tax != 0)  //84 cities have a full set of data 
	count if dtx_prop_rc == 1  //48 

* A.5 - Collapse property tax administrative data and indicator to level of PECS locality ids
	collapse (sum) taxpayers tax evaluation (max) dtx_prop_rc, by(locality) 

	tempfile admin 
	save `admin'

* A.6 - Merge indicator for municipality property tax collection with PECS cover sheet data
	use "${data_raw}\hous.dta", clear
	ren governorate gov_code
	merge m:1 locality using `admin', nogen keep(1 3)
	recode taxpayers tax evaluation dtx_prop_rc (.=0)
	lab var dtx_prop_rc "HH located in a municipality that collects property tax"	
	
* C.1 - Municipality property tax collection
	tab dtx_prop_rc, m // about 33.75% of HHs live in municipalities that collect property tax
	tab dtx_prop_rc region, m				

	tab hh_owner, m
	tab hh_type if hh_owner == 1, m
	sum annImpRent	
	
	
	
	
	
	
	
*===============================================================================
	* SECTION D: Property tax estimation
*===============================================================================

* D.1 - Estimate property tax paid by household	on building (annual rental value * 20% deduction * 17% tax)
	ren (taxpayers tax evaluation) (taxpayers_lc tax_lc evaluation_lc)
	assert evaluation_lc >= 0 
	recode area_buil area_land (.=0)

	g dtx_prop_ph = (hh_owner == 1 & region == 2 & gov_ej == 0 & dtx_prop_rc == 1)

	tempvar area_land_weighted
	g `area_land_weighted' = area_land*weight
	replace `area_land_weighted' = 0 if dtx_prop_ph == 0
	bysort locality: egen area_land_lc = total(`area_land_weighted')  //calculate the total square metrage per municipality 


/* Estimate a value per square metre of land, based on administrative valuations by locality, and apply this value to the size of the land owned by each household ///
	(this should overestimate the value per square metre, because it distributes the total value to the land, rather than a portion of it); */
		

	g valuePerM2 = 0 
	replace valuePerM2 = (evaluation_lc*$landValueShare)/area_land_lc if evaluation_lc > 0 & area_land_lc > 0 & dtx_prop_ph == 1
	*replace valuePerM2 = 10 if valuePerM2 > 10 //cut off at 10, because the rest seems to be outliers. 
	sum valuePerM2 [w=weight]

	g landValuation_hh = area_land*valuePerM2*dtx_prop_ph
	g landValuation_weighted_hh = area_land*valuePerM2*dtx_prop_ph*weight


/* Check that this adds up to the total land valuation */
	qui sum landValuation_hh [w=weight]
	disp r(sum)/1e6  //63.6 mil 

	bysort locality: egen landValuation_lc = total(landValuation_hh)
	bysort locality: egen landValuation_weighted_lc = total(landValuation_weighted_hh)

	*hist valuePerM2 [w=int(weight)]
	*hist valuePerM2 [w=int(weight)] if valuePerM2 < 1000


	/* Reduce the rental value because:  
		//According to the background note: 
			This rental valuation should be responsive to changes in market conditions but has not been changed for most municipalities since 1988.

		As a result, I take the imputed rent as a share of total imputed rent for each locality, and apply that to the total valuation for each locality in the administrative data.
			This shrinks the rental values to 1988 levels.  
	*/

	* Calculate total imputed rent by municipality, weighted 
		tempvar annImpRent_weighted totRentShare_lc
		g `annImpRent_weighted' = annImpRent*weight
		bysort locality: egen annImpRent_lc = total(`annImpRent_weighted')

	qui sum annImpRent [w=weight] 
	loc totRent = r(sum)
	disp `totRent'/1e6
	g rentShare_hh = 0
	replace rentShare_hh = annImpRent/annImpRent_lc if annImpRent > 0 & annImpRent_lc > 0  //share of each household's imputed rent, in total imputed rent for the locality 
	assert rentShare_hh != . & rentShare_hh <= 1 & rentShare_hh >= 0
	sum rentShare_hh

	qui sum rentShare_hh [w=weight]
	disp r(sum) //208

/*
	bysort locality: egen totRentShare_lc = total(rentShare)
	sum totRentShare_lc  //check that this does not go over 1 
*/
	

	* Calculate 

* Subtract the value of the land from the total PROPERTY valuation
	g builValuation = rentShare_hh*evaluation_lc*(1-$landValueShare)  //total rental value according to the municipality 
	sum builValuation
	
	qui sum builValuation [w=weight]
	disp r(sum)/1e6 //330 - correct. 


	qui sum builValuation [w=weight]
	disp r(sum)/1e6 //316.7 - correct.

	assert builValuation >= 0 
	g dtx_prop_buil_hh = builValuation*(1-$builDepreciationRate)*$builTaxRate*dtx_prop_ph
	sum builValuation
	assert dtx_prop_buil_hh >= 0 
	g dtx_prop_land_hh = landValuation_hh*$landTaxablePercentage*$landTaxRate*dtx_prop_ph
	egen dtx_prop_hh = rowtotal(dtx_prop_buil_hh dtx_prop_land_hh)

	qui sum dtx_prop_ph [w=weight]
	disp r(sum) //267.5 th - this is 80% of the number of taxpayers according to the administrative data. 


*D3. Save dataset for analysis
	collapse (max) dtx_prop_ph (sum) dtx_prop_hh dtx_prop_buil_hh dtx_prop_land_hh, by(hhid weight gov_code)

	assert dtx_prop_hh >= 0 
	br if dtx_prop_hh < 0 

	qui sum dtx_prop_hh [w=weight]
	disp r(sum)/1e6  //26.7

	qui sum dtx_prop_buil_hh [w=weight]
	disp r(sum)/1e6  //43.2

	qui sum dtx_prop_land_hh [w=weight]
	disp r(sum)/1e6  //1.5
	
	
	
	ren hhid hh_id
	gen prop_tax = dtx_prop_hh

save "${data_raw}\dtx_prop.dta", replace
