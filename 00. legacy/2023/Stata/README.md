# CEQ Palestine 2023

Analysis of fiscal incidence and redistribution for Palestine using 2023 PECS household survey data.

## Overview

This project implements a Commitment to Equity (CEQ) analysis for Palestine, examining the distributional impact of fiscal policy instruments including taxes, transfers, subsidies, and public spending on health and education.

## Project Structure

### Data Preparation (`1_*` files)
- `1_1_prep_hous.do` - Household-level data preparation
- `1_2_prep_indv.do` - Individual-level data preparation
- `1_3_prep_cons.do` - Consumption data preparation
- `1_4_prep_incm.do` - Income data preparation

### Fiscal Modeling (`2_*` files)
- `2_01_dtx_pitx.do` - Direct taxes (PIT)
- `2_02_pen.do` - Pensions
- `2_03_dtr.do` - Direct transfers
- `2_04_dtx_prop.do` - Property taxes
- `2_06_itx_vat.do` - Indirect taxes (VAT)
- `2_07_itx_fuel.do` - Fuel taxes
- `2_08_itx_cust.do` - Customs duties
- `2_09_sub_fuel.do` - Fuel subsidies
- `2_10_sub_elec.do` - Electricity subsidies
- `2_11_edu.do` - Education spending
- `2_12_hlt.do` - Health spending

### Analysis & Output
- `3_1_CEQincome.do` - Generate CEQ income concepts
- `4_2_indicators.do` - Produce distributional indicators

## Usage

Run the master do-file to execute the full analysis pipeline:

```stata
do "do/000_master.do"
```

The master file handles folder setup, temporary file cleaning, and sequential execution of all analysis steps.

## Configuration

User-specific folder paths are configured in `000_master.do`. Update the `global main` path for your system to run locally.

## Output

Results are saved to `results/` directory with distributional tables and graphs for CEQ indicators.
