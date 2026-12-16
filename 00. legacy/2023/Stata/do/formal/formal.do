****************************************************************************************************************
* Examine the Labour Force Survey to determine a model for imputing formalEmployee employers and self-employed workers * 
****************************************************************************************************************

* 2 March 2022 * 
* Maya Goldman * 


* Preparation 
*******************************************************************************************
use "${temp}prep_pit.dta", clear
		
		drop if age <10 			//MG: we do this to match the LFS sample (10-98)
		g elig = (working == 1 & workingage == 1 & at_school == 0 & taxDisability == 0)
		g formal = formalEmployee
		g wb = (region == 2)
		ren highest_level educyr 
		recode governorate (1=45) (2=65) (3=60) (4=50) (5=1) (6=35) (7/8=40) (9=70) (10=15) (11=55) (12=20) (13=75) (14=30) (15=25) (16=5) (17=10), gen(district)
		recode region (1=2) (2=1), gen(wbgs)
		
		tab working [w=int(weight)]  //30% VS. 28.3 IN 2016  
		tab working if workingage == 1 [w=int(weight)]  //36.3 VS. 34.5% IN 2016  
		tab workertype [w=int(weight)]  //75% employees, 17% self-employed, and 6% employers 

tempfile pecs 
save `pecs'


use "${temp}indvLFS.dta", clear
	
	g regressionSupport = (working == 1 & workingage == 1 & at_school == 0)
	tab formal workertype [w=int(weight)], col nofreq

	* Share of self-employed that are formal 
		qui sum weight if workertype == 2
		loc selfemp_tot = r(sum)
		disp `selfemp_tot'  //216 vs. 168 th in 2016

		qui sum weight if workertype == 2 & formal == 1
		loc selfemp_form = r(sum)
		disp `selfemp_form'  //216 vs. 168 th in 2016

		global selfempShare = `selfemp_form'/`selfemp_tot'
		disp $selfempShare  //42.5% of self-employed are formal 

	* Share of employers that are formal 
		qui sum weight if workertype == 3
		loc emp_tot = r(sum)
		disp `emp_tot'  //216 vs. 168 th in 2016

		qui sum weight if workertype == 3 & formal == 1
		loc emp_form = r(sum)
		disp `emp_form'  //216 vs. 168 th in 2016

		global empShare = `emp_form'/`emp_tot'
		disp $empShare  //60% of employers are formal 
	
	tempfile lfs  
	save `lfs'


* Generate model for self-employed and employer  
*******************************************************************************************
* Employees
*******************************************************************************************
	
	* Generate model (just for checking)
		probit formal dwage contract_writt pension annualleave maternityleave healthins_inj healthins_pub healthins_priv payslip if workertype == 1 & working == 1 & workingage == 1 [w=int(weight)]   // no missing variables. 

		
* Self-employed 
*******************************************************************************************

	* Generate model 
		probit formal married female educyr refugee pubsector wb i. district if workertype == 2 & regressionSupport == 1 [w=int(weight)]   //nrchild noschool age
		
	* Apply to PECS 
		use `pecs', clear 
		predict prob_self if elig == 1 & workertype == 2
			lab var prob_self "Probabiity of being formally self-employed"
			replace prob_self = 1 if dtx_taxs_ph == 1 & workertype == 2 & elig == 1 //233 changes 
				/* replace the probability of being an income-tax payer = 1 if household reports paying taxes and worker type is 2 */

		gsort - prob_self 
		g cumulativeWeight = sum(weight) if elig == 1 & workertype == 2
		*browse prob_self cumulativeWeight workertype working formal

		qui sum weight if working == 1 & workingage == 1 & workertype == 2
		loc totselfemp = r(sum)
		disp `totselfemp'  //216 vs. 168 th in 2016 

		g cumulativeShare = cumulativeWeight/`totselfemp'     // sum of ewights as a share of toatl 
		*browse cumulativeShare cumulativeWeight weight prob_self workertype working formal
		replace formal = 1 if cumulativeShare <= $selfempShare & workertype == 2

		qui sum weight if formal == 1 & workertype == 2 
		loc formselfemp = r(sum)
		disp `formselfemp'

		disp `formselfemp'/`totselfemp'  //0.4564 vs. 0.4563
		drop cumulativeWeight cumulativeShare

		tempfile estimates1
		save `estimates1' 

* Employer
*******************************************************************************************
	
	* Generate model 
		use `lfs', clear 
				probit formal age female educyr refugee pubsector wb i.district if workertype == 3 & regressionSupport == 1 [w=int(weight)]  //i.district
	
	* Apply to PECS
		use `estimates1', clear 
		predict prob_emp if elig == 1 & workertype == 3
			lab var prob_emp "Probabiity of being a formal employer"
			replace prob_emp = 1 if dtx_taxs_ph == 1 & workertype == 3 & elig == 1  //233 changes 
			/* replace the probability of being an income-tax payer = 1 if household reports paying taxes and worker type is 3 */		

		gsort - prob_emp 
		g cumulativeWeight = sum(weight) if elig == 1 & workertype == 3

		qui sum weight if working == 1 & workingage == 1 & workertype == 3
		loc totemp = r(sum)
		disp `totemp'  //64 th 

		g cumulativeShare = cumulativeWeight/`totemp'     // sum of ewights as a share of toatl 
		replace formal = 1 if cumulativeShare <= $empShare & workertype == 3

		qui sum weight if formal == 1 & workertype == 3
		loc formemp = r(sum)
		disp `formemp'

		disp `formemp'/`totemp'

		assert formal == 1 if dtx_taxs_ph == 1 & inlist(workertype,2,3) & elig == 1
		assert formal == 1 if formalEmployee == 1
		
		keep hhid pid formal formalEmployee workertype weight wbgs pubsector

save "${in}\formal\formal_2023.dta", replace


use "${in}\formal\formal_2023.dta", clear 


qui sum formal [w=int(weight)] 
disp r(sum)/1e3  //519 th vs. 439 th formal in 2016 - looking good

tab workertype if formal == 1 [w=int(weight)] //386, 91.5 & 42.6 vs. 321 th, 76 th, 41 th in 2016 

bys workertype: tab wbgs if formal == 1 [w=int(weight)]  //X% are in Gaza vs. 21% in 2016 
tab wbgs pubsector if formal == 1 [w=int(weight)], nof row  //of those in Gaza, X% are in the private sector 


