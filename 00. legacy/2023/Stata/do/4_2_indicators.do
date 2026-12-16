**************************************************************************************************************************************************************
* Code to produce results for Powerpoint and report 

	global y_s pa
	global fi_s pc
	global kkw_y yd_${y_s} 
	global inc_y yp_${y_s} 

	tempfile prep gini_pov cc_kk_mc inci_conc

use "${proc}ceqincome_2023.dta", clear 

***************************************************************************************************************************************************************
** 0. Preparation
***************************************************************************************************************************************************************
	
	*global cnv 2.71875 //see _pov_intl.do for more info. This is the only conversion rate which gives accurate numbers at all three lines. 
	*disp $cnv


	//Source: https://databankfiles.worldbank.org/public/ddpext_download/poverty/33EF03BB-9722-4AE2-ABC7-AA2972D68AFE/Global_POVEQ_PSE.pdf
	egen ink_pc = rowtotal(hlt_pc edu_pc) 

	*save "${temp}etabs.dta", replace 
  

* Set macros 
	global pl_int pl_550
	global feelist // fee_${y_s} fee_hlth_${y_s} fee_educ_${y_s}
	global inklist $hltlist $edulist
	loc paylist $itxlist $dtxlist $conlist //$feelist
	loc benlist $penlist $dtrlist $sublist $inklist
	loc fisclist $penlist $dtxlist $conlist $dtrlist $itxlist $sublist $inklist //$feelist 
	loc inclist ym yp yn yd yc yf
	loc inc${y_s}list ym_${y_s} yp_${y_s} yn_${y_s} yd_${y_s} yc_${y_s} yf_${y_s}

* Generate the deciles 
	foreach y in `inclist'{
		quantiles `y'_${y_s} [w = pcweight], nq(10) gencatvar(dec_`y')  //Creating the decile variable: Note yp_${y_s} is the pre-fiscal income	
	}


