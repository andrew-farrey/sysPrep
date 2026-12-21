# Reconcile fatal discharge dispositions for individual visits

A facility may report a death after recording a working disposition.
When `C_Death` is affirmative (Yes, 1 or TRUE, ignoring case and
surrounding whitespace), the category is `DECEASED`, or the discharge
value matches the NSSP fatal mapping, set the death flag to affirmative,
set the category to `DECEASED` and replace missing or nonfatal discharge
dispositions with `DECEASED`. Keep existing NSSP fatal codes (20, 22
through 29, 40 through 42) and fatal labels such as `Expired`. This
avoids assigning a specific discharge code without source evidence.

## Usage

``` r
reconcile_fatal_dispositions(
  data,
  death_col = "C_Death",
  category_col = "DispositionCategory",
  discharge_col = "DischargeDisposition",
  clean_names = TRUE,
  verbose = TRUE
)
```

## Arguments

- data:

  A data frame of visits.

- death_col, category_col, discharge_col:

  Bare or quoted column names for the death indicator, disposition
  category and discharge disposition.

- clean_names:

  Use snake_case output names. Set to FALSE to retain the input names.

- verbose:

  Report the number of visits with corrected dispositions.

## Value

The input rows in their original order with reconciled dispositions.

## Details

Each row is evaluated independently. A corrected `C_Death` is `"Yes"`
for text, `1` for a numeric flag, `"1"` for text coded 0/1, or `TRUE`
for a logical flag. Rows without evidence of death are left alone.
Corrected fields become character if needed. Raw ESSENCE names
(including `Discharge_Disposition`) and snake_case names are accepted.

## See also

[`link_encounters()`](https://andrew-farrey.github.io/sysPrep/reference/link_encounters.md)

## Examples

``` r
visits <- data.frame(
  C_Death = c("Yes", "No", "No"),
  DispositionCategory = c("ADMIT", "DECEASED", "DISCHARGED"),
  DischargeDisposition = c("Home", "20", "Home")
)
reconcile_fatal_dispositions(visits)
#> Visits with corrected fatal dispositions: 2
#>   c_death disposition_category discharge_disposition
#> 1     Yes             DECEASED              DECEASED
#> 2     Yes             DECEASED                    20
#> 3      No           DISCHARGED                  Home
```
