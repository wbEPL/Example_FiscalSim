****************************************************
*Country: PALESTINE
* Survey year 2023 
* TTL: Arden Finn
*Consultant: Maya Goldman 
****************************************************

	set more off, permanently 
	*window manage prefs default
	clear all 
	set type double

/*
	local packages quantiles listsome ineqdeco povdeco concindex glcurve
	foreach package in `packages' {
		capture which `package'
			if _rc == 111 {
				ssc install `package'
				}
			}
	net install dm79, from(http://www.stata.com/stb/stb56) 	
*/
	set varabbrev on 

	**SET UP Folders**

	* Arden 
	 if "`c(hostname)'"=="PCACL-D68PYD3" {  
		global main "C:\Users\WB512260\OneDrive - WBG\West Bank and Gaza\CEQ\PSE CEQ Full Report\Stata\"
	}

	* Maya 
	 else if inlist("`c(username)'","gaiam") {
	 	global main "C:\Documents\Projects\CEQ_PSE_2023\"
	 	global data "C:\Documents\_Data\Palestine"
	 }


	* If none of above cases, give an error
	else {
	  noi disp as error _newline "{phang}Your username [`c(username)'] could not be matched with any profile. Please update the master do-file accordingly and try again.{p_end}"
	  error 2222
	}

	cd "${main}"

	global year 			2023
	global version			"v1.5.3"

	global do 				"do\"
	global ado 				"C:\Documents\Projects\_ados\" 

* Raw data folders 
	global raw 				"${data}\data_raw\PECS 2023\"
	global raw_lfs 			"${data}\data_raw\\LFS\Q4-2017\"
	


* Processed data folders 
	*global outputpath 		"output\"
	global in				"$data\data_in\"
	global inputs 			"$data\data_in\inputs.xlsx"
	global outputs 			"$main\results\outputs.xls"
	global proc 			"$data\data_out\2023\"
	global temp  			"$proc\temp\"

	
	global io 				"$data\data_in\io\"   //storing these in a separate folder so that they don't get deleted 

* Output summary
	global date 			"\2025-03-12"
	global results 			"$temp\"
	global mwbe_2011_pdi 	"mwb\2011\pdi\"
	global mwbe_2017_pdi 	"mwb\2017\pdi\"
	global mwbe_2011_pgt 	"mwb\2011\pgt\"
	global mwbe_2017_pgt 	"mwb\2017\pgt\"
	global graph			"${main}results\graphs\PSE_2023_graphs_${version}\"

* Exchange rates [Source: https://prosperitydata360.worldbank.org/en/indicator/IMF+IFS+ENDA_XDC_USD_RATE]
	global JODtoUSD 0.71  
	global USDtoNIS 3.36
	global JODtoNIS = ${JODtoUSD}*$USDtoNIS
	disp $USDtoNIS  //3.36 vs. 3.85177 as of 20170101, source: xe
	disp $JODtoNIS  //2.3856 vs. 5.4465074246 as of 20170101, source: xe

* Consumption 
	global cons_admn = 17.682600*1e9 //Source: https://data.worldbank.org/indicator/NE.CON.PRVT.CN?view=map&locations=PS

* Inflation - these numbers are used to estimate a cost of electricity procurement for 2023 (inputs.xls file)  
	global cpi2017 = 110.982353210449219
	global cpi2023 = 121.898078918457031
	disp $cpi2023/$cpi2017  //1.0983555 

*===============================================================================
		*Run necessary ado files
*===============================================================================
	
	local files : dir "$ado" files "*.ado"
	foreach f of local files{
		cap install "$ado\\`f'"
		dis in yellow "`f'"
		qui: run "$ado\\`f'"
	}


*===============================================================================
		* Cleaning any temporary data 
*===============================================================================

	local tmp_1: dir "${temp}" files "*.dta"
	local tmp_2: dir "${proc}" files "*.dta"

	
	foreach tmpf in `tmp_1' {
		erase "${temp}\`tmpf'"
	}
	foreach tmpf in `tmp_2' {
		erase "${proc}\`tmpf'"
	}
 

*===============================================================================
		*Do files 
*===============================================================================

* Prepare the data 
	/* Must run this section every time because it generates globals used in later do-files */	
	qui do "${do}1_1_prep_hous.do"
	qui do "${do}1_2_prep_indv.do"
	qui do "${do}1_3_prep_cons.do"
	qui do "${do}1_4_prep_incm.do"

* Model the fiscal instruments 	global plines pl_nat pl_320

	global penlist pen_pc
	global conlist con_pc
	global dtxlist dtx_pc dtx_pitx_pc dtx_prop_pc 
	global itxlist itx_pc itx_vatt_pc itx_vatd_pc itx_vati_pc itx_cust_pc itx_tptr_pc itx_iptr_pc itx_dptr_pc 
	global dtrlist dtr_pc dtr_ctpx_pc dtr_othr_pc
	global sublist sub_pc sub_elec_pc sub_tptr_pc sub_iptr_pc sub_dptr_pc
	global hltlist hlt_pc 
	global edulist edu_pc edu_prep_pc edu_basc_pc edu_seco_pc //edu_tert_pc
	global ylist ym_pc yp_pc yl_pc yn_pc yd_pc yc_pc yf_pc
	global fisclist $penlist $conlist $dtxlist $dtrlist $itxlist $sublist $hltlist $edulist 

	qui do "${do}2_01_dtx_pitx.do"
	qui do "${do}2_02_pen.do"
	qui do "${do}2_03_dtr.do"
	qui do "${do}2_04_dtx_prop.do"
	
	qui do "${do}2_06_itx_vat.do"
	qui do "${do}2_07_itx_fuel.do"

	qui do "${do}2_08_itx_cust.do"
	qui do "${do}2_09_sub_fuel.do"
	qui do "${do}2_10_sub_elec.do"
	qui do "${do}2_11_edu.do"
	qui do "${do}2_12_hlt.do"

* Generate the CEQ income concepts 
	do "${do}3_1_CEQincome.do"
	
* Produce outputs
	*qui do "${do}4_1_CEQetabs.do"
	qui do "${do}4_2_indicators.do"

**********************************************************************************
* End 
**********************************************************************************
