* Generate a data dictionary for a FiscalSim output dataset.
* Supply input and output paths as arguments, or run after 00_master.do has
* defined data_sim and CCC. The input dataset is never modified.
version 16
args input_file output_file
if `"`input_file'"' == "" local input_file "${data_sim}/${CCC}_FiscalSim_output_data.dta"
if `"`output_file'"' == "" local output_file "${data_sim}/${CCC}_FiscalSim_output_metadata.txt"

confirm file `"`input_file'"'
preserve
quietly use `"`input_file'"', clear

tempname out labels
tempfile labeldefs
file open `out' using `"`output_file'"', write text replace
file write `out' "FISCALSIM OUTPUT DATA DICTIONARY" _n
file write `out' "================================" _n
file write `out' `"Source dataset: `input_file'"' _n
file write `out' "Generated: `c(current_date)' `c(current_time)'" _n
quietly describe, short
file write `out' "Observations: " (r(N)) _n
file write `out' "Variables: " (r(k)) _n
capture quietly isid hh_id p_id
if _rc == 0 file write `out' "Key: hh_id and p_id uniquely identify observations, with no missing key values." _n
else file write `out' "Key: hh_id and p_id are not confirmed as a unique, nonmissing key." _n
file write `out' _n
file write `out' "READING THIS DICTIONARY" _n
file write `out' "Labels, storage types, formats and value-label names are taken from the dataset." _n
file write `out' "Missing counts include Stata numeric extended missing values and empty strings." _n
file write `out' "Numeric ranges are unweighted and exclude missing observations." _n
file write `out' "An absent label means no variable label is stored; do not infer units from a name." _n
file write `out' "Value-label definitions are reproduced after the variable entries; a definition" _n
file write `out' "can include codes not observed in the dataset." _n
file write `out' _n
file write `out' "MODEL CONTEXT" _n
file write `out' "The output is assembled by 11_income_concepts_ref.do, one row per hh_id/p_id." _n
file write `out' "ind_weight is the individual weight; hh_weight is the household weight." _n
file write `out' "The input preparation retains region == 2 and matches to the GMD input." _n
file write `out' "The pl_* labels and income-variable labels are copied as stored. Verify monetary" _n
file write `out' "units, period, price basis and PPP vintage in the source before interpreting them;" _n
file write `out' "they are not consistently recorded for every variable in the output dataset." _n
file write `out' "In particular, the labels for pl_int30, pl_int42 and pl_int83 say 2017 PPP," _n
file write `out' "but 01_input_data.do constructs them using cpi2021 and icp2021; verify vintage." _n
file write `out' "For household totals, do not sum household-level per-capita amounts over people" _n
file write `out' "using hh_weight without first accounting for the person-level structure." _n
file write `out' _n
file write `out' "VARIABLES" _n
file write `out' "---------" _n

quietly ds
local vars `r(varlist)'
foreach var of local vars {
    local varlabel : variable label `var'
    if `"`varlabel'"' == "" local varlabel "[not labeled]"
    local description
    if "`var'" == "hh_id" local description "Household identifier (used in household merges)."
    if "`var'" == "p_id" local description "Person identifier within household."
    if "`var'" == "hh_size" local description "Household size, checked against the number of people."
    if "`var'" == "prop_tax" local description "Property tax, included in direct taxes."
    if "`var'" == "lab_pens" local description "Labor pensions, included in contributory pensions."
    if "`var'" == "soc_pens" local description "Social pensions, included in direct transfers."
    if "`var'" == "unem_ben" local description "Unemployment benefits, included in direct transfers."
    if "`var'" == "other_ben" local description "Other benefits, included in direct transfers."
    if "`var'" == "dtr_bour" local description "Direct transfer component; detailed program name not documented here."
    if "`var'" == "dtr_cant" local description "Direct transfer component; detailed program name not documented here."
    local vartype : type `var'
    local varformat : format `var'
    local vallabel : value label `var'
    if `"`vallabel'"' == "" local vallabel "[none]"
    quietly count if missing(`var')
    local nmissing = r(N)
    local nnonmissing = _N - `nmissing'
    file write `out' _n `"Variable: `var'"' _n
    file write `out' `"  Label: `varlabel'"' _n
    if `"`description'"' != "" file write `out' `"  Source-based description: `description'"' _n
    file write `out' `"  Storage type: `vartype'    Display format: `varformat'"' _n
    file write `out' `"  Value label: `vallabel'"' _n
    file write `out' "  Nonmissing: `nnonmissing'    Missing: `nmissing'" _n
    capture confirm numeric variable `var'
    if !_rc & `nnonmissing' > 0 {
        quietly summarize `var', meanonly
        local vmin : display %24.0g r(min)
        local vmax : display %24.0g r(max)
        local vmin = strtrim("`vmin'")
        local vmax = strtrim("`vmax'")
        file write `out' "  Observed range: `vmin' to `vmax'" _n
    }
}

file write `out' _n "VALUE-LABEL DEFINITIONS (Stata syntax)" _n
file write `out' "--------------------------------------" _n
capture quietly label save using `"`labeldefs'"', replace
if _rc {
    file write `out' "No value-label definitions were available to export." _n
}
else {
    file open `labels' using `"`labeldefs'"', read text
    file read `labels' line
    while r(eof) == 0 {
        file write `out' `"`macval(line)'"' _n
        file read `labels' line
    }
    file close `labels'
}
file close `out'
restore
display as result `"Metadata written to `output_file'"'