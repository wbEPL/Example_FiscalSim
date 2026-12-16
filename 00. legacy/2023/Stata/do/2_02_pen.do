/* Assume that:
	Palestine: waged employees have an employee and employer contribution, while the self-employed, or employer's have only an employee contribution 
	Israel: employers pay the same contribution as the self-employed, while waged employees get an employee and employer contribution */

	use "${temp}pit.dta", clear	

	* Pension income 

		g pen_publ_in = yt_retr_in
		g pen_publ_ri = pen_publ_in > 0 
			
		lab var pen_publ_in "Public pension"  //(civilian, military & heritage)
		lab var pen_publ_ri "Public pension recipient"
		assert !mi(pen_publ_in) & !mi(pen_publ_ri)

		qui sum pen_publ_in [w=weight] //if taxResidence == 1
		disp r(sum)/1e6  //729.7 m vs. 900.1 in 2016

	* Pension contributions
		* Palestine
			g con_pens_pi = (formal == 1)  //include all formal employees 
			tab scheme_type [aw=weight]
			disp $value_2
			disp $rate_2

			g con_pens_in = 0  
			
			* Waged employees 
				replace con_pens_in = ${rate_Total_1}*(ygt_wage_in) + ${value_Total_1} if con_pens_pi == 1 & scheme_type == 1 & inlist(workertype,1)
				replace con_pens_in = ${rate_Total_2}*(ygt_wage_in) + ${value_Total_2} if con_pens_pi == 1 & scheme_type == 2 & inlist(workertype,1)
				replace con_pens_in = ${rate_Total_4}*(ygt_wage_in) + ${value_Total_4} if con_pens_pi == 1 & scheme_type == 4 & inlist(workertype,1)
			* Self-employed / employers 
				replace con_pens_in = ${rate_Employee_1}*(ygt_wage_in) + ${value_Employee_1} if con_pens_pi == 1 & scheme_type == 1 & inlist(workertype,2,3)
				replace con_pens_in = ${rate_Employee_2}*(ygt_wage_in) + ${value_Employee_2} if con_pens_pi == 1 & scheme_type == 2 & inlist(workertype,2,3)
				replace con_pens_in = ${rate_Employee_4}*(ygt_wage_in) + ${value_Employee_4} if con_pens_pi == 1 & scheme_type == 4 & inlist(workertype,2,3) 
				lab var con_pens_in "Pension contributions"

			replace con_pens_pi = 0 if con_pens_in == 0 
			
		* Israel
			* Waged employees 
				replace con_pens_in = ${rate_Total}*ygt_wage_in/(1+${rate_Total}) if formal == 1 & taxResidence == 2 & inlist(workertype,1)  //assume income is net if employee / employer  
			* Self-employed / employers
				replace con_pens_in = ygt_wage_in/(1+${rate_Selfemployed}) if formal == 1 & taxResidence == 2 & inlist(workertype,2,3)  //assume income is gross if self-employed

				replace con_pens_in = 0 if taxResidence != 1
				replace con_pens_pi = 0 if taxResidence != 1

				qui sum con_pens_pi  [w=weight] //if taxResidence == 1
				disp r(sum)/1e3  //223 th (if we include employees only), or 297 th if we include 

		collapse (sum) dtx_pitx_in pen_publ_in con_pens_in, by(hhid weight hhsize)
		ren (*_in) (*_hh) 

		g con_hh = con_pens_hh

save "${temp}pit_pen.dta", replace 

******************************************************************************************************************************
* End 
******************************************************************************************************************************

		

		qui sum con_pens_hh [w=weight] //if taxResidence == 1
		disp r(sum)/1e6  //729.7 m vs. 900.1 in 2016
