* Individual preparation 

/* 

Questions: 
	1. Which districts are East Jerusalem? (Presumably I still need to exclude these districts from health and education services).

*/


use "${data_raw}\PSE_2023_PECS_v01_M_base.dta", clear
cap drop _m __00000*
merge m:1 id00 using "${data_raw}\hous.dta", keepusing(region gov_ej) assert(match) // nogen //21,797

* Education 
***************************************************************************************************

	global basc_maxgrade 9
	global seco_maxgrade 12

	cap drop __00*
	g hhid = id00
	g pid = d1
	unique hhid pid

	g at_school = inlist(ed1,0,1)
	ren ed7 school_type 
	g school_publ = (school_type == 1)

	ren ed3 highest_level
	g current_level = highest_level + 1
	g edu_prep_ri = (at_school == 1 & school_publ == 1 & ed1 == 0)
	g edu_basc_ri = (at_school == 1 & school_publ == 1 & ed1 == 1 & current_level <= ${basc_maxgrade})
	g edu_seco_ri = (at_school == 1 & school_publ == 1 & ed1 == 1 & current_level > ${basc_maxgrade} & current_level <= ${seco_maxgrade})
	g edu_tert_ri = (at_school == 1 & school_publ == 1 & ed1 == 1 & current_level > ${seco_maxgrade} & current_level <= 18)

	foreach lvl in prep basc seco tert{
		qui sum edu_`lvl'_ri [w=weight]
		disp r(sum)/1e3
	}

	/* 
		35.012665
		719.86682
		318.6901
		200.84502
	*/
	
	foreach lvl in prep basc seco tert{
		qui sum edu_`lvl'_ri if region == 2 [w=weight]
		disp r(sum)/1e3
	}

* Health 
***************************************************************************************************

* Insurance approach 
	g healthInsurance = (d8 == 1)
	lab var healthInsurance "Health insurnance [y=1,n=0]"

	g hlt_insr_ri = (healthInsurance == 1 & d9_1 == 1)
	lab var hlt_insr_ri "Health recipient (insurnance approach) [y=1,n=0]"

	tab healthInsurance hlt_insr_ri [w=int(weight)], nofreq row 
		//MG: 72.8% of those that have health insurance have govt insurance (very similar to 73.6 in 2016)
	tab hlt_insr_ri [w=int(weight)]  //57.7% of the pop. have used the govt insurance health system (vs. 66.4% in 2016)

* Actual consumption approach  
	g healthConsultation = (d12 == 1)
	tab healthConsultation [w=int(weight)]  //50.4% of individuals have had a hlt consultation in the last 6 months

	g hlt_usea_ri = (healthConsultation == 1 & d13 == 1)
	lab var hlt_usea_ri "Health recipient (actual use approach)"

	tab healthConsultation hlt_usea_ri [w=int(weight)], nofreq row  //69% of those who have used the system have used the govt system
	tab hlt_usea_ri [w=int(weight)]  //15.6% of the pop. have used the gov. health system 



* PIT
***************************************************************************************************

	lab var at_school "Currently attending school"
	bys id00: egen nr_univ_hh = total(edu_tert_ri)
	replace nr_univ_hh = 2 if nr_univ_hh > 1
	lab var nr_univ_hh "Number of university enrollees (hh)"
	recode highest_level (14=15) (15=16) (16=17) (17=20) (18 99=0), gen(educyr2)

	g female = (d4 == 2)
	g married = inlist(d21,2,3)  //what is the "legally married" option about? 
	g refugee = inlist(d7,1,2)
	g unregistered = (d7 == 2)
	lab var unregistered "Unregistered refugee [1=yes,0=no]"  //assume that unregistered refugees cannot be formal taxpayers 
	recode d6 (00=0), gen(age)
	tab age 

	g workingage = (age >= 15 & age <= 75) 
	lab var workingage "Working age dummy (15-75) [1=yes, 0=no]"
	tab workingage [w=int(weight)]  //64% vs. 65% in 2016 
				//Legal working age in Palestine is 15. Retirement age is 60. Noone in the dataset above 75 who is working.

	g working = inlist(l1,1,2)    // 1.1m individuals 
	lab var working "Currently working [1=Yes,0=No]"

	recode l5 (3=0) (4/5 = 1) (2=2) (1=3), gen(workertype)
	replace workertype = . if working == 0
	lab var workertype "Type of worker" 
	
	lab define workertype_lbl 0"Unpaid" 1"Employee" 2"Self-employed" 3"Employer"
	lab val workertype workertype_lbl
	tab workertype [w=int(weight)], m  //76% not working 

	g writtenContract = inlist(l7,1,2) 
	g pensionContributions = (l14_1 == 1)
	g annualLeave = (l14_2 == 1)
	g maternityLeave = (l14_4 == 1)

	g workplace = l6
	g sectorEmployer = l9
	g pubsector = inlist(sectorEmployer,5,6,7) 
	replace pubsector = 0 if working == 0 | workingage == 0 //in the same gov. or another gov. 
	lab var pubsector "Public sector worker [1=yes,0=no]"

	g under62 = (age < 62) //under60 in 2011 = under 48 in 2023 

