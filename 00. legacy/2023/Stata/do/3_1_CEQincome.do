/*DOFILE: GENERATE CEQ INCOME CONCEPTS */
	
	global scalelist pa pc

****MERGE ALL DATASETS WITH SIMULATED FISCAL INTERVENTIONS ******
	
	use hhid gov_ej region weight pcweight paweight pl_* yd_pc yd_pa hhsize eqq eq23 using "${temp}hous.dta", clear 
	merge 1:1 hhid using "${temp}pit_pen.dta", assert(match) nogen
	merge 1:1 hhid using "${temp}dtx_prop.dta", keep(1 3) keepusing(dtx_prop_hh) nogen 
	merge 1:1 hhid using "${temp}dtr.dta", keepusing(pen_mrty_hh dtr_ctpx_hh dtr_hh dtr_othr_hh)
	foreach var of varlist pen_* dtr_*{
		replace `var' = 0 if `var' == . & _m == 1
	}
	drop _m 
	merge 1:1 hhid using "${temp}vat.dta", keepusing(itx_vatd_hh itx_vatt_hh itx_vati_hh) assert(match) nogen
	merge 1:1 hhid using "${temp}itx_cust.dta", keepusing(itx_cust_hh) assert(match) nogen
	merge 1:1 hhid using "${temp}itx_excs.dta", keepusing(itx_tptr_hh itx_dptr_hh itx_iptr_hh) assert(match) nogen
	sum itx_tptr_hh  //2952 

	qui sum itx_tptr_hh 
	disp r(sum)/1e6  //13.07

	merge 1:1 hhid using  "${temp}subFuel.dta", assert(match) nogen
	recode sub_*ptr_hh (.=0)
	merge 1:1 hhid using  "${temp}subElec.dta", assert(match) nogen
	recode sub_elec_hh (.=0)
	merge 1:1 hhid using "${temp}hlt.dta", assert(match) nogen
	merge 1:1 hhid using "${temp}edu.dta", assert(match) nogen
	
	*mvencode _all, mv(0) overr

	foreach var of varlist pen_* con_* dtx_* itx_* dtr_* sub_* hlt_* edu_*{
		g `var'_pa = `var'/eqq/eq23
		g `var'_pc = `var'/hhsize
	}
	ren (*_hh_pa *_hh_pc) (*_pa *_pc)
	drop *_rh_pa *_rh_pc *_ri_pa *_ri_pc

	qui sum itx_tptr_pc [w=pcweight]
	disp r(sum)/1e6  //2921  
	
	*Exclude East Jerusalem from transfers
		foreach p of varlist sub_* hlt_* edu_*{ 
			replace `p'=0 if gov_ej == 1
		}

	* Label variables according to CEQ labeling conventions 
		global hhsize "Household size"

		foreach s in $scalelist{
			global pen_`s' "Pension income"
			global pen_publ_`s' "Pension income"

			global dtx_prop_`s' "Property tax"

			global dtx_pitx_`s' "PIT"

			global con_`s' "Pension contributions"
			global con_pens_`s' "Pension contributions"

			global dtr_`s' "Direct transfers"
			global dtr_ctpx_`s' "CTP"
			global dtr_othr_`s' "Other transfers"

			global itx_vatt_`s' "VAT"
			global itx_vati_`s' "VAT (indirect)"
			global itx_vatd_`s' "VAT (direct)"

			global itx_cust_`s' "Customs"

			global itx_tptr_`s' "Fuel excise"
			global itx_iptr_`s' "Fuel excise (indirect)" 
			global itx_dptr_`s' "Fuel excise (direct)"

			global dtr_cash_`s' "Cash transfers"
			global dtr_inkd_`s' "In-kind transfers"

			global sub_elec_`s' "Electricity subsidy"
			global sub_tptr_`s' "Fuel subsidy"
			global sub_iptr_`s' "Fuel subsidy (indirect)"
			global sub_dptr_`s' "Fuel subsidy (direct)"

			global hlt_`s' "Healthc."
			global hlt_insr_`s' "Healthc. (insr. method)"

			global edu_prep_`s' "Preprimary educ."
			global edu_basc_`s' "Basic educ. (Gr1-9)"
			global edu_seco_`s' "Secondary & vocational educ. (Gr10-12)"
			global edu_tert_`s' "Tertiary educ. (Gr10-12)"

			global dtr_`s' "Direct transfers"
			global dtx_`s' "Direct taxes"
			global itx_`s' "Indirect taxes"
			global sub_`s' "Indirect subsidies"
			global hlt_`s' "Health benefits"
			global edu_`s' "Education benefits"	

			global yl_`s' "Market income (PDI)"
			global ym_`s' "Market income (PGT)"
			global yp_`s' "Market income + pensions (PDI)"
			global ye_`s' "Market income + pensions (PGT)"
			global yg_`s' "Gross income (PDI)"
			global yr_`s' "Gross income (PGT)"
			global yn_`s' "Net market income (PDI)"
			global yk_`s' "Net market income (PGT)"
			global yd_`s' "Disposable income"
			global yc_`s' "Consumable income"
			global yf_`s' "Final income"
		}
		

*===============================================================================	
*	Create CEQ INCOME AGGREGATES 
*===============================================================================


******************PDI SCENARIO**************

	foreach s in $scalelist{
		egen dtx_`s' = rowtotal(dtx_pitx_`s' dtx_prop_`s')  
		egen itx_`s' = rowtotal(itx_vatt_`s' itx_cust_`s' itx_tptr_`s')
		egen sub_`s' = rowtotal(sub_tptr_`s' sub_elec_`s') 
		
		g yn_`s' = yd_`s' - dtr_`s'
			replace yn_`s' = 0 if yn_`s' < 0
		g yk_`s' = yd_`s' - dtr_`s' - pen_publ_`s' - pen_mrty_`s'
			replace yk_`s' = 0 if yk_`s' < 0
		g yp_`s' = yn_`s' + dtx_`s' 
			assert yp_`s' >= 0
		g yc_`s' = yd_`s' - itx_`s' + sub_`s'
			replace yc_`s' = 0 if yc_`s' < 0
		g yf_`s' = yc_`s' + hlt_`s' + edu_`s'
		

	******************PGT SCENARIO**************
		*egen dtx_pgt_`s' = rowtotal(dtx_`s' con_pens_`s')
		*egen dtr_pgt_`s' = rowtotal(dtr_`s' pen_publ_`s')
		egen pen_`s' = rowtotal(pen_publ_`s' pen_mrty_`s')
				
		g ym_`s' = yp_`s' + con_pens_`s' - pen_publ_`s'  
			replace ym_`s' =0 if ym_`s' <0
		g yg_`s' = yd_`s' + dtx_`s' 
		g yr_`s' = yd_`s' + dtx_`s' + con_pens_`s'
		g ye_`s' = ym_`s' + pen_`s' - con_pens_`s'
		g yl_`s' = yp_`s' - pen_`s' + con_pens_`s'
		replace yl_`s' = 0 if yl_`s' < 0

		foreach t in l m p e g r n k d c f{
			assert !mi(y`t'_`s') & (y`t'_`s' >= 0)
		} 
	}
	foreach var of varlist y* sub_* con_* pen_* itx_* dtx_* dtr_* hlt_* edu_*{
		lab var `var' "${`var'}"
	}

	drop *_hh *_rh *_ri
	save "${proc}ceqincome_2023.dta", replace
	use "${proc}ceqincome_2023.dta", clear 

	qui sum itx_tptr_pc [w=pcweight]
	disp r(sum)/1e6  //2402
