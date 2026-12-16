/* Custom Duties */
**********************************************************

/* 
	Assume that people in EJ are paying the Israeli tax rates, and those in WB are paying the Palestine tax rates.
*/

	use "${temp}cons.dta", clear
	assert purc == 0 if durables == 1 | rent_imp == 1 | ownc == 1 | gifts == 1


*B2. Netting down expenditures, differentiated by location (labels say grossing up, and we don't want to change the do-files)
	g purcGross = purc
	replace purcGross = purc/(1 + duty_rate_pa + vat_pa) if region == 2 & gov_ej == 0  //West Bank, deflated by Palestinian VAT rates
	replace purcGross = purc/(1 + duty_rate_isr + vat_isr) if gov_ej == 1 //East Jerusalem, deflated by Israeli VAT rates
	assert purcGross == purc if region == 1 //Gaza, assume no duty

	
*B3. Calulate direct effects from VAT, differentiated by location
	g itx_cust_hh = 0
	replace itx_cust_hh = purcGross*duty_rate_isr if region == 2 & gov_ej == 0 //EJ
	replace itx_cust_hh = purcGross*duty_rate_pa if gov_ej == 1 //WB
	assert itx_cust_hh == 0 if region == 1 //Gaza
	
*B6. Aggregate results at the HH level
	
	collapse (sum) itx_cust*, by(hhid weight)
	save "${temp}itx_cust.dta", replace


**********************************************************
* End 


/* 
	qui sum itx_cust_hh [w=weight]
	disp r(sum)/1e6
*/
