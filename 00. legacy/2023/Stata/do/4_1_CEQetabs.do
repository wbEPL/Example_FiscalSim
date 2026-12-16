* Palestine Fiscal Incidence Analysis
* E-Section Output Tables 
* Maya Goldman
* 16th June 2021 

global cnv_2011 2.71875 //see _pov_intl.do for more info. This is the only conversion rate which gives accurate numbers at all three lines. 
	disp $cnv_2011
global cnv_2017 = 2.065210807891967    //Comes from email from poverty team, not from the database.  //`cpi2017'*`icp2017'
		disp $cnv_2017

use "${outputpath}\etabs.dta", clear

* Generate input locals 

		/*ceqppp2017, country("PSE") baseyear(2017) surveyyear(2016) locals
		loc icp2017 = 2.06630659103394  //Comes from email from poverty team, not from the database. 
		disp `icp2017'  //.57404492
		loc cpi_year_2017 = `cpibase'
		disp `cpi2017'
		loc cpi_survey_2016 = `cpisurvey'
		disp `cpi2016'  //110.74693
		loc cpi_survey_2016_17 = (`cpi_survey_2016' + `cpi_year_2017')/2
		loc cpi2017 = `cpi_survey_2016_17'/`cpi_year_2017'
		disp `cpi2017' */
		  


		loc ppp = 1
		loc cpibase = 1
		loc cpisurvey = 1
		disp `ppp'*(`cpisurvey'/`cpibase')  //0.735 

		loc ppplist_2011 ppp($cnv_2011) cpibase(`cpibase') cpisurvey(`cpisurvey') 
		loc ppplist_2017 ppp($cnv_2017) cpibase(`cpibase') cpisurvey(`cpisurvey')
		loc surveylist hsize(hhsize) // psu(cluster) strata(strata)
		loc povlist_2011 pl1(1.9) pl2(3.2) pl3(5.5) nationalm(pl_nat)  // nationalm(XXX) othere(XXX)   
		loc cutlist_2011 cut1(1.9) cut2(3.2) cut3(5.5) cut4(11.50) cut5(57.50)
		loc povlist_2017 pl1(2.15) pl2(3.65) pl3(6.85) nationalm(pl_nat)  // nationalm(XXX) othere(XXX)   
		loc cutlist_2017 cut1(2.15) cut2(3.65) cut3(6.85) cut4(14.5) cut5(71.5)
		loc titlelist country("West Bank & Gaza") surveyyear(2016/17) scen("PGT") project("WB") authors("Arden, Haydeeliz, Beenish, Maya")



* Income concept options *

		loc inclist_pdi 	m(yl_pc) mp(yp_pc) n(yn_pc) g(yg_pc) d(yd_pc) c(yc_pc) f(yf_pc)
		loc inclist_pgt 	m(ym_pc) mp(ye_pc) n(yk_pc) g(yr_pc) d(yd_pc) c(yc_pc) f(yf_pc)
		loc penslist 		pensions(pen_publ_pc)
		loc dtrlist     	dtransfers(dtr_cash_pc dtr_inkd_pc)
		loc dtxlist			dtaxes(dtx_pitx_pc dtx_prop_pc)
		loc conlist			contribs(con_pens_pc)
		loc itxlist			indtaxes(itx_vati_pc itx_vatd_pc itx_cusx_pc)
		loc sublist			sub(sub_elec_pc sub_fuel_pc)
		loc hltlist 		health(hlt_hosp_pc hlt_ambl_pc)
		loc edulist 		educ(edu_prim_pc edu_seco_pc)
		loc fisclist  	 	`penslist' `dtrlist' `dtxlist' `conlist' `itxlist' `sublist' `hltlist' `edulist'
		*loc paytaxes		paydtaxes(dtx_paye_pi dtx_sdlv_pi) paycontribs(con_uifd_pi con_cmpf_pi) payindtax(itx_tvat_ph itx_excs_ph itx_tfuel_ph)
 		*loc dbmarkersb  	recdtransfers(dtr_olda_ri dtr_disb_ri dtr_chds_ri dtr_depn_ri dtr_fost_ri dtr_hous_ri dtr_fbs_ri ) `paytaxes' 

 		 		
		loc ceqdes    		= 0 	// E1
		loc ceqpop    		= 0 	// E2
		loc ceqextpop 		= 0 	// E2b
		loc ceqlorenz 		= 0 	// E3
		loc ceqfi     		= 0 	// E5, E6
		loc ceqef     		= 0 	// E9
		loc ceqconc   		= 0 	// E10
		loc ceqfiscal 		= 0 	// E11
		loc ceqextend		= 1		// E12
		loc ceqmarg			= 0		// E13
		loc ceqefext		= 0		// E14
		loc ceqcoverage		= 0		// E18
		loc ceqgraphprog	= 0		// E24  
		loc ceqgraphconc	= 0		// E25 
		loc ceqgraphcdf		= 0		// E26
		loc ceqgraphfi		= 0		// E27


foreach year in 2011 2017{
	foreach scn in pdi pgt{

		svyset cluster [pw=hhweight], strata(strata)

	* Produce the etabs 

			if `ceqdes'{
					ceqdes using "${mwbe_`year'_`scn'}MWB2018_E1_March29_2018.xlsx", `inclist_`scn'' `fisclist' `surveylist' `titlelist' 
				}

			if `ceqpop'{
					ceqpop using "${mwbe_`year'_`scn'}MWB2018_E2_March29_2018.xlsx", `inclist_`scn'' `ppplist_`year'' `surveylist' `cutlist_`year'' `titlelist'
				}

			if `ceqlorenz'{
					ceqlorenz using "${mwbe_`year'_`scn'}MWB2018_E3_March29_2018.xls", `inclist_`scn'' `ppplist_`year'' `surveylist' `povlist_`year'' `cutlist_`year'' `titlelist'
				}

			if `ceqfi'{
					ceqfi using "${mwbe_`year'_`scn'}MWB2018_E5E6_March29_2018.xlsx", `inclist_`scn'' `ppplist_`year'' `surveylist' `povlist_`year'' `titlelist'
				}
		
			if `ceqconc'{
					ceqconc using "${mwbe_`year'_`scn'}MWB2018_E10_March29_2018.xlsx", noc nob `inclist_`scn'' `ppplist_`year'' `surveylist' `cutlist_`year'' `titlelist'
				}

			if `ceqfiscal'{
					ceqfiscal using "${mwbe_`year'_`scn'}MWB2018_E11_March29_2018.xlsx", noc nob negatives `inclist_`scn'' `fisclist' `ppplist_`year'' `surveylist' `cutlist_`year'' `titlelist'
				}

			if `ceqextend'{
					ceqextend using "${mwbe_`year'_`scn'}MWB2018_E12_March29_2018.xlsx", noc nob negatives `inclist_`scn'' `fisclist' `ppplist_`year'' `surveylist' `povlist_`year'' `cutlist_`year'' `titlelist'
				}

			if `ceqmarg'{
					ceqmarg using "${mwbe_`year'_`scn'}MWB2018_E13_March29_2018.xlsx", negatives `inclist_`scn'' `fisclist' `ppplist_`year'' `surveylist' `povlist_`year'' `titlelist'
				}

	}
}