* Replace all the tax variables with negatives
	
	foreach t in `paylist'{
		disp "`t'"
		count if `t' >= 0
		replace `t' = -`t' if `t' > 0
	}
	assert itx_pc <= 0 
	assert dtx_pc <= 0 
	assert con_pc <= 0 // & fee_${y_s} <= 0
	
	egen net_cash_pc = rowtotal(dtx_pc itx_pc dtr_pc sub_pc)  
	egen net_totl_pc = rowtotal(net_cash_pc ink_pc) 
	loc netlist net_cash_pc net_totl_pc
	loc fiscinclist `fisclist' `inc${y_s}list' `netlist'

* Calculate baseline poverty and inequality for all income concepts 
	foreach i in `inclist'{ 
		qui ineqdeco `i'_${y_s} [w=pcweight]                 
		gen gi_`i'_${y_s} = r(gini)*100

		qui povdeco `i'_${y_s} [w=pcweight], varpl(pl_nat)   
		g ph_`i'_${y_s} = r(fgt0)*100
		g pg_`i'_${y_s} = r(fgt1)*100

		qui povdeco `i'_pc [w=pcweight], varpl($pl_int)   
		g ph_`i'_pc = r(fgt0)*100
		g pg_`i'_pc = r(fgt1)*100
	}
	br ph*pc

	
	save `prep'  

	*qui sum itx_tptr_pc [w=pcweight]
	*disp r(sum)/1e6  //2,402

	qui sum ph_yd_pa 
	disp in red "Poverty at Disp. income is r(mean) compared to the official poverty rate of 32.82."
		

***************************************************************************************************************************************************************
* Outputs
***************************************************************************************************************************************************************
* 1. Gini and Poverty 
***************************************************************************************************************************************************************


// 1a) PDI
	drop gi_* ph_* pg_*
	rename (yp_${y_s} yn_${y_s} yd_${y_s} yc_${y_s} yf_${y_s}) (pdi1 pdi2 pdi3 pdi4 pdi5) 
	foreach i of numlist 1/5 {     
		qui ineqdeco pdi`i' [w=pcweight]                                  //Calculating inequality
		gen gi_pdis_`i' = r(gini)*100                             // Generating inequality/Gini
	
		qui povdeco pdi`i' [w=pcweight], varpl(pl_nat)                // Calculating poverty based on the national poverty line
		gen ph_natl_pdis_`i' = r(fgt0)*100                              // generating the headcount ratio
		gen pg_natl_pdis_`i' = r(fgt1)*100                              // generating the average normalised poverty gap 
	} 
	foreach i of numlist 1/5 {                 
			qui povdeco pdi`i' [w=pcweight], varpl($pl_int)                // Calculating poverty based on the international poverty line ($5.50 per person per day)
			gen ph_intl_pdis_`i' = r(fgt0)*100                              
			gen pg_intl_pdis_`i' = r(fgt1)*100
	}

// 1b) PGT
	
	rename (ym_${y_s} yk_${y_s} pdi3 pdi4 pdi5) (pgt1 pgt2 pgt3 pgt4 pgt5)
	foreach i of numlist 1/5 {                     // (m= market income; k= net income; d = disposable income; c = consumable income; f = final income) 
		qui ineqdeco pgt`i'[w=pcweight]                              // Calculating inequality  
		gen gi_pgts_`i' = r(gini)*100
	
	
		qui povdeco pgt`i' [w=pcweight], varpl(pl_nat)              // Calculating poverty based on the national poverty line
		gen ph_natl_pgts_`i' = r(fgt0)*100                            // generating the headcount ratio
		gen pg_natl_pgts_`i' = r(fgt1)*100
	}
	
	rename (ym_pc yk_pc yd_pc yc_pc yf_pc) (pgt_pc1 pgt_pc2 pgt_pc3 pgt_pc4 pgt_pc5) 
	foreach pl in 550{ //190 320 
		foreach i of numlist 1/5 {                 
			qui povdeco pgt_pc`i' [w=pcweight], varpl($pl_int)                // Calculating poverty based on the international poverty line ($5.50 per person per day)
			gen ph_intl_pgts_`i' = r(fgt0)*100                              
			gen pg_intl_pgts_`i' = r(fgt1)*100                            
		}
	}


// 1c) Total impact 

	foreach sc in pdis pgts{
		g gi_`sc'_6 = gi_`sc'_1 - gi_`sc'_5	
	}
	global fi_gini gi_pgts_6
	

	foreach sc in natl_pdis intl_pdis  natl_pgts intl_pgts{
		g ph_`sc'_6 = ph_`sc'_1 - ph_`sc'_4
		g pg_`sc'_6 = pg_`sc'_1 - pg_`sc'_4
	}
	global fi_pov ph_intl_pdis_6
	disp $fi_gini
	disp $fi_pov

	collapse (mean) gi_* ph_* pg_* 

	g id = _n 
	reshape long gi_pdis_ gi_pgts_ ph_natl_pdis_ ph_intl_pdis_ ///
									pg_natl_pdis_ pg_intl_pdis_ ///
	  								ph_natl_pgts_ ph_intl_pgts_ ///
	  								pg_natl_pgts_ pg_intl_pgts_, i(id) j(y)
	ren (*_) (*)

	lab def y_lvl 1 "Pre-fiscal" 2"Net market" 3"Disposable" 4"Consumable" 5"Final" 6"Total redistributive effect"
	lab val y y_lvl
	lab var y "Income type" 
	lab var gi_pdis "Gini (PDI)"
	lab var gi_pgts "Gini (PGT)"

	lab var ph_natl_pdis "Nat. pov. headc. (PDI)"
	lab var ph_intl_pdis "$5.50 pov. headc. (PDI)"
	lab var ph_natl_pgts "Nat. pov. headc. (PGT)"
	lab var ph_intl_pgts "$5.50 pov. headc. (PGT)"

	lab var pg_natl_pdis "Nat. pov. gap (PDI)"
	lab var pg_intl_pdis "$5.50 pov. gap (PDI)"
	lab var pg_natl_pgts "Nat. pov. gap (PGT)"
	lab var pg_intl_pgts "$5.50 pov. gap (PGT)"
	drop id 

	export excel "$outputs", sheet(gini_pov_raw) sheetmodify first(varlabels) 
	save `gini_pov' 

*************************************************************************************************************************************************************************
/** 2. Fiscal Impoverishment / Fiscal Gains to the Poor 
*************************************************************************************************************************************************************************
	/* 
	a. Fiscal impoverishment: An individual who is poor at post-fiscal income is made poorer by the fiscal system or when an individual who is not poor at pre-fiscal income is 
		made poor at consumable income by the fiscal system. 
	b. Fiscal gains to the poor: An individual who is poor at pre-fiscal income experiences gains in income due to the fiscal system. 

	*/

	use `prep', clear
	keep hhid pc*/

*************************************************************************************************************************************************************************
** 2. Concentration coefficient
*************************************************************************************************************************************************************************
/* 	1. Concentration indices are frequently used to measure inequality in one variable over the distribution of another. 
	2. Negative no. for a transfer means, as a % of income, a proportional transfer will add more to a poor person's income than a rich person’s
	3. Positive no. as a % of income, a proportional transfer will add more to a poor person's income than a rich person’s */
*
	/* A concentration coefficient less than zero indicates that the variable in question is most concentrated at the bottom end of the income distribution (Poor)
	being used to rank households; a concentration coefficient equal to zero indicates that the variable in question is evenly spread across the 
		income distribution; and a concentration coefficient greater than zero indicates that the variable in question is concentrated at the top end of the 
			(ranking) income distribution (rich).*/

use `prep', clear 

foreach y in ym yd yc{
	foreach i in `fisclist'{
		qui concindexi `i' [aw = pcweight], welfarevar(`y'_${y_s}) clean
		matselrc r(CII) C_`y', row(1) col(1)
		g cc_`y'_`i' = C_`y'[1,1]*100
		matrix list C_`y'
	}

**********************************************************************************************************************************************************************88
** 3. Kakwani Coefficient 
*************************************************************************************************************************************************************************
/*	A positive value indicates progressivity, a negative value indicates regressivity, and a value of 0 indicates a distributionally neutral tax or transfer. */
** 5.a. Transfers (Gini Coefficient - Concentration coefficient)

	foreach i of local benlist{
		g kk_`y'_`i' = gi_`y'_${y_s} - cc_`y'_`i'
	}

** 5.b. Taxes (Concentration coefficient - Gini Coefficient)
	foreach i of local paylist{
		g kk_`y'_`i' = cc_`y'_`i' - gi_`y'_${y_s}
	}
}

