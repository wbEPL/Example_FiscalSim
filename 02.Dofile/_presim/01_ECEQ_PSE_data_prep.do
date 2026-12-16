/*******************************************************************************
*  WEST BANK AND GAZA: ENGENDERED CEQ (E-CEQ) FISCAL INCIDENCE ANALYSIS
*  World Bank, Poverty and Equity Global Practice
*  TTL: Arden Finn
*  Author: Beenish Amjad (World Bank; CEQ Institute)
*  Original code: October-November 2023. Consolidated: September 2026.
*
*  Please acknowledge Beenish Amjad as the author of this code and of the
*  E-CEQ household-typology analysis for West Bank and Gaza in any tool,
*  note or publication that draws on it.
*******************************************************************************/
/*******************************************************************************
*  01 — DATA PREPARATION
*  Source: "0.0.0 Basic data cleaning.do" (20 Nov 2023), cleaned.
*  Builds an individual-level file from the PECS 2016/17 modules with the
*  demographic, marital, education and labour variables needed for the
*  E-CEQ household typologies, and merges the CEQ income concepts.
*
*  Changes relative to the original:
*   - all paths through globals set in 00_master (no absolute Mac paths)
*   - tab of disability used undefined variable "weightt": now ${hhweight}
*   - not_refugee was (refugee==3) on a 0/1 dummy (always 0): now d7==3
*   - urban/rural/camp dummies were built from `region', which in PSE codes
*     West Bank / Gaza / East Jerusalem, not locality type: replaced by
*     wb / gaza / ej dummies. A locality-type variable is not in these inputs.
*   - p_childage hard-coded to 14 (Nov version) via ${childage}
*******************************************************************************/

		
		
		
		use "${data_raw}\incm.dta", replace
		merge m:1 hhid using "${data_raw}\hous.dta", nogen 
		merge 1:1 hhid pid using "${data_raw}\indv.dta", nogen
		
		
		gen double d1 = id00
		gen d4 		  = female
		cap gen d6	  = age
		gen d7 		  = refugee
		gen d18 	  = highest_level
		gen d3		  = pid
	
	
	
	

		lab var d1  "Personal ID"
		lab var d3  "Relation to head"
		lab var d4  "Sex [1=male,2=female]"
		lab var d6  "Age"
		lab var d7  "Refugee status"
		lab var d18 "Highest level of school"

	* Education
		cap g at_school      = (d16 == 1)
		cap g no_school      = (d18 == 0)
		cap g diploma_school = (d18 == 13 | d18 == 15)
		cap g bach_school    = (d18 == 14)
		cap g masters_school = (d18 == 16)
		cap g phd_school     = (d18 == 17)
		*g at_univ = (d18 >= 12 & d18 != 18 & at_school == 1 & inlist(d22,1,3))
		cap g educyr = 0
		replace educyr = d18 if d18 >= 1 & d18 <= 12
		replace educyr = 14 if d18 == 13
		replace educyr = 16 if d18 == 14
		replace educyr = 17 if d18 == 15
		replace educyr = 18 if d18 == 16
		replace educyr = 19 if d18 == 17
		lab var at_school "Currently attending school"
		lab var no_school "Never attended school"
		*lab var at_univ   "Currently attending university"

	* Demographics
		*assert !mi(d6)
		ren d6 age
		ren d8 marital_status
		ren d3 relation
		ren d4 gender
		cap g female   = (gender == 2)
		cap g male     = (gender == 0)
		cap g married  = inlist(marital_status,1,3)      // married + legally married
		cap g single   = (marital_status == 2)
		cap g widowed  = (marital_status == 4)
		cap g divorced = (marital_status == 5)            // divorced and separated
		cap g refugee      = inlist(d7,1,2)
		cap g unregistered = (d7 == 2)
		cap g not_refugee  = (d7 == 3)                    // FIX: was refugee==3
		cap g disability50 = (inlist(d12_1,2,3)|inlist(d12_2,2,3)|inlist(d12_3,2,3)| ///
		                  inlist(d12_4,2,3)|inlist(d12_5,2,3))
		cap g workingage = inrange(age,15,75)

	* Region (1 = West Bank, 2 = Gaza, 3 = East Jerusalem)
		g wb   = (region == 1)
		g gaza = (region == 2)
		g ej   = (region == 3)
		g wbgs = cond(region == 2, 2, 1)

	* Relationship-based household roles
		g head          = (relation == 1)
		g spouse        = (relation == 2)
		g children      = (relation == 3)             // child of head
		g son           = (relation == 3 & gender == 1)
		g daughter      = (relation == 3 & gender == 2)
		g seniors       = (age > ${elderage} & inlist(relation,4,6,9,10))
		g adult         = inrange(age,18,65)
		g married_adult = (adult == 1 & married == 1)
		g male_headed   = (gender == 1 & relation == 1)
		g female_headed = (gender == 2 & relation == 1)
		g son_u5        = (son & age <= 5)
		g son_6_14      = (son & inrange(age,6,14))
		g daughter_u5   = (daughter & age <= 5)
		g daughter_6_14 = (daughter & inrange(age,6,14))
		g child_u5      = (relation == 3 & age <= 5)
		g child_6_14    = (relation == 3 & inrange(age,6,14))

	* Age-based E-CEQ person categories (p_*)
		g p_agey     = age
		g p_female   = (female == 1)
		g p_head     = (relation == 1)
		g p_spouse   = (relation == 2)
		g p_repchild = (relation == 3)
		g p_child    = (p_agey <= ${childage})
		g p_adult    = (p_agey >  ${childage})
		g p_elder    = (p_agey >  ${elderage})
		g p_married  = (married == 1)
		g p_single   = (single == 1)
		g p_divorced = (divorced == 1)
		g p_widow    = (widowed == 1)
		g p_noeduc   = (no_school == 1)
		g p_eductert = (diploma_school == 1 | bach_school == 1 | ///
		                masters_school == 1 | phd_school == 1)
		g p_ref      = d7
		lab var p_child "Child (age <= ${childage})"
		lab var p_adult "Adult (age >  ${childage})"
		lab var p_elder "Elderly (age > ${elderage})"

		bys id00: egen nr_univ_hh = total(at_univ)
		replace nr_univ_hh = 2 if nr_univ_hh > 1
		count                                   // 20,185 expected
	tempfile roster
	save `roster'
qwe
*** 1.3 Labour force -----------------------------------------------------------
	use "${source}labor_force.dta", clear
		lab var l1  "Relationship to labour force"
		lab var l5  "Labour status"
		lab var l14_4 "Paid maternity leave by employer"
		g p_employee7d = inlist(l1,1,4,5)
		g p_employee   = p_employee7d
	tempfile labourforce
	save `labourforce'

