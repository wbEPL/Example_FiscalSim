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
*  02 — HOUSEHOLD-LEVEL VARIABLES AND E-CEQ TYPOLOGIES
*  Source: "02_PSE_Gender_26Oct.do" (working version 20 Nov 2023), lines 1-329
*  (the code after line 330 was scratch / commented out and is not carried over).
*
*  Typologies (Grown, Jellema and Tiwari 2022; Armenia application, Fuchs 2022):
*   cat_hh    Typology 1 - Gender majority of adults
*   cat_fis   Typology 2 - Gender majority of labour earners (headcount)
*   cat_three Typology 3 - Gender sustaining household earnings (income share)
*   cat_four  Typology 4 - Dependency structure (children / elderly)
*   cat_dep   Typology 5 - Age of dependent children (0-5 / 6-14)
*
*  Fixes relative to the original:
*   - Typology 2: the shares hh_p*_f (hh_p*_m) are missing when a household has
*     no adult women (men). Stata treats missing as +infinity, so households
*     with no adult women were classified "female majority earners". Missing
*     shares are now set to 0. The "no earners" category now uses employees
*     AND self-employed (the original tested employees only).
*   - Typology 3: zero-income households have missing shares; the original
*     relied on the order of `replace' to get them into category 4. Now explicit.
*   - Typology 4 / 5: the original conditions overlapped and depended on the
*     order of `replace' (e.g. "hh_nchild>=0 & hh_nelder>=0" is always true).
*     Rewritten as mutually exclusive conditions with the same intended meaning.
*   - Value labels attached to every typology; one save at the end.
*******************************************************************************/

	
		use "${data_raw}\incm.dta", replace
		merge m:1 hhid using "${data_raw}\hous.dta", nogen 
		merge 1:1 hhid pid using "${data_raw}\indv.dta", nogen
		merge 1:1 hhid pid using "${data_raw}\formal_2023.dta" , nogen
		
		
		* ---- Parameters --------------------------------------------------------------
			global childage  14      // children = age <= 14 (report: 0-14)
			global elderage  65      // elderly  = age  > 65
			global majority  0.60    // income-share threshold for typology 3
			global hhweight  weight
			
			* Region (1 = West Bank, 2 = Gaza, 3 = East Jerusalem)
			g wb   = (region == 1)
			g gaza = (region == 2)
			g ej   = (region == 3)
			 cap g wbgs = cond(region == 2, 2, 1)
		
// the next few lines must be checked. a lot of the variables defined are dependent on the variable "relation", which is may not be correct. 		
		gen double d1 = id00
		gen d4 		  = female
		cap gen d6	  = age
		gen d7 		  = refugee
		gen d18 	  = highest_level
		gen d3		  = pid
		
		g p_employee   = yt_wage_in >0 & yt_wage_in!=.
		
		ren d3 relation
		
		
		* Relationship-based household roles
		g head          = (relation == 1)
		g spouse        = (relation == 2)
		g children      = (relation == 3)             // child of head
		g son           = (relation == 3 & female == 0)
		g daughter      = (relation == 3 & female == 1)
		g seniors       = (age > ${elderage} & inlist(relation,4,6,9,10))
		g adult         = inrange(age,18,65)
		g married_adult = (adult == 1 & married == 1)
		g male_headed   = (female == 0 & relation == 1)
		g female_headed = (female == 1 & relation == 1)
		g son_u5        = (son & age <= 5)
		g son_6_14      = (son & inrange(age,6,14))
		g daughter_u5   = (daughter & age <= 5)
		g daughter_6_14 = (daughter & inrange(age,6,14))
		g child_u5      = (relation == 3 & age <= 5)
		g child_6_14    = (relation == 3 & inrange(age,6,14))
		
		
		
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
		/*
		g p_single   = (single == 1)
		g p_divorced = (divorced == 1)
		g p_widow    = (widowed == 1)
		*/
		g p_noeduc   = (no_school == 1)
		g p_eductert = (diploma_school == 1 | bach_school == 1 | ///
		                masters_school == 1 | phd_school == 1)
		g p_ref      = d7
		lab var p_child "Child (age <= ${childage})"
		lab var p_adult "Adult (age >  ${childage})"
		lab var p_elder "Elderly (age > ${elderage})"
		