***************************************************************************************************************************************************************************
** 4. Marginal Contributions 
***************************************************************************************************************************************************************************
/*	The Marginal Contribution of a fiscal instrument is measured by the difference in an inequality or poverty measure (or any other distributional statistic)
		 at any Postfiscal Income and the Gini coefficient at the same Postfiscal Income concept excluding the instrument in question.  

/* Logic: 
	a. Generate a Gini at "End income". 
	b. End income should be market income for direct taxes and transfers, disposable income for indirect taxes and subsidies, 
		and consumable income for the in-kind benefits. 
	c. Then, create a Gini at End income excluding the variable in question). 
	d. After this, subtract the latter from the former.
	e. Interpretation: neg. marginal contribution means decreases inequality; pos. means increases inequality (this seems more intuitive) */
*/

loc ymlist    //variables included in market income 
	loc noymlist $penlist $dtxlist $conlist $dtrlist $itxlist $sublist $inklist $feelist //variable NOT included in market income

loc ydlist $penlist $dtxlist $conlist $dtrlist  //variables included in disposable income 
	loc noydlist  $itxlist $sublist $inklist $feelist //variable NOT included in disposable income

loc yclist $penlist $dtxlist $conlist $dtrlist $itxlist $sublist  //all variables included in consumable income 
	loc noyclist $inklist $feelist												 //all variables NOT included in consumable income

foreach y in m d c{
// Calculate consumable income with / without the variable of interest 
	foreach i of local y`y'list{
		g y`y'_`i' = y`y'_${y_s} - `i' 
	}  
	*listsome yc_${y_s} yc_itx_vatx_${y_s}
		//this removes the direct transfers and adds in the taxes 

	foreach i of local noy`y'list{
		g y`y'_`i' = y`y'_${y_s} + `i'
	}

	

/*
		g ym_dtr_cash_${y_s} = ym_${y_s} + dtr_cash_${y_s}
		qui povdeco ym_${y_s} [w=pcweight], varpl(pl_nat)   
		*g ph_ym_${y_s} = r(fgt0)*100
		qui povdeco ym_dtr_cash_${y_s} [w=pcweight], varpl(pl_nat)   
		g ph_ym_dtr_cash_${y_s} = r(fgt0)*100

		g mc_ym_dtr_cash_${y_s} = ph_ym_dtr_cash_${y_s} - ph_ym_${y_s}
		tab mc_ym_dtr_cash_${y_s}
		//this adds in the in-kind transfers and removes the user-fees 
	*/
// Calculate inequality for the extended consumable income concepts
	
	foreach i of local fisclist{
		qui ineqdeco y`y'_`i' [w=pcweight]
		g gi_y`y'_`i' = r(gini)*100

		qui povdeco y`y'_`i' [w=pcweight], varpl(pl_nat)   
		g ph_y`y'_`i' = r(fgt0)*100
		g pg_y`y'_`i' = r(fgt1)*100
	}

	
* Calculate marginal contributions as the value with the variable less the value without 
	//  For all instruments except education and health, the generated variable is w/o the instrument 
	foreach i of local y`y'list{
		g mc_gi_y`y'_`i' = (gi_y`y'_`i' - gi_y`y'_${y_s})
		g mc_ph_y`y'_`i' = (ph_y`y'_`i' - ph_y`y'_${y_s})
		g mc_pg_y`y'_`i' = (pg_y`y'_`i' - pg_y`y'_${y_s})
	}


* For taxes, education and health 
	foreach i of local noy`y'list{
		g mc_gi_y`y'_`i' = (gi_y`y'_${y_s} - gi_y`y'_`i')
		g mc_ph_y`y'_`i' = (ph_y`y'_${y_s} - ph_y`y'_`i')
		g mc_pg_y`y'_`i' = (pg_y`y'_${y_s} - pg_y`y'_`i')
	}
		//if you ADD the variable and the gini goes up, then the MC is negative 
 }

 * Check that the marginal contribution of the PIT at market income is the gini at market inomce 
	*assert ym_dtx_pitx_${y_s} <= ym_${y_s}
	*assert ym_dtx_pitx_${y_s} == (ym_${y_s} + dtx_pitx_${y_s})  //spotcheck 
	 *assert ym_dtx_pitx_${y_s} == (ym_${y_s} + dtx_pitx_${y_s})  //spotcheck 
	 *assert mc_gi_ym_dtx_pitx_${y_s} == (gi_ym_${y_s} - gi_ym_dtx_pitx_${y_s})
	 *assert ph_yd_itx_excfi_${y_s} >= ph_yd_itx_excfd_${y_s}
	 *assert mc_ph_yd_itx_excfd_${y_s} == (ph_yd_${y_s} - ph_yd_itx_excfd_${y_s})
	 *assert mc_ph_yd_itx_excfi_${y_s} == (ph_yd_${y_s} - ph_yd_itx_excfi_${y_s})
	 *listsome ph_yd_${y_s} mc_ph_yd_itx_excfd_${y_s} ph_yd_itx_excfd_${y_s} mc_ph_yd_itx_excfi_${y_s} ph_yd_itx_excfi_${y_s}
	 
	 *assert mc_ph_yd_itx_excfd_${y_s} >= mc_ph_yd_itx_excfi_${y_s}

	collapse (mean) cc* gi* kk* ph* pg* mc*
	drop gi_* ph_* pg_*

