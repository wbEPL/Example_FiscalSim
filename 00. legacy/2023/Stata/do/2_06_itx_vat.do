/*

Notes from 2016: 
	Take estimates of consumption informality - ranging from 78% in decile 1 to 48% in decile 10. 
	In the Bachas paper, total household consumption includes market and non-market transactions. 
	So we calculate in the PECS the self-consumption share by decile, and then we deduct the self-consumption to get the rate for market goods only. 
	After using informality we come up with too-low a number, and so we use a scaling factor to increase the size to match the amounts in the national accounts. 

Notes from 2023:
	Fixed some errors in the model i.e.: 
		a. calculating a different indirect effect rate for EJ and non-EJ WB regions. 
		b. Calculating the direct shock to feed into the direct effects should take into account the share of zero-rated goods. 
		c. update the .ado from the costpush to the vatpush algorithm. 
		d. coming up with about 80% of the admin total - no need for scaling, I don't think. 

*/


* 1. Set simulation parameters
*********************************************************************
	tempfile vat_ind_wb vat_ind
	global vat_wb = 0.16 //Standard VAT rate for Palestine
	global vat_ej = 0.17 //Standard VAT rate for Israel
	global vat_scale = 1.5976   //Scaling factor to match the VAT effective rate of 6.6%
	global std_sectors "inlist(augSectorCode,2,3,4,5,6,8,9,10,12,14,15,17,19,22,24,25)"
	global fixprice "3 4 6"  
		/* IO sectors that with imported share higher than 50% 
			(e.g. tradable price likely not affected by indirect effects: Mining, Petroleum products and electricity) */


* 2. Calculate indirect effects 
*********************************************************************

	use "${temp}IOxZeroratedshare.dta", clear 
	
	* Mark whether sectors are fixed, costpush and vatable
		g fixed = 0
		g cp = 1
		g vatable = 0 
		lab var fixed "Price-regulated sector [1=y]"
		lab var cp "Non-regulated / cost-push sector [1=y]"
		lab var vatable "VATable sector (not exempt, nor regulated) [1=y]"

		foreach sec in $fixprice{
			replace fixed = 1 in `sec'  
			replace cp = 0 in `sec'
		}
		replace vatable = 1 - exempted - fixed


	* Specify the average statutory VAT rate for each IO sector  
	foreach reg in wb ej{
		g vat_rate_dir_`reg' = 0 
		replace vat_rate_dir_`reg' = ${vat_`reg'}*(1-`reg'_zxshare) if ${std_sectors}
	}
			
	preserve
		vatpush sector_*, exempt(exempted) costpush(cp) shock(vat_rate_dir_wb) vatable(vatable) gen(i_eff_wb) 
		save `vat_ind_wb'
	restore 
		vatpush sector_*, exempt(exempted) costpush(cp) shock(vat_rate_dir_ej) vatable(vatable) gen(i_eff_ej) 
	merge 1:1 augSectorCode using `vat_ind_wb', keepusing(i_eff_wb) assert(match) nogen

	keep augSectorCode exempted i_eff_wb i_eff_ej
	sort augSectorCode

	sum i_eff_wb i_eff_ej

	tempfile vat_ind 
	save `vat_ind'


* 3. Allocate direct and indirect VAT rate (differentiated by region)
*********************************************************************

	use "${temp}cons.dta", clear 
	merge m:1 augSectorCode using `vat_ind', keep(match) nogen  //drop the 4 sectors without consumption items in the survey 
	recode exempt_pa exempt_isr zero_pa zero_isr inf_mkt (.=0)

	g vat_drate = 0 
	replace vat_drate = ${vat_wb} if region == 2 & gov_ej == 0 & exempt_pa == 0 & zero_pa == 0
	replace vat_drate = ${vat_ej} if region == 2 & gov_ej == 1 & exempt_isr == 0 & zero_isr == 0
	assert vat_drate == 0 if region == 1  //No VAT in Gaza

	g vat_irate = 0 
	replace vat_irate = i_eff_wb if region == 2 & gov_ej == 0 
	replace vat_irate = i_eff_ej if region == 2 & gov_ej == 1
	assert !mi(vat_irate) & !mi(vat_drate)
	assert vat_irate == 0 if region == 1  //No VAT in Gaza 

	sum vat_drate vat_irate //MG: why is the indirect effects rate higher than the direct effects rate?

	* Annual purchases and disaggregate between formal and informal purchases

	g purc_frml = 0 
	g purc_infr = 0  
	replace purc_frml = purc*(1-inf_mkt) if region == 2
	replace purc_infr = purc*(inf_mkt) if region == 2
	assert purc == 0 if region == 1 


 
* 4. Netting down for VAT (differentiated by formal vs. informal)
*********************************************************************

	g net_purc_frml = purc_frml/((1+vat_drate)*(1+vat_irate))  	//formal goods get direct and indirect rates applied 
	g net_purc_infr = purc_infr/(1+vat_irate)  					//informal goods get indirect rates applied only 
	egen net_purc = rowtotal(net_purc_frml net_purc_infr)
	
	assert net_purc == 0 if region == 1
	assert net_purc_frml == 0 if region == 1
	assert vat_drate == 0 if region == 1
	assert vat_irate == 0 if region == 1

* 5. Calculating VAT 

	g itx_vatd_hh = 0
	replace itx_vatd_hh = net_purc_frml*((1+vat_drate)*(1+vat_irate)-1) if region == 2

	assert purc >= net_purc
	g itx_vatt_hh = 0
	replace itx_vatt_hh = purc - net_purc if region == 2
	g itx_vati_hh = 0
	replace itx_vati_hh = itx_vatt_hh - itx_vatd_hh if region == 2
	assert itx_vatt_hh == 0 if region == 1

	sum vat_drate if exempted == 0  
	sum vat_irate if exempted == 1 

	assert itx_vatt_hh >= 0 

collapse (sum) itx_vat*, by(hhid id00 weight gov_ej)

save "${temp}vat.dta", replace

*collapse (sum) itx_vat* [pw=weight], by(gov_ej)



*********************************************************************
* End 
*********************************************************************