*** 1.4 Individual income (monthly NIS, annualised) -----------------------------
	use "${source}Monthly_incomeNIS.dta", clear
		merge m:1 id00 using `region', keepusing(gall region)
		drop if _merge == 2
		drop _merge
		egen yt_wage_in_m = rowtotal(i14_1 i14_2 i14_3)
		g yt_wage_in  = yt_wage_in_m*12
		g yt_self_in  = i14_5*12
		g yt_empl_in  = i14_4*12
		g yt_rent_in  = i16_4*12
		g yt_land_in  = i16_5*12
		g yt_stck_in  = i16_6*12*0.75
		g yt_intr_in  = i16_7*12
		g yt_trns1_in = (i15_5+i15_6+i15_7+i15_8+i15_9+i15_10+i15_11)*12
		g yt_retr_in  = (i15_1+i15_2+i15_3+i15_4)*12
		g yt_pubp_ri  = (i15_1>0 | i15_2>0 | i15_3>0 | i15_4>0)
		g yt_rent_ri  = (i16_4>0)
		lab var yt_wage_in_m "Monthly wages, employees"
		lab var yt_wage_in   "Annual wages, employees"
		lab var yt_self_in   "Annual self-employment income"
		lab var yt_retr_in   "Annual retirement income"
	tempfile income
	save `income'

*** 1.5 Household consumption items --------------------------------------------
	use "${source}PSE_Master Consumption.dta", clear
		g cons_trans_hh       = mvalue*12 if inrange(item,3501,3502)
		g cons_housloanint_hh = mvalue*12 if item == 4302
		g cons_dons_hh        = mvalue*12 if inlist(item,4507,4519,4520)
		g cons_educ_tert_hh   = mvalue    if item == 3804    // 12-month recall
		g cons_taxs_hh        = mvalue*12 if item == 4412
		g cons_insl_hh        = mvalue*12 if item == 4503
		g dtx_taxs_ph = (cons_taxs_hh > 0 & cons_taxs_hh != .)
		collapse (sum) cons_* (max) dtx_taxs_ph, by(id00)
	tempfile consumption
	save `consumption'

*** 1.6 Dwelling ---------------------------------------------------------------
	use "${source}dwelling.dta", clear
		g hous      = inlist(h1,1,2,3)
		g hous_ownd = (h3 == 1)
		g hous_paym = inlist(h5,1,2,3,4)
		replace hous_paym = 0 if inlist(h5,3,4) & h8 == 1
	keep id00 hous hous_ownd hous_paym h5 h6 h8
	tempfile housing
	save `housing'

*** 1.7 Merge ------------------------------------------------------------------
	use `region', clear
		merge 1:m id00 using `roster'
			drop _merge
		merge 1:1 id00 d1 using `labourforce'
			drop if _merge == 2
			drop _merge
		merge 1:1 id00 d1 using `income'
			drop if _merge == 2
			foreach var of varlist yt_*_in {
				replace `var' = 0 if `var' == .
			}
			drop _merge
		merge m:1 id00 using `consumption'
			drop if _merge == 2
			foreach var of varlist cons_*_hh {
				replace `var' = 0 if `var' == .
			}
			drop _merge
		merge m:1 id00 using `housing'
			drop if _merge == 2
			drop _merge

	* Missing labour-module records (e.g. children) are non-employees
		replace p_employee7d = 0 if p_employee7d == .
		replace p_employee   = 0 if p_employee   == .

		qui sum ${hhweight}
		di as txt "Sum of hh weights: " r(sum)   // ~4.94m expected
		count                                   // 20,185 expected
		count if d1 == 1                        // 3,739 households expected

*** 1.8 Merge CEQ income concepts (household level, per capita) ----------------
	ren id00 hhid
	merge m:1 hhid using "${proc}PSE FIA 2017_master data_harm.dta", ///
	      keepusing(ym_pc yp_pc yn_pc yd_pc yc_pc yf_pc pov_line pcweight)
	tab _merge
	keep if _merge == 3
	drop _merge
	g poor = (yp_pc < pov_line)
	lab var poor "Poor at pre-fiscal income (yp_pc < national line)"
	tab poor [fw=int(${hhweight})]

	save "${proc}ECEQ_PSE_prep.dta", replace