*** 2.1 Employment status of adults -------------------------------------------
	g p_selfempl = yt_self_in>0 & yt_self_in!=. if p_adult == 1
	replace p_selfempl = 0 if p_selfempl == .
	replace p_employee = 0 if p_adult == 0
	egen p_working = rowmax(p_employee p_selfempl)
	lab var p_employee "Employee (last 7 days)"
	lab var p_selfempl "Self-employed"
	lab var p_working  "Employee or self-employed"

*** 2.2 Household composition counts -------------------------------------------
	bys hhid: egen hh_size        = count(d1)
	bys hhid: egen hh_nadult      = total(p_adult)
	bys hhid: egen hh_nchild      = total(p_child)
	bys hhid: egen hh_nelder      = total(p_elder)
	bys hhid: egen hh_nchildren   = total(children)        // children of head
	bys hhid: egen hh_nchild_u5   = total(child_u5)
	bys hhid: egen hh_nchild_6_14 = total(child_6_14)
	bys hhid: egen hh_seniors     = total(seniors)

	g aux = (p_adult == 1 & p_female == 0)
	bys hhid: egen hh_nmale   = total(aux)
	replace aux = (p_adult == 1 & p_female == 1)
	bys hhid: egen hh_nfemale = total(aux)
	replace aux = (p_child == 1 & p_female == 0)
	bys hhid: egen hh_nboy    = total(aux)
	replace aux = (p_child == 1 & p_female == 1)
	bys hhid: egen hh_ngirl   = total(aux)
	drop aux

	lab var hh_nadult  "Adults in hh"
	lab var hh_nchild  "Children (0-${childage}) in hh"
	lab var hh_nelder  "Elderly (>${elderage}) in hh"
	lab var hh_nmale   "Adult men in hh"
	lab var hh_nfemale "Adult women in hh"

*** 2.3 Household structure dummies -------------------------------------------
	g hh_onepers     = (hh_size == 1)
	g hh_couple      = (hh_nmale == 1 & hh_nfemale == 1 & hh_nchild == 0)
	g hh_couplechild = (hh_nmale == 1 & hh_nfemale == 1 & hh_nchild >  0)
	g hh_onepar      = (hh_nadult == 1 & hh_nchild > 0)
	g hh_nuc         = (hh_onepar == 1 | hh_couple == 1 | hh_couplechild == 1)
	g hh_ext         = (hh_nuc == 0 & hh_onepers == 0)
	