* Establish place of tax residency 
	g taxResidence = .
	replace taxResidence = 1 if (gov_ej == 0 & !inlist(workplace,5,6) & working == 1)
	replace taxResidence = 2 if (gov_ej == 1 | inlist(workplace,5,6)) & working == 1

	lab define taxResidence_lbl 1"Palestine" 2"Israel"
	lab val taxResidence taxResidence_lbl
	tab taxResidence  //73% in Palestine

	g taxDisability = 0
	replace taxDisability = (inlist(d11_1,2,3)|inlist(d11_2,2,3)|inlist(d11_3,2,3)|inlist(d11_4,2,3)|inlist(d11_5,2,3)|inlist(d11_6,2,3)) if taxResidence == 1
	replace taxDisability = (l1==10 | d11_1 == 3 | d11_2 == 3 | d11_3 == 3 | d11_4 == 3 | d11_5 == 3 | d11_6 == 3) if taxResidence == 2
	lab var taxDisability "Tax exemption for disability [1=yes,0=no]"
	tab taxDisability [w=int(weight)]  //3.25% vs. 2.5% in 2016 
					//MG notes: assume that individuals with a disability that is either great difficulty, or completely can't see, hear, move, focus or communicate is a more than 50% disability as per the tax code  	


* Save dataset
*************************************************************************************************** 
	keep hhid pid weight at_school school_publ highest_level edu_* nr_univ_hh hlt_* female married refugee unregistered age under62 taxDisability taxResidence working workingage workertype workplace sectorEmployer ///
		pensionContributions writtenContract annualLeave maternityLeave pubsector sectorEmployer d3
		

	save "${data_raw}\indv.dta", replace //21,797


***************************************************************************************************
* Prep LFS for formal simulation (currently using 2017 - can update later if Arden wants)
***************************************************************************************************

*use "${raw_lfs}Data_e\LFS10Y-Q4-2017-E.dta", clear 
import spss using "${data_raw}\LFS10Y-Q4-2017-E.sav", clear
		ren RW weight 
		ren Pr1 age //Age = 10-98 
		g workingage = (age >= 15 & age <= 75)    //81.65 % 
		
		* Identify employee / self-employed / employer 

			g working = (PW01 == 1 | PW02 == 1 | PW03 == 1) 
			*tab working [w=int(weight)]  //27.54 
			*tab working if workingage == 1 [w=int(weight)]  //32.29% 

			*tab PW40 if workingage == 1 & working == 1 [w=int(weight)]
			recode Empstats (1=3) (3=1) (4=0), gen(workertype)
			*bys workertype: tab formalEmployee if working == 1 & workingage == 1 [w=int(weight)]
			ren PW49 inctaxDeducted_wage1
			ren PW76 inctaxDeducted_wage2
			ren PW51 registeredBusiness
			ren PW50 sector
			* formalEmployee employee 
		g unregistered = (HR5 == 2)
		g formal = 0
		replace formal = 1 if workertype == 1 & workingage == 1 & unregistered == 0  & (inctaxDeducted_wage1 == 1 | inctaxDeducted_wage2 == 1 )  //HR5 is unregistered
		replace formal = 1 if inlist(workertype,3,2) & workingage == 1 & unregistered == 0 & registeredBusiness == 1 
		
		*tab formal if workertype == 1 & working == 1 & workingage == 1 [w=int(weight)]   //49.93 vs. 39.48
		*tab formal if workertype == 2 & working == 1 & workingage == 1 [w=int(weight)]   // Self-employed - 45.68
		*tab formal if workertype == 3 & working == 1 & workingage == 1 [w=int(weight)]	// Employer - 65.02%
		
		g pubsector = (sector == 1 | sector == 2)
		tab wbgs if formal == 1 [w=int(weight)]  //21% are in Gaza 
		tab wbgs pubsector if formal == 1 [w=int(weight)], nof row  //of those in Gaza, 27% are in the private sector 


* Employee simulation strategy 
***********************************************************************************************
* Coefficients for a Probit regression: 

		* Marriage status 

		g married = (Maritals == 2)

		replace dwage = 0 if dwage == .
		
		g pension = (PW42 == 1) 
		g annualleave = (PW43 == 1) 
		g sickleave = (PW44 == 1) 
		g maternityleave = (PW45 == 1) 
		g training = (PW46 == 1) 
		g healthins_priv = (PW471 == 1) 
		g healthins_pub = (PW472 == 1) 
		g healthins_inj = (PW473 == 1) 
		g payslip = (PW48 == 1) 
		g contract_writt = (PW41 == 1 | PW41 == 2)
		g inctax = (inctaxDeducted_wage1 == 1)
		

		tab pubsector if wbgs == 2 & formal == 1 
		tab wbgs if formal == 1 [w=int(weight)]
		tab wbgs

		foreach var in formal dwage contract_writt pension annualleave sickleave maternityleave training healthins_inj healthins_pub healthins_priv payslip workertype working workingage{
			assert !mi(`var') if workertype == 1
		}

		g female = (HR2==2)
		g refugee = inlist(HR5,1,2)
		g noschool = (Pr2 == 4)
		ren Pr3 educyr
		g wb = (wbgs == 1)
		g at_school = (Pr2 == 1)
		ren ID6 district 

		numlabel, add
		tab district

		drop PW* 
		save "${data_raw}\indvLFS.dta", replace

***************************************************************************************************
* End 
***************************************************************************************************
