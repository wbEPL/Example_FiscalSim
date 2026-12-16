*********************************************
/* 
	* From Arden: 

	Offical poverty stats: 
		Palestine: 32.82%
		Gaza: 63.75%
		West Bank: 11.7%
		
		
		Adjusted by: Madi Mangan , 24/08/2026

	To add once I have the 2021 CPI: 2021 PPP poverty lines: USD 3.00, 4.20 and 8.30 in 2021 PPP 
*/



* Exchange rates [Source: https://prosperitydata360.worldbank.org/en/indicator/IMF+IFS+ENDA_XDC_USD_RATE]
	global JODtoUSD 0.71  
	global USDtoNIS 3.36
	global JODtoNIS = ${JODtoUSD}*$USDtoNIS
	disp $USDtoNIS  //3.36 vs. 3.85177 as of 20170101, source: xe
	disp $JODtoNIS  //2.3856 vs. 5.4465074246 as of 20170101, source: xe

* Consumption 
	global cons_admn = 17.682600*1e9 //Source: https://data.worldbank.org/indicator/NE.CON.PRVT.CN?view=map&locations=PS

* Inflation - these numbers are used to estimate a cost of electricity procurement for 2023 (inputs.xls file)  
	global cpi2017 = 110.982353210449219
	global cpi2023 = 121.898078918457031
	disp $cpi2023/$cpi2017  //1.0983555 



	use "${data_raw}\PSE_2023_PECS_v01_M_base.dta", clear 
		ren *, lower
		cap drop __0*

		merge m:1 id00 using "${data_raw}\cover.dta", keepusing(id01 id02) assert(match) nogen
		ren (id01 id02) (governorate_code locality)

		* Check poverty numbers 
			qui sum pov [w=weight]   //32.82 - matches
				disp r(sum)/r(sum_w)
			qui sum pov [w=weight] if region == 1 //63.74 vs. 64.75 (Gaza)
				disp r(sum)/r(sum_w)
			qui sum pov [w=weight] if region == 2 //11.69 vs. 11.70 (West Bank)
				disp r(sum)/r(sum_w)

		* Poverty Line:
			gen equivn = ((adults+(0.46*childs))^0.89)
			gen eq23 = ((2+(0.46*3))^0.89)
			gen eqq = (equivn/eq23)

		qui sum weight 
		disp r(sum)/1e6  //5.483449  [From Arden: a population total of 5.48m for 2023 is correct. WDI out of date.]

	* Rename the ID variables (keep the old variable in for merging)
		g hhid = id00
		g pid = d1

	* Generate the correct household size variable 
		bys hhid: egen hhsize = max(pid)

		g cpi2017= 121.898078918457031 / 110.982353210449219
		g icp2017= 2.06630659103394
		g pppConversion = cpi2017*icp2017

	* Generate the nominal consumption aggregate 
		g yd_hh = cons_hh*12  
		g yd_pa = yd_hh/eqq/eq23
		g yd_pc = yd_hh/hhsize

		g yd_ppp_pc = yd_pc/cpi2017/icp2017
		foreach pl in 215 365 685 {
			gen pl_`pl'= `pl'*365*pppConversion
		}
			//Source: PovertyPSEv2.do

		g pl_190 = 5.2*365
		g pl_320 = 8.7*365
		g pl_550 = 15*365
			//Source: https://databankfiles.worldbank.org/public/ddpext_download/poverty/33EF03BB-9722-4AE2-ABC7-AA2972D68AFE/Global_POVEQ_PSE.pdf

	* Generate population weights 
		g pcweight = weight*hhsize
		g paweight = weight*eqq*eq23
		lab var paweight "Per adult equiv. weights"

	* Collapse to household level 
		keep if pid == 1

		lab var hhid "Household ID"
		lab var id00 "Household ID = hhid"
		lab var locality "Locality"
		lab var governorate "Governorate"
		lab var region "Region [1=GZ/2=WB]"
		lab var yd_hh "Household consumption (nominal, hh)"
		lab var yd_pa "Household consumption (nominal, pc)"
		lab var pline_pc "National poverty line"
		lab var dpline_pc "Extreme poverty line ???"
		lab var hhsize "Household size"
		lab var weight "Household weights"
		lab var pcweight "Population weights"
		lab var rdef "Regional deflator ???"
		lab var pov "Poverty dummy [1=y,0=n]"
		lab var dpov "Extreme poverty dummy [1=y,0=n] ???"

		g pl_nat = pline_pc*12

	* Check poverty numbers 
		qui povdeco yd_pa [w=pcweight], varpl(pl_nat)
		disp "The national poverty rate is: " r(fgt0)*100  //32.84

		qui povdeco yd_pc [w=pcweight], varpl(pl_550)
		disp "The $5.50 poverty rate is: " r(fgt0)*100  //20.5

		qui povdeco yd_pa if region == 1 [w=pcweight], varpl(pl_nat)
		disp "The Gaza poverty rate is: "  r(fgt0)*100  //63.70

		qui povdeco yd_pa if region == 2 [w=pcweight], varpl(pl_nat)
		disp "The WB poverty rate is: "  r(fgt0)*100  //11.69

		g gov_ej = inlist(governorate_code,40,41)
		lab var gov_ej "East Jerulsalem governorate [1=y,0=n]"
		*tab region gov_ej  //confirm that EJ is in the WB
	
	g chk_pov = yd_hh < pline_hh  
	compare chk_pov pov  //matching

	g chk_pov2 = yd_pa < pl_nat  
	compare chk_pov2 pov  //matching

	

	unique hhid 
	quantiles yd_pa [w=weight*hhsize], gencatvar(dec_yd)
	quantiles yd_pa if region == 2 [w=weight*hhsize], gencatvar(dec_wb_yd)


* Social protection 
***************************************************************************************************

	merge 1:1 id00 using "${data_raw}\main.dta", assert(match) nogen
	
	g hh_type = h1
	g hh_owner = (h3==1)
	g inc_prop_rh = (i01_12 == 1)  //hh gets income from property 

	tab hh_owner inc_prop_rh [w=int(weight)]  //900 th households live in a house that they own, and 39 th of these also get income from property. 
												// 1.4 th households don't own the house they live in, but do get some income from property. 

	g land_owner = (i08==1)
	g area_buil = h14_1
	replace area_buil = 0 if hh_owner == 0 
	g area_land = h14_2
	replace area_land = 0 if hh_owner == 0 
	replace area_land = area_land - area_buil if hh_owner == 1
	replace area_land = 0 if area_land < 0 
	assert area_land >= 0 

	g hhFundingSource = h5
	g loanSource = h6
	g paymentsComplete = h8
	g annImpRent = h10_1*12
	replace annImpRent = annImpRent*$JODtoNIS if h10_2 == 2
	replace annImpRent = annImpRent*$USDtoNIS if h10_2 == 3
	sum annImpRent
	replace annImpRent = 0 if hh_owner == 0
	
	lab define hh_type_lbl 1"Villa" 2"Traditional house" 3"Flat" 4"Separate room" 5"Tent" 6"Marginal" 7"Caravan" 8"Other\Specify"
	lab val hh_type hh_type_lbl
	g hous = inlist(hh_type,1,2,3)   //Include villas, traditional houses and flats. Exclude separate room, tent, marginal, caravan
	g hous_paym = inlist(hhFundingSource,1,2,3,4) & paymentsComplete == 0   //savings, loans, monthly payments to contractor, monthly payments of construction supplies 
	
*	ren (hhid id00) (hh_id p_id)


	keep hhid id00 eqq eq23 locality governorate region gov_ej hh_type hh_owner inc_prop_rh land_owner area_buil area_land hhFundingSource loanSource paymentsComplete hous_paym annImpRent ///
		yd_pc yd_pa dec_yd dec_wb_yd pl_* hhsize weight cpi2017 icp2017 pcweight paweight a03* 
	
	save "${data_raw}\hous.dta", replace  //4,373
	



*use "${temp}hous.dta", clear 