*** 2.4 Employment shares of adults, by sex -----------------------------------
	foreach x in employee selfempl working {
		g aux = p_`x' if p_adult == 1
		bys hhid: egen auxsum = total(aux)
		g hh_p`x'_a = auxsum/hh_nadult
		drop aux auxsum
		g aux = p_`x' if p_female == 1 & p_adult == 1
		bys hhid: egen auxsum = total(aux)
		g hh_p`x'_f = auxsum/hh_nfemale
		drop aux auxsum
		g aux = p_`x' if p_female == 0 & p_adult == 1
		bys hhid: egen auxsum = total(aux)
		g hh_p`x'_m = auxsum/hh_nmale
		drop aux auxsum
		* FIX: no adult women / men in hh -> share is 0, not missing
		replace hh_p`x'_f = 0 if hh_nfemale == 0
		replace hh_p`x'_m = 0 if hh_nmale   == 0
		replace hh_p`x'_a = 0 if hh_nadult  == 0
	}
	* Number of earners by sex (headcount)
	g aux = p_working if p_female == 1 & p_adult == 1
	bys hhid: egen hh_nearn_f = total(aux)
	drop aux
	g aux = p_working if p_female == 0 & p_adult == 1
	bys hhid: egen hh_nearn_m = total(aux)
	drop aux

*** 2.5 Labour income by sex ---------------------------------------------------
	g fem_income = (yt_wage_in + yt_self_in) * (p_female == 1)
	g m_income   = (yt_wage_in + yt_self_in) * (p_female == 0)
	bys hhid: egen fem_income_hh = total(fem_income)
	bys hhid: egen m_income_hh   = total(m_income)
	g total_income_hh = fem_income_hh + m_income_hh
	g share_inc_fem = fem_income_hh/total_income_hh
	g share_inc_mal = m_income_hh/total_income_hh
	lab var share_inc_fem "Share of hh labour income earned by women"

*** 2.6 TYPOLOGY 1 — gender majority of adults --------------------------------
	g cat_hh = .
	replace cat_hh = 1 if hh_nmale   >  hh_nfemale
	replace cat_hh = 2 if hh_nfemale >  hh_nmale
	replace cat_hh = 3 if hh_nfemale == hh_nmale
	lab def cat_hh 1 "Majority male adults" 2 "Majority female adults" 3 "No majority"
	lab val cat_hh cat_hh
	lab var cat_hh "T1: Gender majority of adults"
	assert !mi(cat_hh)

*** 2.7 TYPOLOGY 2 — gender majority of labour earners (headcount) ------------
	g cat_fis = .
	replace cat_fis = 1 if hh_nearn_f >  hh_nearn_m
	replace cat_fis = 2 if hh_nearn_f <  hh_nearn_m
	replace cat_fis = 3 if hh_nearn_f == hh_nearn_m & (hh_nearn_f + hh_nearn_m) > 0
	replace cat_fis = 4 if (hh_nearn_f + hh_nearn_m) == 0
	lab def cat_fis 1 "Female majority labour earners" 2 "Male majority labour earners" ///
	                3 "Equal number of male and female earners" 4 "No labour earners"
	lab val cat_fis cat_fis
	lab var cat_fis "T2: Gender majority of labour earners"
	assert !mi(cat_fis)

*** 2.8 TYPOLOGY 3 — gender sustaining household earnings (income share) ------
	g cat_three = .
	replace cat_three = 4 if total_income_hh == 0
	replace cat_three = 1 if share_inc_fem >= ${majority} & total_income_hh > 0
	replace cat_three = 2 if share_inc_mal >= ${majority} & total_income_hh > 0
	replace cat_three = 3 if share_inc_fem <  ${majority} & share_inc_mal < ${majority} & total_income_hh > 0
	lab def cat_three 1 "Female-sustained (women >= 60% of labour income)" ///
	                  2 "Male-sustained (men >= 60% of labour income)"     ///
	                  3 "Shared (neither sex >= 60%)" 4 "No labour income"
	lab val cat_three cat_three
	lab var cat_three "T3: Gender sustaining household earnings"
	assert !mi(cat_three)

*** 2.9 TYPOLOGY 4 — dependency structure --------------------------------------
	g cat_four = .
	replace cat_four = 1 if hh_nchild >  0 & hh_nelder >  0
	replace cat_four = 2 if hh_nchild >  0 & hh_nelder == 0
	replace cat_four = 3 if hh_nchild == 0 & hh_nelder >  0
	replace cat_four = 4 if hh_nchild == 0 & hh_nelder == 0
	lab def cat_four 1 "Children and elderly" 2 "Children, no elderly" ///
	                 3 "Elderly, no children" 4 "No children, no elderly"
	lab val cat_four cat_four
	lab var cat_four "T4: Dependency structure"
	assert !mi(cat_four)

*** 2.10 TYPOLOGY 5 — age of dependent children --------------------------------
	g cat_dep = .
	replace cat_dep = 1 if hh_nchild_u5 >  0 & hh_nchild_6_14 == 0
	replace cat_dep = 2 if hh_nchild_u5 == 0 & hh_nchild_6_14 >  0
	replace cat_dep = 3 if hh_nchild_u5 >  0 & hh_nchild_6_14 >  0
	replace cat_dep = 4 if hh_nchild_u5 == 0 & hh_nchild_6_14 == 0
	lab def cat_dep 1 "Children 0-5 only" 2 "Children 6-14 only" ///
	                3 "Children 0-5 and 6-14" 4 "No children 0-14"
	lab val cat_dep cat_dep
	lab var cat_dep "T5: Age of dependent children"
	assert !mi(cat_dep)

*** 2.11 Checks and save -------------------------------------------------------
	qui sum ${hhweight}
	di as txt "Sum of hh weights: " r(sum)
	count
	count if d1 == 1
	foreach c in cat_hh cat_fis cat_three cat_four cat_dep {
		tab `c' [fw=int(${hhweight})] if d1 == 1
	}
	
	 gen double hh_id = hhid
	 gen double p_id = pid 

	save "${data_presim}/ECEQ_PSE_individual.dta", replace

	* Household-level file (one row per household)
	duplicates drop hhid, force
	keep hhid hh_i region wb gaza ej ${hhweight} pcweight hhsize hh_* ///
	     cat_* share_inc_* fem_income_hh m_income_hh total_income_hh ///
	     /* ym_pc yp_pc yn_pc yd_pc yc_pc yf_pc pov_line poor */  female_headed
		 
		
	save "${data_presim}/ECEQ_PSE_household.dta", replace