//reshape long so that you have the variable on the rows, and the type of indicator on the columns 
	g id = _n 
	loc indlist mc_gi_ym mc_ph_ym mc_pg_ym mc_gi_yd mc_ph_yd mc_pg_yd mc_gi_yc mc_ph_yc mc_pg_yc cc_ym cc_yc cc_yd kk_ym kk_yc kk_yd
	foreach ind of local indlist{
		loc n = 1
		foreach var of local fisclist{
			ren (`ind'_`var') (`ind'_`n')
			loc n = `n'+1
		}
	} 
	reshape long mc_gi_ym_ mc_ph_ym_ mc_pg_ym_ mc_gi_yd_ mc_ph_yd_ mc_pg_yd_ mc_gi_yc_ mc_ph_yc_ mc_pg_yc_ cc_ym_ cc_yd_ cc_yc_ kk_ym_ kk_yd_ kk_yc_, i(id) j(instrument)
	ren (*_) (*)

	* Create labels for fiscal instrument dataset 
	disp "`fisclist'" 

	lab def inst_lbl ///
			1"Pension income" 2"Direct taxes" 3"PIT" 4"Property"   ///
			5"Pension contributions"  ///
			6"Direct transfers" 7"CTP" 8"Other transfers" ///
			9"Indirect taxes" 10"VAT" 11"VAT (direct)" 12"VAT (indirect)" 13"Customs" 14"Fuel excise" 15"Fuel excise (indirect)" 16"Fuel excise (direct)" ///
			17"Indirect subsidies" 18"Elec. subs. (direct)" 19"Fuel subs." 20"Fuel subs. (indirect)" 21"Fuel subs. (direct)" ///
			22"Health" 23"Educ." 24"Pre-primary" 25"Basic (1-9)" 26"Secondary & vocational (10-12)", replace 

	lab val instrument inst_lbl
	lab var instrument "Fiscal instrument"
	lab var mc_gi_ym "Marg. cont. to inequality reduction (ym)"
	lab var mc_ph_ym "Marg. cont. to pov. headc. reduction (ym)"
	lab var mc_pg_ym "Marg. cont. to pov. gap reduction (ym)"
	lab var mc_gi_yd "Marg. cont. to inequality reduction (yd)"
	lab var mc_ph_yd "Marg. cont. to pov. headc. reduction (yd)"
	lab var mc_pg_yd "Marg. cont. to pov. gap reduction (yd)"
	lab var mc_gi_yc "Marg. cont. to inequality reduction (yc)"
	lab var mc_ph_yc "Marg. cont. to pov. headc. reduction (yc)"
	lab var mc_pg_yc "Marg. cont. to pov. gap reduction (yc)"
	lab var cc_ym "Concentration coefficient (ym)"
	lab var cc_yc "Concentration coefficient (yc)"
	lab var cc_yd "Concentration coefficient (yd)"
	lab var kk_ym "Kakwani Index (ym)"
	lab var kk_yc "Kakwani Index (yc)"
	lab var kk_yd "Kakwani Index (yd)"
	
	drop id 
	g id = _n 
	order id instrument cc_ym cc_yd cc_yc kk_ym kk_yd kk_yc mc_gi_ym mc_gi_yd mc_gi_yc mc_ph_ym mc_ph_yd mc_ph_yc mc_pg_ym mc_pg_yd mc_pg_yc
	export excel using "$outputs", cell(a4) sheet("cc_ki_mc_raw", modify) first(varlabels)

	drop id 
	save `cc_kk_mc'
	

***************************************************************************************************************************************************************************** 
** Part 2: Distributional analysis 
*****************************************************************************************************************************************************************************
** 1. Incidence 
*****************************************************************************************************************************************************************************
	//a measure of distribution relative to income 

	loc inclist ym yd
	*loc y ym
	foreach y in `inclist'{ 
		use `prep', clear
		collapse (sum) `fisclist' `y'_pc [pw=pcweight], by(dec_`y')            

	* Incidence 	
		foreach i in `fisclist' `y'_pc{
			gen inc_`y'_`i' = (`i'/`y'_pc)*100
		}   
  
	* Concentration shares  
		foreach i in `fisclist' `y'_pc{  
			qui sum `i'
			gen `i'_tt = r(sum)  
			gen conc_`y'_`i' = (`i'/`i'_tt)*100                             
		}
		ren dec_`y' id
		tempfile inci_conc_`y'
		save `inci_conc_`y''
	}

	use `inci_conc_ym', clear 
		merge 1:1 id using `inci_conc_yd', assert(match) nogen
	save `inci_conc'

	qui sum itx_tptr_pc 
	disp r(sum)/1e6

* Write incidence by decile to Excel 
	keep inc_ym*
	ren (inc_ym_*) (*)
	foreach var of varlist *{
		lab var `var' "${`var'}"
	}
	export excel using "$outputs", cell(a4) sheet("inci_raw", modify) first(varlabels)

* Write concentration shares to Excel
	use `inci_conc', clear 
	keep conc_ym*
	ren (conc_ym_*) (*)
	foreach var of varlist *{
		lab var `var' "${`var'}"
	}
	export excel using "$outputs", cell(a4) sheet("conc_raw", modify) first(varlabels)

* Write concentration totals to Excel
	use `inci_conc', clear 
	keep *_tt
	ren (*_tt) (*)
	foreach var of varlist *{
		lab var `var' "${`var'}"
	}
	keep if _n == 1
	export excel using "$outputs", cell(a4) sheet("totals_raw", modify) first(varlabels)





