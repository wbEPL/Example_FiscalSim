************************************************************
* Education
************************************************************
	//MG: why in 2016 did we only ajust the numbers of primary school recipients, and not secondary? 

global edulevels prep basc seco //tert - don't have tertiary education expenditures, so can't run these for the minute //specify here which levels you want to run the model for   

* Import education subsidies and turn to globals 	
import excel using "$inputs", clear sheet("edu") firstrow
	keep if year == $year
	keep type exp enrol subsidy  

	sort type 
	levelsof(type), loc(level)
	
	loc i = 1
	foreach lvl in `level'{
		global subsidy_`lvl' = subsidy[`i']
		global enrol_`lvl' = enrol[`i']
		loc ++i
	}

* Read in survey data 
	use "${temp}indv.dta", clear
	foreach lvl in `level'{
		assert edu_`lvl'_ri == 0 if school_publ == 0  	
	}
	

*Random selection of education beneficiaries to reach admin number

	foreach lvl in $edulevels{
		ren edu_`lvl'_ri edu_`lvl'_el   //these are the eligible population
		wsample edu_`lvl'_el if edu_`lvl'_el == 1 [aw=weight], value(${enrol_`lvl'}) newvar(edu_`lvl'_ri) seed(0001021) //Q: Why ado is not running now?	
	}
	
	recode edu_* (.=0)

	foreach lvl in $edulevels{
		tab edu_`lvl'_ri [w=int(weight)]  // Check recipient numbers 
		g edu_`lvl'_in = ${subsidy_`lvl'}*edu_`lvl'_ri // Allocate the subsidies
	}

collapse (sum) edu_*_in, by (hhid)
ren (*_in) (*_hh)

egen edu_hh = rowtotal(edu_*_hh)

save "${temp}edu.dta", replace


