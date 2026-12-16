/*
TO DO LIST:
1. subsidies
2. allow for empty lists (see Mexico)
3. Lists in excel
4. create folders (see Mexico)
replace total in validation (see Mex)
5. change orig to SY (and disp_income to PY)
6. move pens_tras_orig to 02 or elsewhere (before sim)
*/


*===============================================================================
* Example FiscalSim - fiscal microsimulation model for hypothetical country. 
* Prepared by EPL team (Mikhail Matytsin with inputs from Daniel Valderrama Gonzalez, Haydeeliz Carrasco Nunez, Maya Goldman and Eduard Bukin)
* December 2022
*===============================================================================
	set more off
	clear all
	version 16
	set type double, perm
	
	timer clear
	timer on 100
	global t = 1
	
	*Please change this to your own path
	if "`c(username)'" == "WB395877" {
		global path "C:\Users\WB395877\OneDrive - WBG\Equity_Policy_Lab\OTHER\Example_tools\FiscalSim\Example_FiscalSim" 
	}
	
	else if "`c(username)'" == "WB526693" {
		global path "C:\Users\wb526693\Github_projects\Example_FiscalSim" 							// PUT YOU PATH HERE!!!
	}
	
	else if "`c(username)'" == "wb532966" {
		global path "C:\Users\wb532966\CEQ\Example_FiscalSim" 										// PUT YOU PATH HERE!!!
	} 
	
	else if "`c(username)'" == "WB419055" {
		global path "C:/Users/`c(username)'/OneDrive - WBG/Example_FiscalSim" 						// PUT YOU PATH HERE!!!
	} 

	else if "`c(username)'" == "Maya" {
		global path "C:\Users\User\Documents\GitHub\WB-EPL\Example_FiscalSim" 						// PUT YOU PATH HERE!!!
	}
	
	else if "`c(username)'" == "wb607077" {
		global path "C:\Users\wb607077\OneDrive - WBG\Mikhail Matytsin's files - Example_FiscalSim" // Andres Gallegos
	}
	
	else if "`c(username)'" == "wb621628" {
		global path "C:\Users\wb621628\OneDrive - WBG\MML_Madi\WestBank"								// PUT YOU PATH HERE!!!
		global scenario_name WestBank_1
	}
	
	
	else if "`c(username)'" == "" {
		global path "" // PUT YOU PATH HERE!!!
	}
	

*===============================================================================
		*DO NOT MODIFY BEYOND THIS POINT
*===============================================================================		
	global data 		"${path}\01.Data"    
		global data_raw 		"${data}\01.raw"
		global data_presim 		"${data}\01.pre-simulation"
		global data_int 		"${data}\02.intermediate"
		global data_sim 		"${data}\03.simulation-results"
	global do_files     "${path}\02.Dofile"            
	global ado_files    "${do_files}\ados"	     
	global xls_tool  	"${path}\03.Tool\WestBank_FiscalSim.xlsx"
	
	global outfile 		"${path}\03.Tool\WestBank_FiscalSim.xlsx"
	global oth 			"${path}\03.Tool"
*===============================================================================
		*Run necessary ado files
*===============================================================================
	
	local files : dir "${ado_files}" files "*.ado"
	foreach f of local files{
		dis in yellow "`f'"
		qui: run "${ado_files}\\`f'"
	}

*===============================================================================
		*Do files in the tool
*===============================================================================


global market_income 				wage self_inc cap_income agri_inc priv_trans

global SSC							SIC
global direct_taxes 				PIT	prop_tax

global pensions 					lab_pens  
global direct_transfers 			soc_pens unem_ben child_ben GMI other_ben dtr_ctpx_hh /* pen_mrty_hh */ dtr_othr_hh dtr_bour dtr_cant

global indirect_taxes 				VAT_dir VAT_ind	custom_dir custom_ind excise_dir excise_ind									   
global indirect_subsidies 			subsidy_elec_direct subsidy_water_direct subsidy_fuel_direct subsidy_elec_indirect subsidy_water_indirect subsidy_fuel_indirect sub_agri
global indirect_subsidies 			sub_elec_dir sub_water_dir sub_fuel_dir sub_elec_ind sub_water_ind sub_fuel_ind sub_agri

global health  						health_in health_out 									   
global education					educ_prep educ_basc educ_seco educ_tert

global weight 						ind_weight
global povline 						pl_nat pl_int30 pl_int42 pl_int83 // you may choose between a few available poverty lines (for example, national and international)
global rank_var 					ym_pc //choose between market income and market plus pensions - this is similar for PGT and PDI scenarios to some extent 

* E-CEQ household typologies, available for grouping the results.
global eceq_typologies              cat_hh cat_fis cat_three cat_four cat_dep
global dem_list 					hh_size ind_weight hh_weight /*age*/ hh_type strata region pl_* yd_pc yd_pa $eceq_typologies
global income_list  				market_income market_pens_income net_market_income gross_income disposable_income consumable_income final_income  
global comp_list 					SSC direct_taxes pensions direct_transfers indirect_taxes indirect_subsidies health education

global indirect_list VAT custom excise

global CCC WestBank
	
	
	** Create all the needed globals
	
	
	*Pre-simulation stage (needs to be run only once to get the input data)
	do "${do_files}\01_input_data.do"
	do "${do_files}\02_gross_market_income.do"
	global YY SY
	do "${do_files}\00.pullglobals.do"
	do "${do_files}\03_net_expenditures.do" 
	

*Simulation stage (needs to be run for every scenario)
	global YY PY
	do "${do_files}\03_net_expenditures.do" 
	do "${do_files}\04_nowcasting.do"
	do "${do_files}\05_SSC_direct_taxes.do"
	do "${do_files}\06_pensions_direct_transfers.do"
	do "${do_files}\07_expenditure_adjustment.do"
	do "${do_files}\08_block_subsidies.do"
	do "${do_files}\09_indirect_taxes.do"
	do "${do_files}\10_inkind_transfers.do"
	if (0) do "${do_files}\11_income_concepts.do"
	
	if (1) do "${do_files}\11_income_concepts_ref.do"
	
	if (1) do "${do_files}\12_Output.do"
	
	*Post-simulation stage (needs to be run for every scneario)
	if (0) do "${do_files}\12_PSE_ExcelOutput.do"

	
*shellout using "${xls_tool}"

timer off 100
timer list	