********************************************************************************************************************************************************************
**Graphs 
*********************************************************************************************************************************************************************
	set scheme white_tableau
	global titlesize small
	global barlblsize vsmall
	global notesize vsmall
	global inctype Market
	global source "Source: Authors' estimates based on PECS 2023."
	global decile "Deciles based on per capita pre-fiscal income ($inctype income)."

	global note_ph1 "The official national poverty headcount matches poverty at Disposable Income."
	global note_ph2 "We do not calculate poverty at Final income because we value the health and education transfers at the average cost of provision."
	global note_income "To calculate Net $inctype income from Pre-fiscal income we subtract the direct taxes; we add the Direct transfers to calculate Disposable income; we subtract the indirect taxes and add the indirect subsidies to calculate Consumable income and we add the in-kind health and education transfers to calculate Final income."
	global note_netben1 "Net cash benefit refers to the system including all direct and indirect taxes, transfers and subsidies, and excluding in-kind health and education transfers."
	global note_netben2 "Net total benefit refers to the system including all elements, including in-kind health and education transfers."
	global note_inc1 "Incidence is a measure of size and distribution relative to a reference income."
	global note_inc2 "Transfers are shown as a positive bar and taxes are shown as a negative bar."
	global note_kk1 "The Kakwani Index is a summary statistic of progressivity [>0 = progressive]." 
	global note_kk2 "It is calculated for taxes by subtracting the Gini coefficient from the concentration coefficient."
	global note_kk3 "It is calculated for transfers by subtracting the concentration coefficient from the Gini coefficient."
	global note_mc1 "Marginal contributions are calculated as the change in a poverty or inequality indicator that results with the inclusion of a tax or transfer of interest."
	global note_mc2 "Marginal contributions are estimated at Consumable income."
	global note_mc3 "A positive bar represents a reduction in poverty or inequality, while a negative bar represents an increase."
	global note_mc4 "We don't calculate contributions to poverty for in-kind subsidies."
	global note_y "Households are ranked over $inctype income"
	global note_cc1 "Concentration shares show the proportion of each tax/transfer paid by / benefitting each decile. They sum to 100%."
	global note_fi1 "Fiscal impoverishment: Percent of population i) poor at post-fiscal income and ii) made poorer by the fiscal system."
	global note_fi2 "Fiscal gains to the poor: Percent of population i) poor at pre-fiscal income and ii) experience gains in income due to the fiscal system."
	global note_fi3 "Pre-fiscal income is excluded from the graph because no fiscal impoverishment or fiscal gains can occur, by definition."
	global note_fi4 "Final income is excluded from the graph because we don’t measure changes in poverty at Final income."
	global note_fi5 "A positive bar represents the population experiencing fiscal gains, while a negative bar represents the population experiencing fiscal impoverishment."
	global note_fi6 "Sum of absolute value of bars doesn't add to 100 because percentages are calculated over poor populations at different income concepts."
	global note_fi7 "Sum of absolute value of bars doesn't add to total poverty headcount because percentages are calculated over poor populations at different income concepts."

*********************************************************************************************************************************************************************
* Poverty & inequality 
*********************************************************************************************************************************************************************


	// 1) Gini coefficient
	*********************************************************************************************************************************************************************
	use `gini_pov', clear

	lab var gi_pgt "Pensions as a government transfer"
	lab var gi_pdi "Pensions as deferred income"
	lab var ph_natl_pgt "Pensions as a government transfer"
	lab var ph_natl_pdis "Pensions as deferred income"

	*use "${data_pos}gini_pov.dta", clear
		drop if y == 2 | y == 6 
		recode y (3=2) (4=3) (5=4)
		format gi_pgt gi_pdi %4.1f
		twoway ///
		connected gi_pgt y, xlabel(1 "Market" 2 "Disposable" 3 "Consumable" 4 "Final") xtitle("Income") ytitle("") yscale(range(15 .))  title("Gini Index", size($titlesize)) ///
			lcolor(green) msymbol(O) mcolor(green) mlcolor(dkgreen) ylabel(none) mlabel(gi_pgt) mlabposition(12) legend(pos (6)) ///
		|| connected gi_pdi y, xlabel(1 "Market" 2 "Disposable" 3 "Consumable" 4 "Final") name(gini, replace) xtitle("Income") ytitle("") yscale(range(15 .))  title("Gini Index", size($titlesize)) ///
			lcolor(blue) msymbol(O) mcolor(blue) mlcolor(navy) ylabel(none) mlabel(gi_pdi) mlabposition(12) legend(pos (6))
		graph export "${graph}/png/gini_pgt2.png", replace
		graph export "${graph}/eps/gini_pgt2.eps", replace
		graph save "${graph}/gph/gini_pgt2.gph", replace

	// 2)  Poverty headcount
	*********************************************************************************************************************************************************************
		format ph_natl_pgt ph_natl_pdis %4.1f
		twoway connected ph_natl_pgt y if inlist(y,1,2,3), xlabel(1 "Market" 2 "Disposable" 3 "Consumable") xtitle("Income") ytitle("") yscale(range(15 .)) title("Poverty (NPL)", size($titlesize)) ///
			lcolor(green) msymbol(O) mcolor(green) mlcolor(dkgreen) ylabel(none) mlabel(ph_natl_pgt) mlabposition(12) legend(pos (6)) ///
		|| connected ph_natl_pdis y if inlist(y,1,2,3), xlabel(1 "Market" 2 "Disposable" 3 "Consumable") name(pov_nat, replace) xtitle("Income") ytitle("") yscale(range(15 .)) title("Poverty (NPL)", size($titlesize)) ///
			lcolor(blue) msymbol(O) mcolor(blue) mlcolor(navy) ylabel(none) mlabel(ph_natl_pdis) mlabposition(12) legend(pos (6)) 
				graph export "${graph}/png/pov_pdi_natl2.png", replace
				graph export "${graph}/eps/pov_pdi_natl2.eps", replace
				graph save "${graph}/gph/pov_pdi_natl2.gph", replace
	

	graph combine gini pov_nat, rows(1)  //MG: I save the graphs twice to reduce the size that they output. I then use only the top row. 
	graph export "${graph}/png/pov_gini.png", replace  // gini_pgt pov_pgt_nat
	graph export "${graph}/eps/pov_gini.eps", replace  // gini_pgt pov_pgt_nat
	graph save "${graph}/gph/pov_gini.gph", replace  // gini_pgt pov_pgt_nat	
	graph close


*********************************************************************************************************************************************************************
* Progressivity & Marginal contributions
*************************************************************************************************************************************************************************

** 1. Kakwani index (slide 21) 
	use `cc_kk_mc', clear 
	*numlabel, add
	*tabstat kk_ym, by(instrument)


