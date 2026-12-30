# sysPrep

## Installation

Install the released version from CRAN:

``` r

install.packages("sysPrep")
```

GitHub can be ahead of CRAN. To install the current GitHub version:

``` r

# install.packages("remotes")
remotes::install_github("andrew-farrey/sysPrep")
```

## Overview

`sysPrep` is an R package that provides formalized preprocessing methods
for syndromic surveillance data from the National Syndromic Surveillance
Program (NSSP) Electronic Surveillance System for the Early Notification
of Community-based Epidemics ([ESSENCE](https://www.cdc.gov/nssp/)) API.
Its methods focus on preparing ESSENCE data for real-world, applied
public health surveillance.

`sysPrep`’s functions were developed through troubleshooting repeated
false-positive overdose clusters back to duplicate ESSENCE visit
records: a cause only visible in line-level data pulled via ESSENCE’s
`dataDetails` API endpoint (Full Details). Its functions will not work
on pre-aggregated ESSENCE data pulled using the `tableBuilder` or
`timeSeries` API endpoints.

These steps originated in a statewide overdose surveillance system, but
the value they add isn’t specific to overdose: `sysPrep`‘s methods
broadly improve the quality of downstream ESSENCE data, particularly
wherever ensuring accurate, distinct patient counts is an implicit part
of the surveillance task. Results will vary by site: some sites’
`Visit_ID` may not support reliable deduplication, and for overdose
surveillance specifically, where a larger share of EMS-responded
overdoses involve refused transport, those patients are never captured
in ED data at all regardless of preprocessing.

These methods are **not required** to perform case counting, cluster
detection, or anomaly detection with ESSENCE data. Many surveillance
questions tolerate the data quality issues `sysPrep` addresses without
materially affecting conclusions. They are most valuable for
**small-count, high-impact case definitions**, where external validity
and minimizing false-positive clusters/anomalies matter most.

Raw ESSENCE data pulls can present five categories of data quality
issues that bias case counts or distort cluster/anomaly detection if
left unaddressed:

| Problem | Functions |
|----|----|
| **Duplicate Records**: multiple rows per visit due to visit date changes to the initial record, patient ID corrections, and patient class transitions | [`dedupe()`](https://andrew-farrey.github.io/sysPrep/reference/dedupe.md), [`summarize_duplicates()`](https://andrew-farrey.github.io/sysPrep/reference/summarize_duplicates.md), [`classify_duplicates()`](https://andrew-farrey.github.io/sysPrep/reference/classify_duplicates.md) |
| **Non-Emergency Providers**: facilities without EDs, and free-standing emergency departments (FSEDs) onboarded to ESSENCE with a non-emergency `FacilityType`, included in pulls | [`filter_care_setting()`](https://andrew-farrey.github.io/sysPrep/reference/filter_care_setting.md), [`review_facility_ed_visits()`](https://andrew-farrey.github.io/sysPrep/reference/review_facility_ed_visits.md) |
| **Outdated discharge dispositions** can obscure deaths when a working disposition conflicts with the death indicator, category, or discharge value | [`reconcile_fatal_dispositions()`](https://andrew-farrey.github.io/sysPrep/reference/reconcile_fatal_dispositions.md) |
| **Mis-Submitted and Invisible Direct Admissions**: some inpatient admissions are mistakenly submitted as unrelated to a preceding ED visit (a data quality artifact), and genuine direct admissions are excluded entirely from HasBeenE = 1 queries | [`link_encounters()`](https://andrew-farrey.github.io/sysPrep/reference/link_encounters.md) |
| **Out-of-State and OTHER_REGION (unknown residence) Visits**: these visits’ `Region` doesn’t match any in-state value, so ordinary region-scoped rollups (maps, county summary tables) silently exclude them with no explicit filter required, understating burden at the location where care was actually delivered | [`assign_treating_geography()`](https://andrew-farrey.github.io/sysPrep/reference/assign_treating_geography.md), [`assign_facility_geography()`](https://andrew-farrey.github.io/sysPrep/reference/assign_facility_geography.md) |

`sysPrep` synthesizes these methods into a reproducible, documented
pipeline.

### Supported Data Sources

`sysPrep` is designed for ESSENCE `dataDetails` pulls from the following
NSSP ESSENCE data sources, which it was developed and tested against.
Both sources return ED visit and inpatient admission records, so all
exported functions apply to either:

| ESSENCE `datasource` code | Full name | Used by |
|----|----|----|
| `va_er`, `va_hosp` | Patient Location (Full Details), Facility Location (Full Details) | [`dedupe()`](https://andrew-farrey.github.io/sysPrep/reference/dedupe.md), [`summarize_duplicates()`](https://andrew-farrey.github.io/sysPrep/reference/summarize_duplicates.md), [`classify_duplicates()`](https://andrew-farrey.github.io/sysPrep/reference/classify_duplicates.md), [`filter_care_setting()`](https://andrew-farrey.github.io/sysPrep/reference/filter_care_setting.md), [`review_facility_ed_visits()`](https://andrew-farrey.github.io/sysPrep/reference/review_facility_ed_visits.md), [`reconcile_fatal_dispositions()`](https://andrew-farrey.github.io/sysPrep/reference/reconcile_fatal_dispositions.md), [`link_encounters()`](https://andrew-farrey.github.io/sysPrep/reference/link_encounters.md), [`assign_treating_geography()`](https://andrew-farrey.github.io/sysPrep/reference/assign_treating_geography.md), [`assign_facility_geography()`](https://andrew-farrey.github.io/sysPrep/reference/assign_facility_geography.md) |

Column names and expected value formats (e.g., `{SITE}_{REGION}` region
strings, `HasBeenE`/`HasBeenAdmitted` flags) reflect these two data
sources. Pulls from other ESSENCE data sources may require column
renaming before use.

## Quick Start

``` r

library(sysPrep)

# Inspect raw data quality before preprocessing
summarize_duplicates(essence_raw)
classify_duplicates(essence_raw)

# Full preprocessing pipeline
clean <- essence_raw |>
  # Step 1: Remove duplicate records (retain most recently transmitted)
  dedupe(order_by = Arrived_Date_Time, keep = "last") |>
  # Step 2: Filter to ED and inpatient facilities; correct FSED types
  filter_care_setting(
    fix_facility_type_vector = c("Hillside FSED", "Downtown Emergency Services")
  ) |>
  # Step 3: Assign treating facility geography to out-of-state visits
  # (writes region_hybrid/zip_code_hybrid; Region/ZipCode stay untouched)
  assign_treating_geography()

# Check for facility-level anomalies
clean |> review_facility_ed_visits(method = "both", date_col = Date)
```

For encounter linkage with a separate inpatient pull
([`link_encounters()`](https://andrew-farrey.github.io/sysPrep/reference/link_encounters.md)
is the package’s most complex function and should be considered
experimental, even though it is in active use in Kentucky; the
per-column reconciliation of every field is the newest part, and
[`?link_encounters`](https://andrew-farrey.github.io/sysPrep/reference/link_encounters.md)
lists which fields have been used in production):

``` r

# Deduplicate both pulls (essence_ed_raw and essence_inp_raw are the
# package's paired example pulls: HasBeenE = 1 and HasBeenAdmitted = 1)
ed_clean <- essence_ed_raw |>
  dedupe(order_by = Arrived_Date_Time, keep = "last")
inpatient_clean <- essence_inp_raw |>
  dedupe(order_by = Arrived_Date_Time, keep = "last")

# Link into care episodes (captures direct admissions);
# one merged row per true encounter by default
episodes <- link_encounters(ed_clean, inpatient_clean)

# Distribution of care pathways
episodes |>
  dplyr::count(.patient_class_sequence, sort = TRUE)
```

For comparing residential vs. treating geography side by side, both
geography functions write to new columns by default, so chaining them
adds `region_hybrid` and `region_facility` without disturbing `region`
itself (built fresh here rather than reusing `clean` above, since
`clean` already ran
[`assign_treating_geography()`](https://andrew-farrey.github.io/sysPrep/reference/assign_treating_geography.md)
once as step 3 of its own pipeline):

``` r

geo_all <- essence_raw |>
  dedupe(order_by = Arrived_Date_Time, keep = "last") |>
  filter_care_setting(
    fix_facility_type_vector = c("Hillside FSED", "Downtown Emergency Services")
  ) |>
  assign_treating_geography() |>
  assign_facility_geography()

geo_all |>
  dplyr::select(hospital_name, region, region_hybrid, region_facility)
# region: untouched original
# region_hybrid: residential geography, with treating geography substituted
#   only for out-of-state/unknown-residence visits
# region_facility: treating geography for every visit
```

## Documentation

Full documentation including function reference pages and methodological
vignettes is available at:
**<https://andrew-farrey.github.io/sysPrep/>**

Vignettes:

- [Getting
  Started](https://andrew-farrey.github.io/sysPrep/articles/getting-started.html)
- [Understanding and Resolving Duplicate
  Records](https://andrew-farrey.github.io/sysPrep/articles/deduplication-and-classification.html)
- [Linking ED and Inpatient
  Records](https://andrew-farrey.github.io/sysPrep/articles/encounter-linkage.html)
- [Geographic
  Attribution](https://andrew-farrey.github.io/sysPrep/articles/geography-assignment.html)

## Related Packages

- [`Rnssp`](https://github.com/CDCgov/Rnssp): NSSP ESSENCE API access,
  alerting algorithms, and syndromic surveillance utilities. `sysPrep`
  is designed to operate on data returned by `Rnssp` API calls; it
  offers an optional preprocessing layer between raw API output and case
  counting or cluster detection, for surveillance programs where that
  layer adds value.

## Acknowledgements

`sysPrep` relies heavily on several packages whose authors deserve
explicit credit:

- **[`janitor`](https://sfirke.github.io/janitor/)** (Sam Firke):
  `clean_names()` is called on entry and exit of every function in the
  package. The column-name agnosticism that lets `sysPrep` accept both
  raw ESSENCE PascalCase and post-`clean_names()` snake_case is built
  entirely on this foundation.

- **[`dplyr`](https://dplyr.tidyverse.org/),
  [`rlang`](https://rlang.r-lib.org/), and
  [`tidyr`](https://tidyr.tidyverse.org/)** (Hadley Wickham, Lionel
  Henry, and the tidyverse team): the data manipulation backbone and the
  `inform()` / `warn()` / `abort()` messaging infrastructure used
  throughout.

- **[`cli`](https://cli.r-lib.org/)** (Gábor Csárdi): the rich formatted
  output for the
  [`print.essence_dup_summary()`](https://andrew-farrey.github.io/sysPrep/reference/summarize_duplicates.md)
  and
  [`print.essence_dup_classified()`](https://andrew-farrey.github.io/sysPrep/reference/classify_duplicates.md)
  S3 methods.

- **[`Rnssp`](https://github.com/CDCgov/Rnssp)** (Gbedegnon Roseric
  Azondekon, Michael Sheppard, and the CDC BioSense team): the upstream
  package that handles NSSP ESSENCE API authentication and data
  retrieval. `sysPrep` would have no data to preprocess without it.

The methods formalized in `sysPrep` were developed through applied drug
overdose surveillance and cluster detection work using NSSP ESSENCE
data.

## Funding

`sysPrep` began as independent work by its author. Development since
September 2026 has been carried out in part under Kentucky AVERT.

Development of `sysPrep` since September 2026 was supported in part by
the Centers for Disease Control and Prevention (CDC) of the U.S.
Department of Health and Human Services (HHS) as part of Cooperative
Agreement Number 5 NU17CE010182-03-00 totaling \$550,000 with 0%
financed with nongovernmental sources. The contents are those of the
author and do not necessarily represent the official views of, nor an
endorsement by, CDC, HHS, or the U.S. government. For more information,
please visit [CDC.gov](https://www.cdc.gov/).

## AI Use

Claude Code (Anthropic) and Codex (OpenAI) assisted with code, tests,
documentation and code review in this package. No real patient or
surveillance data was provided to these tools. The author made the
design and methodological decisions, reviewed and validated the
AI-assisted work, and is responsible for the package. AI tools are not
authors.

## Citation

If you use `sysPrep` in published work, please cite the package
directly:

``` r

citation("sysPrep")
```

Each release is archived on Zenodo. The DOI
[10.5281/zenodo.23603551](https://doi.org/10.5281/zenodo.23603551)
always resolves to the latest version; the page it opens lists the DOI
of every individual version, which you can cite to pin the exact release
you used. Citation metadata is also available in
[`CITATION.cff`](https://github.com/andrew-farrey/sysPrep/blob/master/CITATION.cff).

## Getting Help and Contributing

- **Questions and bug reports:** see [how to get
  help](https://github.com/andrew-farrey/sysPrep/blob/master/.github/SUPPORT.md)
  and open an issue with the [issue
  forms](https://github.com/andrew-farrey/sysPrep/issues/new/choose). If
  `sysPrep` does not fit how your NSSP site or ESSENCE data source
  behaves, the “Site or data source behavior” form is the place to say
  so.
- **Contributing:** read the [contributing
  guide](https://github.com/andrew-farrey/sysPrep/blob/master/.github/CONTRIBUTING.md)
  first; it describes the design contract the package follows.
- **Sensitive data:** never post patient-level data or identifiable
  facility information in an issue. Reproduce problems with the
  package’s synthetic datasets. See the [security
  policy](https://github.com/andrew-farrey/sysPrep/blob/master/.github/SECURITY.md).

Please note that the `sysPrep` project is released with a [Contributor
Code of
Conduct](https://github.com/andrew-farrey/sysPrep/blob/master/.github/CODE_OF_CONDUCT.md).
By contributing to this project, you agree to abide by its terms.

## License

MIT © Andrew Farrey and University of Kentucky. Andrew Farrey holds the
work through version 0.1.0 and the University of Kentucky holds all
subsequent work (see `inst/COPYRIGHTS`).
