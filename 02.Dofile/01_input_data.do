* Preparing input data

use "${data_raw}/${CCC}_FiscalSim_dem_inc_data_raw.dta", clear
keep hh_id p_id hh_size weight age wage self_inc strata region formal_wage formal_self cap_income_hh agri_inc_hh priv_trans_hh lab_pens soc_pens unem_ben other_ben study med_ins hospital_days workertype edu_prep_ri edu_basc_ri edu_seco_ri edu_tert_ri school_publ yd_pc yd_pa pl_* yt_labr_in yt_prop_in yt_hh formal yt_sh scheme_type pcweight hhsize eqq eq23


egen pit_base = rowtotal(yt_labr_in yt_prop_in)
replace pit_base = pit_base*yt_sh
*drop if hh_id ==. 
* hh size (we count inly those who are present)
bysort hh_id: egen double hh_size_test = count(p_id)
	assert hh_size == hh_size_test 
	
* weight
rename pcweight ind_weight
gen hh_weight = ind_weight / hh_size
label variable hh_weight "Household weight"

* age
gen kid_age = (age < 18) 
gen pens_age = (age > 64)
gen work_age = 1 - kid_age - pens_age 

* number of members
foreach var in kid_age work_age pens_age  {
bysort hh_id: egen double n_`var'=total(`var')
}

// small household keep that can be rechecked 
	drop if( p_id==. | region ==.) & (n_kid_age + n_work_age + n_pens_age != hh_size)
	


assert n_kid_age + n_work_age + n_pens_age == hh_size

**household type
gen hh_type = .
replace hh_type = 1 if n_kid_age == 1 & n_work_age + n_pens_age >= 2
replace hh_type = 2 if n_kid_age == 2 & n_work_age + n_pens_age >= 2
replace hh_type = 3 if n_kid_age > 2 & n_work_age + n_pens_age >= 2
replace hh_type = 4 if n_kid_age > 0 & n_work_age + n_pens_age < 2
replace hh_type = 5 if n_work_age == hh_size
replace hh_type = 6 if n_pens_age == hh_size 
replace hh_type = 7 if n_work_age + n_pens_age == hh_size & n_pens_age > 0 & n_work_age > 0
assert !missing(hh_type)

#delimit ;
label def hh_type
1	"two adults (or more) and 1 child"
2	"two adults (or more) and 2 children"
3	"two adults (or more) and 3+ children"
4	"one adult and child(ren)"
5	"only working age adults"
6	"only pensioners"
7	"mixed adults, no children"
, replace ;
#delimit cr
la val hh_type hh_type
label variable hh_type "Household composition"

rename wage wage_net
rename self_inc self_inc_net





	keep if region ==2
// import data from datalibweb for icp and cpi	
*cap drop hhsize 

gen double hhid = hh_id
gen double pid = p_id

tostring hhid, replace format(%04.0f)
tostring pid, replace format(%02.0f) 

	merge 1:1 hhid pid using "$data_presim/datalibweb_GMD_PSE.dta", nogen keepusing(cpi2017 cpi2021 icp2017 icp2021 welfare spdef weight_h spdef) keep(match)
	rename welfare welfare_gmd
	
*Poverty lines
		global icp_2017 = 2.007352 // put values for your country
		global cpi_cumulative = 1.078068 // cumulative CPI between 2021 and Survey Year (SY)

		gen def_sp_tmp_int = yd_pa/welfare_gmd


		
		cap drop pl_*
		gen pl_nat = 11028.52 
		gen pl_int30 = 3.0*365*cpi2021*icp2021*def_sp_tmp_int
		gen pl_int42 = 4.20*365*cpi2021*icp2021*def_sp_tmp_int
		gen pl_int83 = 8.30*365*cpi2021*icp2021*def_sp_tmp_int

		label variable pl_nat "National poverty line per capita for 12 months"
		label variable pl_int30 "International povert line 3.0 USD/day in 2017 PPP, annualized"
		label variable pl_int42 "International povert line 4.2 USD/day in 2017 PPP, annualized"
		label variable pl_int83 "International povert line 8.3 USD/day in 2017 PPP, annualized"
	
	cap gen pcweight = weight*hh_size
	g paweight = weight*eqq*eq23
	
	**# More Poverty lines in nominal terms
*-----------------------------------------------------------------------	
		gen pline_nom = pl_nat
		gen line_1_17 = 2.15*365*cpi2017*icp2017*def_sp_tmp_int
		gen line_2_17 = 3.65*365*cpi2017*icp2017*def_sp_tmp_int
		gen line_3_17 = 6.85*365*cpi2017*icp2017*def_sp_tmp_int
		gen line_1_21 = 3.0*365*cpi2021*icp2021*def_sp_tmp_int
		gen line_2_21 = 4.2*365*cpi2021*icp2021*def_sp_tmp_int
		gen line_3_21 = 8.3*365*cpi2021*icp2021	*def_sp_tmp_int
		
	povdeco yd_pa [w=pcweight] if region==2, varpl(pl_nat)
	povdeco welfare [w=weight_h], varpl(pl_nat)

	* Refresh household typologies from the E-CEQ output, rather than relying
	* on any older copies in the raw demographic file. Use distinct label
	* names so pre-existing raw-data labels cannot override the E-CEQ labels.
	tempfile eceq_typologies
	preserve
		use "${data_presim}/ECEQ_PSE_household.dta", clear
		isid hh_id
		keep hh_id $eceq_typologies
		foreach typology of global eceq_typologies {
			local lbl : value label `typology'
			if "`lbl'" != "" {
				label copy `lbl' eceq_`typology', replace
				label values `typology' eceq_`typology'
			}
		}
		save `eceq_typologies', replace
	restore
	* Allow extra households in the E-CEQ file, but require every retained
	* demographic record to match and have a nonmissing typology.
	merge m:1 hh_id using `eceq_typologies', assert(match using) keep(match) nogen
	foreach typology of global eceq_typologies {
		assert !missing(`typology')
	}

	isid hhid pid
save "${data_presim}/${CCC}_FiscalSim_dem_inc_data.dta", replace

*keep hh_id p_id ${dem_list}
save "${data_presim}/${CCC}_FiscalSim_dem_data_SY.dta", replace


collapse (sum) ind_weight, by(hh_id)
tempfile weights
save `weights'

use "${data_raw}/${CCC}_FiscalSim_exp_data_raw.dta", clear

cap gen int exp_form = 2 - place_purchase

	keep if region ==2

isid hh_id exp_type exp_form
assert !mi(exp_value)

save "${data_presim}/${CCC}_FiscalSim_gross_exp_data_SY.dta", replace

* calculate consumption shares
merge m:m hh_id using `weights', nogen keep(match) 
replace exp_value = exp_value * ind_weight
collapse (sum) exp_value, by(exp_type)

label variable exp_type "product level expenditure identifiar"

egen total_exp = total(exp_value)
gen exp_share = exp_value / total_exp
egen total_share = total(exp_share)
	assert abs(total_share - 1) < 10 ^ (-5)
keep exp_type exp_share
isid exp_type
save "${data_presim}/${CCC}_FiscalSim_exp_shares_data.dta", replace


// Recall the input-output matrix and define variables as needed. 

use "${data_raw}/ioAug.dta", clear
		ren augSectorCode Sector 
		
	save "$data_presim/${CCC}_IO_matrix.dta", replace 	
		