//Transfers 
g transfer = 0
replace transfer = 1 if inlist(instrument,1)
replace transfer = 1 if inrange(instrument,6,8)
replace transfer = 1 if inrange(instrument,17,26)

g inkind = inrange(instrument,22,26)

g header = 0 
replace header = 1 if inlist(instrument,2,6,9,10,14,17,19,23)

g indirects = 0 
*replace indirects = 0 if inlist(instrument,16,17,20,21,25,26)
replace indirects = 1 if inlist(instrument,11,12,15,16,20,21)

cap drop dum*
g dumDtx = inrange(instrument,2,5)
g dumDtr = inlist(instrument,1,6,7,8)
g dumItx = inlist(instrument,9,11,12,13,15,16)
g dumItxShort = inlist(instrument,10,13,14)
g dumSubShort = inrange(instrument,18,19)
g dumSub = inlist(instrument,17,18,20,21)
g dumInk = inlist(instrument,22,23,24,25,26)
g dumInkShort = inrange(instrument,22,23)


foreach var in Dtr Dtx Itx Sub Ink {
	if "`var'" == "Dtr" | "`var'" == "Sub" | "`var'" == "Ink"{
		global total = 134.5 
		global axisMax = 140
		global axisMid = 70
	}
	else if "`var'" == "Itx" | "`var'" == "Dtx"{
		global total = 65.5
		global axisMax = 70
		global axisMid = 35
	} 
	* Direct transfers
	graph hbar kk_ym if dum`var' == 1, over(instrument, sort(kk_ym)) name(kkw`var', replace) blabel(bar, size($barlblsize) ///
		format(%9.1f)) bargap(50) ytitle("Kakwani Index" "[$inctype Income]") ///
		title("a. Progressivity", size($titlesize)) yscale(range(0 $total)) ylabel(0 $axisMid $axisMax)
		
	graph hbar mc_gi_yc if dum`var' == 1, over(instrument, sort(mc_gi_yc)) name(mc_gi`var', replace) blabel(bar, size($barlblsize) ///
		format(%9.1f)) bargap(50) title("b. Inequality reduction (G.p.)", size($titlesize)) ///
		ytitle("Marginal contribution" "[Consumable income]") yscale(range(0 1)) ylabel(0 0.6 1.2)

	graph hbar mc_ph_yc if dum`var' == 1, over(instrument, sort(mc_ph_yc)) name(mc_ph`var', replace) blabel(bar, size($barlblsize) ///
		format(%9.1f)) title("c. Poverty reduction (P.p.)", size($titlesize)) ///
		ytitle("Marginal contribution" "[Consumable income]") ///
			legend(label(1 "Headcount") pos(6) row(1)) yscale(range(-4 4)) ylabel(-4 0 4)

	graph combine kkw`var' mc_gi`var' mc_ph`var'
	graph export "${graph}/png/combined`var'.png", replace
	graph export "${graph}/eps/combined`var'.eps", replace
	graph save "${graph}/gph/combined`var'.gph", replace
}  //Dtr Itx Sub Ink



*************************************************************************************************************************************************************************
* Net cash beneficiaries 
*************************************************************************************************************************************************************************
** Figure 4: Taxes and transfers as a share of pre fiscal income (slide 22)

	global dec id
	
	
	use `inci_conc', clear
	
	lab def decile_lbl 1"Poorest" 10"Richest"
	lab val id decile_lbl
	*tab id
	loc y ym
	lab var inc_`y'_edu_pc "Education"
	lab var inc_`y'_sub_pc "Indirect subsidies"

	gen inc_dtx_itx = inc_`y'_dtx_pc + inc_`y'_itx_pc
	gen inc_dtx_itx_con = inc_`y'_dtx_pc + inc_`y'_itx_pc + inc_`y'_con_pc
	
	gen inc_dtr_sub = inc_`y'_dtr_pc + inc_`y'_sub_pc      //hlt + edu 
	gen inc_dtr_sub_hlt = inc_dtr_sub + inc_`y'_hlt_pc  //hlt + edu + dtr 
	gen inc_dtr_sub_hlt_edu = inc_dtr_sub_hlt + inc_`y'_edu_pc  //hlt + edu + dtr + indirect subsidies (currently = 0)

	
	lab var inc_`y'_itx_pc "Indirect taxes"
	lab var inc_dtx_itx "Direct taxes"
	lab var inc_dtx_itx_con "Contributions"

	lab var inc_dtr_sub_hlt "Health"
	lab var inc_dtr_sub_hlt_edu "Education"
	lab var inc_`y'_dtr_pc "Direct transfers"
	lab var inc_dtr_sub "Indirect subsidies"
	
	egen inc_`y'_net_cash_pc = rowtotal(inc_`y'_dtx_pc inc_`y'_itx_pc inc_`y'_dtr_pc inc_`y'_sub_pc)  

	egen inc_`y'_net_totl_pc = rowtotal(inc_`y'_net_cash_pc inc_`y'_edu_pc inc_`y'_hlt_pc) 
	lab var inc_`y'_net_totl_pc "Net total benefit"
	lab var inc_`y'_net_cash_pc "Net cash benefit"

	loc y ym
	global barw 0.5
	twoway bar inc_dtx_itx_con $dec, barw($barw)  ///
	|| bar inc_dtx_itx $dec, barw($barw)  ///
	|| bar inc_`y'_itx_pc $dec, barw($barw)  ///
	|| bar inc_dtr_sub_hlt_edu $dec, barw($barw) /// 
	|| bar inc_dtr_sub_hlt $dec, barw($barw)  ///
	|| bar inc_dtr_sub $dec, barw($barw)  ///
	|| bar inc_`y'_dtr_pc $dec, barw($barw) ///
	|| connected inc_`y'_net_totl_pc $dec ///
	|| connected inc_`y'_net_cash_pc $dec ///
	, ytitle("Percent of $inctype income") xtitle("Decile of $inctype income") xlabel(1"Poorest" 2 3 4 5 6 7 8 9 10"Richest") ///
		title("Net cash beneficiary", size($titlesize))  yline(0, lstyle(foreground)) 
	graph export "${graph}/png/netcashben.png", replace
	graph export "${graph}/eps/netcashben.eps", replace
	graph save "${graph}/gph/netcashben.gph", replace 


*****************************************************************************************************************************************************************
* Detailed incidence graphs
*************************************************************************************************************************************************************************
	
** Taxes
	loc y ym
	graph bar inc_`y'_dtx_pitx_pc inc_`y'_dtx_prop_pc inc_`y'_con_pc inc_`y'_itx_vatd_pc inc_`y'_itx_vati_pc inc_`y'_itx_cust_pc inc_`y'_itx_dptr_pc inc_`y'_itx_iptr_pc, ///
	title("a. Incidence: taxes & contributions", size($titlesize)) over($dec, label) stack asyvars   ///
	legend(label(1 "${dtx_pitx_pc}") label(2 "${dtx_prop_pc}") label(3 "${con_pc}") label(4 "${itx_vatd_pc}") ///
	label(5 "${itx_vati_pc}") label(6 "${itx_cust_pc}") label(7 "${itx_dptr_pc}") ///
	label(8 "${itx_iptr_pc}") ///
	pos(6) row(3)) ytitle("Incidence (% of $inctype income)", size($titlesize)) note({break} ///
	"$source" "Notes:" "[1] $note_inc1" "[2] $note_inc2" "[3] $note_y", span size($notesize))
	graph export "${graph}/png/inc_`y'_tax.png", replace
	graph export "${graph}/eps/inc_`y'_tax.eps", replace
	graph save "${graph}/gph/inc_`y'_tax.gph", replace 
	graph close


** Transfers
loc y ym 
	graph bar inc_`y'_pen_pc inc_`y'_dtr_ctpx_pc inc_`y'_dtr_othr_pc inc_`y'_sub_elec_pc inc_`y'_sub_tptr_pc inc_`y'_hlt_pc inc_`y'_edu_prep_pc inc_`y'_edu_basc_pc inc_`y'_edu_seco_pc, ///
	title("a. Incidence: transfers", size($titlesize)) over($dec, label) stack asyvars ///
	legend(label(1 "${pen_publ_pc}") label(2 "${dtr_ctpx_pc}") label(3 "${dtr_othr_pc}") label(4 "${sub_elec_pc}") label(5 "${sub_tptr_pc}") label(6 "${hlt_pc}") label(7 "${edu_prep_pc}") ///
	label(8 "${edu_basc_pc}") label(9 "${edu_seco_pc}") ///
	pos(6) row(3)) ytitle("Incidence (% of $inctype income)", size($titlesize)) note({break} ///
	"$source" "Notes:" "[1] $note_inc1" "[2] $note_inc2" "[3] $note_y", span size($notesize))
	graph export "${graph}/png/inc_`y'_transfer.png", replace
	graph export "${graph}/eps/inc_`y'_transfer.eps", replace
	graph save "${graph}/gph/inc_`y'_transfer.gph", replace
	graph close  

	
** Pensions and contributions 
	loc y ym
	g inc_`y'_net_pens_pc_tt = inc_`y'_pen_pc + inc_`y'_con_pc
	graph bar inc_`y'_pen_pc inc_`y'_con_pc, ///
	title("a. Incidence: pension system", size($titlesize)) over($dec, label) stack asyvars ///
	legend(label(1 "${pen_pc}") label(2 "${con_pc}")  ///
	pos(6) row(2)) ytitle("Incidence (% of $inctype income)", size($titlesize)) note({break} ///
	"$source" "Notes:" "[1] $note_inc1" "[2] $note_inc2" "[3] $note_y", span size($notesize))
	graph export "${graph}/png/inc_`y'_pensions.png", replace
	graph export "${graph}/eps/inc_`y'_pensions.eps", replace
	graph save "${graph}/gph/inc_`y'_pensions.gph", replace
	graph close 

	loc y ym
	twoway bar inc_`y'_pen_pc $dec, barw($barw)  ///
	|| bar inc_`y'_con_pc $dec, barw($barw)  ///
	|| connected inc_`y'_net_pens_pc_tt $dec ///
	, ytitle("Percent of $inctype income") xtitle("Decile of $inctype income") xlabel(1"Poorest" 2 3 4 5 6 7 8 9 10"Richest") title("Net pension beneficiary", size($titlesize))  yline(0, lstyle(foreground)) note({break} ///
	"$source", span size($notesize)) legend(label(1 "Pension income") label(2 "Pension contributions") label(3 "Net benefit") pos(6) row(1))
	graph export "${graph}/png/inc_`y'_pensions_line.png", replace
	graph export "${graph}/eps/inc_`y'_pensions_line.eps", replace
	graph save "${graph}/gph/inc_`y'_pensions_line.gph", replace 
	graph close

	*br inc_`y'_itx_pc


	*br inc_`y'_edu_* inc_`y'_hlt_* 


*****************************************************************************************************************************************************************
* Detailed concentration graphs
*************************************************************************************************************************************************************************

	*5. Concentration and incidence graphs
	*Figure 9: Tax revenue: incidence and concentration shares 
	//a) Incidence

	 global conc_ytit "Concentration shares (%)"
	 
	//b) Concentration 
	global barw2 0.2
	cap gen area1 = $dec - 0.2
	cap gen area2 = $dec
	cap gen area3 = $dec + 0.2

		loc y ym

	twoway bar conc_`y'_dtx_pc area1, barw($barw2) ///
	||     bar conc_`y'_con_pc area2, barw($barw2)  /// 
	||     bar conc_`y'_itx_pc area3, barw($barw2)  /// 
	||     connected conc_`y'_`y'_pc $dec, lpattern(dash) title("b. Concentration shares: taxes & contributions", size($titlesize)) xlabel(1"Poorest" 2 3 4 5 6 7 8 9 10"Richest") ytitle("$conc_ytit") xtitle("Decile of $inctype income") ///
	legend(pos(6) row(1) label(1 "${dtx_pc}") label(2 "${con_pc}") label(3 "${itx_pc}") label(4 "$inctype income")) yline(0, lstyle(foreground)) note({break} ///
	"$source" "Notes:" "[1] $note_cc1" "[2] $note_y", span size($notesize))
	graph export "${graph}/png/cs_`y'_tax.png", replace
	graph export "${graph}/eps/cs_`y'_tax.eps", replace
	graph save "${graph}/gph/cs_`y'_tax.gph", replace

	graph close 

	global barw2 0.2
	cap gen area1 = $dec - 0.3
	cap gen area2 = $dec - 0.1
	cap gen area3 = $dec + 0.1
	cap gen area4 = $dec + 0.3

	loc y ym
	twoway bar conc_`y'_dtr_pc area1, barw($barw2) ///
	||		bar conc_`y'_sub_pc area2, barw($barw2) ///
	||     bar conc_`y'_edu_pc area3, barw($barw2)  /// 
	||     bar conc_`y'_hlt_pc area4, barw($barw2)   ///
	||     connected conc_`y'_`y'_pc $dec, lpattern(dash) title("b. Concentration shares: transfers", size($titlesize)) ytitle("$conc_ytit") xtitle("Decile of $inctype income") xlabel(1"Poorest" 2 3 4 5 6 7 8 9 10"Richest") ///
	legend(pos(6) row(2) label(1 "${dtr_pc}") label(2 "${sub_pc}") label(3 "${edu_pc}") label(4 "${hlt_pc}") label(5 "$inctype income")) yline(0, lstyle(foreground)) note({break} ///
	"$source" "Notes:" "[1] $note_cc1" "[2] $note_y", span size($notesize))
	graph export "${graph}/png/cs_`y'_transfer.png", replace
	graph export "${graph}/eps/cs_`y'_transfer.eps", replace
	graph save "${graph}/gph/cs_`y'_transfer.gph", replace

	graph close 
   	   

**********************************************************************
/* Annex A on PDI and PGT comparison
**********************************************************************

use "${temppath}PSE_pit_allvar.dta", clear 

replace pen_publ_in = 0 if pen_publ_in == . 


g pen_net_in = pen_publ_in - con_pens_in
assert con_pens_in != . & pen_publ_in != . & pen_net_in != . 

g pen_net_neg = pen_net_in < 0 
g pen_net_pos = pen_net_in > 0 

* Table A-2
collapse (sum) pen_publ_ri con_pens_pi pen_publ_tt = pen_publ_in con_pens_tt = con_pens_in [w=hhweight], by(dec) 
export excel "${outputpath}pdi_pgt.xlsx", sheet("A-2", modify) cell(b3) */

**********************************************************************	   





*****************************************************************************************************************************************************************************
** End
*****************************************************************************************************************************************************************************
